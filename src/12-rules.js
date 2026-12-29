/* Everything in the game that follows real life by year, in one place. A season is named by its first year: 2019 is 2019/20.
   The sources for each rule are in docs/RULES.md. */
/* The individual awards given at the New Year of season s (judged on the calendar year s), or at its end (judged on the season).
   size: how many are on the shortlist, and only they get votes. y: the year the award is known by. age: the oldest who can win.
   once: nobody wins it twice. gk: goalkeepers only */
function awardsAt(s,newYear){
  const L=[],add=(k,name,size,o)=>L.push(Object.assign({k,name,size},o));
  if(newYear){
    if(s<=2021&&s!==2020)add('bdo',s<=2015?"FIFA Ballon d'Or":"Ballon d'Or",s<=2015?23:30,{y:s});   // none in 2020
    add('gboy','Golden Boy',s<=2022?20:25,{y:s,age:20,once:1});
    if(s>=2018&&s<=2021&&s!==2020)add('kopa','Kopa Trophy',10,{y:s,age:20});
    if(s===2019||s===2021)add('yashin','Yashin Trophy',10,{y:s,gk:1});
  }else if(s>=2021){   // from 2022 France Football judges the season, August to July, and gives the prizes that autumn
    add('bdo',"Ballon d'Or",30,{y:s+1});add('kopa','Kopa Trophy',10,{y:s+1,age:20});add('yashin','Yashin Trophy',10,{y:s+1,gk:1});
  }
  return L;
}
// is the next Ballon d'Or judged on the calendar year, and how long is its shortlist
const bdoByYear=()=>ST.season<2021||ST.season===2021&&ST.nyDone!==2021;
const bdoSize=()=>bdoByYear()&&ST.season<=2015?23:30;

/* The summer tournament at the end of season s, or in the middle of it: the 2022 World Cup was played in November and December,
   and Euro 2020 in the summer of 2021 */
function tourOf(s){
  if(s===2022)return{y:2022,name:'World Cup',winter:true};
  const y=s+1===2020?0:s===2020?2021:s+1;
  if(y===2021)return{y,name:'European Championship'};
  if(y===0||y%2||y===2022)return null;
  return{y,name:y%4===0?'European Championship':'World Cup'};
}
// the World Cup has had a round of 32 since 2026
const tourRounds=t=>t.name==='World Cup'&&t.y>=2026?8:7;
// the Nations League began in 2018
const breakName=(i,s)=>['Qualifier','Friendly','Qualifier',s>=2018?'Nations League':'Friendly'][i];
// the same with the tournament a qualifier is for: the next one, past the Covid season's own summer and a winter World Cup already being played
const intName=(i,s)=>{const n=breakName(i,s);if(n==='Friendly')return'International friendly';if(n!=='Qualifier')return n;
  let x=s===2020||s===2022?s+1:s;while(!tourOf(x))x++;return(tourOf(x).name==='World Cup'?'World Cup':'Euro')+' qualifier'};
// weeks a season stood still: Covid stopped play from March to June 2020, and the World Cup split 2022/23
const gapWeeks=(s,w)=>s===2019&&w>=31?13:s===2022&&w>=15?6:0;
// leagues ended early in 2020, after this many matches, and were settled on points a game
const STOPPED={'Ligue 1':28,'Ligue 2':28,'Ligue 3':25,'League One':35,'League Two':37};
const leagueStop=lg=>ST.season===2019&&STOPPED[LGN[lg].n]||99;
// no crowds from the restart in 2020 to the end of 2020/21, so no home advantage
const closedDoors=()=>ST.season===2020||ST.season===2019&&((ST.slots&&ST.slots[ST.si-1])||{}).w>=31;
// how many changes a club of league lg may make in week w
function subsMax(lg,s,w){
  if(s>=2022||s===2019&&w>=31)return 5;
  if(s<2019||s===2019)return 3;
  const l=LGN[lg]||{},efl=l.country==='England'&&l.tier>1;
  if(efl)return s===2020&&w>=14?5:3;   // the EFL went back to five from 20 November 2020, and to three in 2021/22
  return l.n==='Premier League'?3:5;
}
// Covid: the Champions League and Europa League of 2019/20 finished in August, from the quarter-finals as single matches
const oneLeg=(s,rd)=>rd===4||s===2019&&rd>=2;

