/* The U18 league: every division has one, between the U18 teams of its clubs, who meet once in a season (a match every second week).
   Everything about the other teams is worked out from the seed: their players and who scored in their matches. Only his own club's is played
   and kept, in ST.u18 = {sq: the squad with its numbers, res: {round: [home, away, goals, goals, [[scorer, assist], ...]]}}, where he is number 0.
   A season saved before ST.u18 existed ends the old way: his matches against the clubs in ST.yopp, and a table he has no part in. */
const u18Name=lg=>'U18 '+LGN[lg].n;
const u18Clubs=lg=>ST.W.clubs.filter(c=>c.lg===lg);
function u18Rounds(lg){
  const ids=u18Clubs(lg).map(c=>c.id);
  if(ST.u18)return roundRobin(R(ST.seed+'|L|u18fix|'+ST.season+'|'+lg).shuffle(ids),1);
  const r=roundRobin(ids,0);return r.concat(r.map(m=>m.map(([h,a])=>[a,h])));
}
const u18WeeksPlayed=()=>ST.slots?ST.slots.slice(0,ST.si).filter(s=>s.t==='yth').length:0;
// the match of my club's U18s in this slot, or null when their season is over
function u18Match(s){
  const id=ST.me.cl;if(!ST.u18){const o=ST.yopp&&ST.yopp[s.w];return{n:s.w/2,o:o==null?null:o,h:true}}
  const m=(u18Rounds(club(id).lg)[s.w/2-1]||[]).find(x=>x.includes(id));return m?{n:s.w/2,o:m[0]===id?m[1]:m[0],h:m[0]===id}:null;
}

/* ---------- the squads ---------- */
// The first eleven places are the first choices. A boy keeps his place from 16 to 18, then a new one takes it; a third of them leave each summer.
const U18SQ=['GK','CB','CB','FBL','FBR','DM','CM','AM','WL','WR','ST','GK','CB','FBL','FBR','CM','AM','WL','WR','ST'];
const u18Id=(cid,k)=>-(cid*100+k+10),u18Club=id=>Math.floor((-id-10)/100);   // below zero, so nobody takes one for a player of the first team
// first names and surnames by country, from the real players: the lists for made-up players are so short that half a league would share a name
let u18Names=null;
function u18Man(g,nat){
  if(!u18Names){
    u18Names={all:new Set()};for(const c of REAL.clubs)for(const p of c.players){const w=p[0].split(' ');u18Names.all.add(p[0]);if(w.length===2&&!/\./.test(p[0])){const x=u18Names[p[4]]=u18Names[p[4]]||[[],[]];x[0].push(w[0]);x[1].push(w[1])}}
    u18Names.from=NATS.map(n=>n[0]).filter(n=>u18Names[n]&&u18Names[n][0].length>=40);
  }
  const p=u18Names[nat||g.pick(u18Names.from)];let n;do n=g.pick(p[0])+' '+g.pick(p[1]);while(u18Names.all.has(n));   // nobody who is real
  return n;
}
function u18Squad(cid){
  const c=club(cid),home=LGN[c.lg].country;
  return U18SQ.map((x,k)=>{
    const t=ST.season+k*7%3,g=R(ST.seed+'|L|u18p|'+cid+'|'+k+'|'+Math.floor(t/3)),yrs=16+t%3,n=u18Man(g,g.chance(.75)?home:null);
    // yrs, not age: with an age the match engine would hold him back as a teenager among men
    return{id:u18Id(cid,k),n,pos:x.replace(/[LR]$/,''),sd:SIDED[x.slice(0,-1)]?x.slice(-1):undefined,yrs,ovr:clamp(Math.round(c.base-12.3+(k<11?1:-1.5)+(yrs-17)*1.5+g.norm(0,2.5)),25,90),ap:0,st:0,mn:0,g:0,a:0,rs:0,cs:0};
  });
}
// a U18 team as the match engine and the line-up want a club
function u18Side(cid){
  const c=club(cid),sq=ST.u18&&cid===ST.me.cl?ST.u18.sq:u18Squad(cid),bp={};for(const p of sq)(bp[p.pos]=bp[p.pos]||[]).push(p);for(const k in bp)bp[k].sort((a,b)=>b.ovr-a.ovr);
  return{id:-1,name:c.name+' U18',sq:sq.map(p=>p.id),_bp:bp};
}

