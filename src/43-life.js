/* Money and life off the pitch. Every amount is thousands of euros. Nothing is stored until he chooses something or a season ends,
   so an older save starts from nothing: no money is made up for the years before. */
const TAX=.45;
// share of what is left after tax that goes on living, and what it does to the manager's trust each season
const STYLES={quiet:{label:'Quiet',spend:.15,trust:3,text:'You spend little. Your manager likes it.'},
  comfortable:{label:'Comfortable',spend:.35,trust:0,text:'A good life, nothing showy.'},
  lavish:{label:'Lavish',spend:.65,trust:-4,text:'Sponsors pay 25% more. Your manager trusts you less.'}};
const STAFF={physio:{label:'Private physio',cost:120,text:'Injuries keep you out about a quarter less.'},coach:{label:'Personal coach',cost:80,text:'Your training focus improves 25% faster.'}};
// what a sponsor pays a season in today's money, by overall: a game's estimate, not a figure from any real deal
const PULL=[[65,0],[70,30],[75,150],[80,900],[85,4000],[90,12000],[95,20000]];
const LIFE0=()=>({bank:0,since:null,style:'comfortable',physio:false,coach:false,deal:null,last:null});
const life=()=>ST.me.life||LIFE0(),lifeSet=()=>ST.me.life||(ST.me.life=LIFE0());
const staffCost=k=>Math.round(eraM(STAFF[k].cost,ST.season));
const dealNow=()=>{const d=life().deal;return d&&d.until>ST.season?d:null};
// what moves a brand besides ability: his age, his club, and whether people have heard of him
const bdos=me=>(me.aw||[]).filter(a=>/Ballon d'Or$/.test(a.t)).length;
function pull(o){
  const me=ST.me,c=club(me.cl),age=me.age<21?.4:me.age<24?.7:me.age<=31?1:.75;
  return o*age*clamp(1+(c.base-78)*.03,.6,1.3)*(LGN[c.lg].tier===1?1:.4)*(1+Math.min(me.caps||0,60)/200+Math.min(bdos(me),3)*.25);
}
// the most a deal can be next to his yearly wage, before the lifestyle multiplier: a youngster's boot deal is a small part of it, only the very best earn as much again
const wageShare=(me,o)=>o>=90||bdos(me)?1.2:me.age<21?.15:me.age<24?.3:.6;
// the sponsors who want him: the same all season, going by where he started it
function offersFor(){
  const me=ST.me;if(ST.phase!=='play'||me.cl<0||me.age<18||!me.ct||dealNow())return[];
  const o=me.o0||me.ovr,i=PULL.findIndex(p=>p[0]>=o);if(!i)return[];
  const[a,x]=PULL[i<0?PULL.length-2:i-1],[b,y]=PULL[i<0?PULL.length-1:i];
  const top=Math.min(pull(eraM(Math.min(20000,x+(y-x)*clamp((o-a)/(b-a),0,1)),ST.season)),me.ct.w*52*wageShare(me,o))*(life().style==='lavish'?1.25:1);
  const small=Math.round(top/1.3);if(small<1)return[];
  return[{name:'Global sportswear brand',fee:Math.round(top),years:3,trust:-3},{name:'Local partner',fee:small,years:2,trust:1}];
}
function signDeal(i){const o=offersFor()[i];if(o){lifeSet().deal={name:o.name,fee:o.fee,trust:o.trust,until:ST.season+o.years};buzzChoice('deal',o.name)}}
function setStyle(k){if(!STYLES[k])return;if(k==='lavish'&&life().style!==k)buzzChoice('lavish');lifeSet().style=k}
function toggleStaff(k){
  if(!STAFF[k])return;const l=lifeSet(),me=ST.me,d=dealNow();
  l[k]=!l[k]&&l.bank+((me.ct?me.ct.w*52:0)+(d?d.fee:0))*(1-TAX)>=staffCost(k);   // on only if the money for a season is there
}
// the season's money, settled before a new contract can change the wage
function lifeSettle(){
  const me=ST.me,w=me.ct&&me.ct.w||0;if(!w&&!me.life)return;
  const l=lifeSet(),d=dealNow(),wages=Math.round(w*52),sponsor=d?d.fee:0,tax=Math.round((wages+sponsor)*TAX),living=Math.round((wages+sponsor-tax)*STYLES[l.style].spend);
  let staff=0;
  for(const k in STAFF)if(l[k]){if(l.bank+wages+sponsor-tax-living-staff>=staffCost(k))staff+=staffCost(k);else l[k]=false}
  const net=wages+sponsor-tax-living-staff;
  l.bank=Math.max(0,l.bank+net);if(l.since==null)l.since=ST.season;l.last={season:ST.season,wages,sponsor,tax,living,staff,net};
}
// a new season: what his life and his sponsor do to the manager's trust, and word that sponsors are asking
function lifeSeason(){
  const me=ST.me,d=dealNow(),by=(me.life?STYLES[life().style].trust:0)+(d?d.trust:0);
  if(by)me.trust=clamp((me.trust||60)+by,5,99);
  if(offersFor().length)addMsg('club','Sponsors want you','There are offers waiting under Money and life.');
}
const weeksOut=w=>life().physio?Math.max(1,Math.round(w*.75)):w;
const trainRate=()=>life().coach?1.25:1;