/* What each competition was normally called, from the season given on. The game keeps one name of its own for each (so that a cabinet or a
   list of winners does not split when a sponsor changes) and shows the season's */
const NAMED={
  'League Cup':[[2013,'Capital One Cup'],[2016,'EFL Cup'],[2017,'Carabao Cup']],
  'EFL Trophy':[[2013,"Johnstone's Paint Trophy"],[2016,'Checkatrade Trophy'],[2019,'Leasing.com Trophy'],[2020,"Papa John's Trophy"],[2023,'Bristol Street Motors Trophy'],[2024,'Vertu Trophy'],[2026,"Jersey Mike's Trophy"]],
  'Conference League':[[2013,'Europa Conference League'],[2024,'Conference League']],
  'Ligue 3':[[2013,'Championnat National'],[2026,'Ligue 3']],
  'Primera Federación':[[2013,'Segunda División B'],[2021,'Primera División RFEF'],[2022,'Primera Federación']]
};
const nameIn=(name,s)=>{const L=NAMED[name];return L?L.reduce((a,[y,n])=>y<=s?n:a,L[0][1]):name};
// every such name in a text, as season s had it
const namesIn=(text,s)=>text.replace(/\b(League Cup|EFL Trophy|Conference League|Ligue 3|Primera Federación)\b/g,m=>nameIn(m,s));
// back to the game's own name, from any season's
const ownName=text=>Object.keys(NAMED).find(k=>NAMED[k].some(x=>x[1]===text))||text;

/* where a club stands, in words. rows: a table from the top, each {name, pts, left (games still to play), zone}. i: my row. Returns what comes after "2nd, ".
   Until the last third of the season it names the club one place above (below, for the leaders). In the last third it speaks of the closest race that is still open:
   a race already won or lost is never mentioned. title: there is a title to win (not in European groups) */
function posLine(rows,i,games,title){
  const me=rows[i],n=(d,word)=>d+' point'+(d===1?'':'s')+' '+word,max=r=>r.pts+3*r.left;
  const near=()=>{const o=rows[i?i-1:1];if(!o)return'';const d=Math.abs(o.pts-me.pts);return d?n(d,(i?'behind ':'clear of ')+o.name):'level on points with '+o.name};
  if(me.left>games/3)return near();
  const ks=[];
  rows.forEach((r,j)=>{const z=rows[j+1]&&rows[j+1].zone;if(r.zone&&!/^Releg/.test(r.zone)&&r.zone!==z)ks.push({k:j+1,z:r.zone})});
  if(title&&!ks.some(b=>b.k===1))ks.unshift({k:1,z:'title'});else if(title)ks[0]={k:1,z:'title'};
  const down=rows.findIndex(r=>/^Releg/.test(r.zone||''));if(down>0)ks.push({k:down,z:'safety'});
  const over=rows.every(r=>!r.left);
  let best=null;
  for(const b of ks){
    const inside=i<b.k,other=rows[inside?b.k:b.k-1];if(!other)continue;
    const won=rows.filter(r=>r!==me&&max(r)>=me.pts).length<b.k,lost=rows.filter(r=>r!==me&&r.pts>max(me)).length>=b.k;
    if(over||won||lost)continue;
    const d=Math.abs(me.pts-other.pts),near=Math.abs(b.k-.5-i);if(!best||d<best.d||d===best.d&&near<best.near)best={d,near,inside,other,z:b.z};   // level gaps: the line nearest his place
  }
  if(!best)return near();
  const{d,inside,other,z}=best,places=z.replace(/ place$/,' places').replace(/^(Promotion|Relegation|Play-off)/,w=>w.toLowerCase());
  if(!d)return'level on points with '+other.name+(z==='title'?' in the title race':z==='safety'?' in the fight against relegation':' for '+(z==='Promotion place'?'promotion':'the '+places));
  if(z==='title')return n(d,(inside?'clear of ':'behind ')+other.name+' in the title race');
  if(z==='safety')return n(d,inside?'clear of relegation':'from safety');
  return n(d,(inside?'inside ':'behind ')+(z==='Promotion place'?'the promotion places':'the '+places));
}