/* ---------- the matches ---------- */
function playU18(s,decide,report){
  const f=u18Match(s),me=ST.me;if(!f)return null;
  const inIt=me.role==='youth',rk=ST.season+'|yth'+s.w,mine=u18Side(me.cl),opp=Object.assign(u18Side(f.o),{id:-2}),hc=f.h?mine:opp,ac=f.h?opp:mine,pl=inIt?decide('yth',rk):null;
  const res=playMatch(hc,ac,rk,{detail:true,upd:true,me:inIt?me:null,play:pl,side:inIt?(f.h?0:1):-1}),no=x=>x.me?0:x.p.id;
  ST.u18.res[f.n]=[f.h?me.cl:f.o,f.h?f.o:me.cl,res.hg,res.ag,res.evs.map(e=>[no(e.sc),e.as?no(e.as):null])];
  return inIt?report(res,'yth','U18 League · Match '+f.n,hc,ac,pl):null;
}
// one round of a division, played: [home, away, goals, goals, [[scorer, assist], ...]]. The scorers take longer, so they come only when asked for
function u18Results(lg,n,round,who){
  const own=ST.u18&&ST.u18.res[n];
  return round.map(([h,a])=>{
    if(own&&own[0]===h&&own[1]===a)return own;
    const d=club(h).base-club(a).base;
    if(!ST.u18){const g=R(ST.seed+'|L|u18|'+LGN[lg].country+'|'+ST.season+'|'+(n-1)+'|'+h+'|'+a);return[h,a,g.pois(clamp(1.3+d*.015,.3,3.5)),g.pois(clamp(1.1-d*.015,.3,3.5)),[]]}
    const g=R(ST.seed+'|L|u18|'+ST.season+'|'+n+'|'+h+'|'+a),hg=Math.min(g.pois(1.42*Math.exp(SLOPE*d)),8),ag=Math.min(g.pois(1.14*Math.exp(-SLOPE*d)),8),evs=[];
    if(who)for(const[c,goals]of[[h,hg],[a,ag]])for(let i=0;i<goals;i++){
      const at=(W,not)=>g.wpick(U18SQ.map((x,k)=>k),k=>k===not?0:W[U18SQ[k].replace(/[LR]$/,'')]*(k<11?1:.3)),k=at(SCW);evs.push([u18Id(c,k),g.chance(.75)?u18Id(c,at(ASW,k)):null]);
    }
    return[h,a,hg,ag,evs];
  });
}
const u18Played=(lg,who)=>{const rs=u18Rounds(lg);return rs.slice(0,u18WeeksPlayed()).flatMap((r,i)=>u18Results(lg,i+1,r,who))};
function u18Table(lg){
  const tab={};for(const c of u18Clubs(lg))tab[c.id]={w:0,d:0,l:0,gf:0,ga:0,p:0};
  for(const[h,a,hg,ag]of u18Played(lg)){
    const H=tab[h],A=tab[a];H.gf+=hg;H.ga+=ag;A.gf+=ag;A.ga+=hg;
    if(hg>ag){H.w++;H.p+=3;A.l++}else if(hg<ag){A.w++;A.p+=3;H.l++}else{H.d++;A.d++;H.p++;A.p++}
  }
  return u18Clubs(lg).map(c=>({id:c.id,t:tab[c.id]})).sort((a,b)=>b.t.p-a.t.p||(b.t.gf-b.t.ga)-(a.t.gf-a.t.ga)||b.t.gf-a.t.gf);
}
// everyone with a goal or an assist this season
function u18Scorers(lg){
  const by=new Map(),names=new Map(),add=(id,k)=>{if(id!=null){const x=by.get(id)||{g:0,a:0};x[k]++;by.set(id,x)}};
  for(const[,,,,evs]of u18Played(lg,1))for(const[s,a]of evs){add(s,'g');add(a,'a')}
  return[...by].map(([id,x])=>{
    if(!id)return{n:ST.me.name,cl:ST.me.cl,me:1,...x};
    const cl=u18Club(id);if(!names.has(cl))names.set(cl,u18Squad(cl));return{n:names.get(cl).find(p=>p.id===id).n,cl,...x};
  });
}
