/* My career in totals, for the Career tab. Single matches are not kept.
   A line is [apps, starts, goals, assists, clean sheets, minutes, rating sum, won, drawn, lost], of the matches I played in.
   A season has them per competition: me.ss.by while it runs, and `by` on its row in me.rows after that. A row without `by` is from before this was saved.
     by = {c: club matches, n: country matches under "World Cup|2030" (the calendar year), y: youth matches}
   me.cst has what runs through the whole career, club matches only: opp, mgr (whoever was in charge that day), ha (Home, Away, Neutral ground) and rec, the records. */
const newBy=()=>({c:{},n:{},y:{}});
const newStats=()=>({opp:{},mgr:{},ha:{},rec:{hat:0,most:null,run:0,best:null,pm:0,pmGap:0,deb:null,goal:null}});
const sumLine=(o,k,x)=>{const l=o[k]=o[k]||x.map(()=>0);x.forEach((v,i)=>{l[i]=Math.round((l[i]+v)*1000)/1000})};   // a save keeps 3 decimals
const logKind=l=>/^U18 /.test(l.c)?'y':l.c.startsWith(ST.me.nat+' · ')||TOURRE.test(l.c)?'n':'c';
// "PL · Matchday 3" is the Premier League, and the groups of a division are one competition
const logComp=l=>{const[c,part]=l.c.split(' · '),k=logKind(l);if(k==='n')return c===ST.me.nat?part:c;const lg=/ · Matchday \d+$/.test(l.c)&&LGN.find(x=>x.s===c);return lg?lg.n.replace(/ G\d$/,''):c};
// every match of my clubs and country, for good: the season's own log is emptied each summer. key names its report while that is kept
const matchKey=r=>[r.c,r.wk,r.h,r.a,r.hg,r.ag].join('|');
function keepMatch(l,key){(ST.me.log=ST.me.log||[]).push([ST.season,l.c,l.o,l.gf,l.ga,l.h,l.rt,l.g,l.a,l.mn,key,l.nt?1:0])}

/* Club records within my save: the best of the men I have played with, at each club I have played for. My own figures are in me.rows.
   C = {from, last, p:{name:[apps,goals,assists]}, top:[goals in a season,name,season], young:[age,name,season], old:[age,name,season]} */
function addClub(C,men,s){
  for(const m of men){
    if(!m.ap)continue;sumLine(C.p,m.n,[m.ap,m.g,m.a]);
    if(!m.g)continue;
    if(!C.top||m.g>C.top[0])C.top=[m.g,m.n,s];
    if(!C.young||m.age<C.young[0])C.young=[m.age,m.n,s];
    if(!C.old||m.age>C.old[0])C.old=[m.age,m.n,s];
  }
  return C;
}
// shortcut: a team-mate who joined in January brings the goals he scored elsewhere that season, the game keeps one total a season
const squadOf=id=>ST.W.pl.filter(p=>p&&p.cl===id);
function keepClub(){
  const me=ST.me,n=club(me.cl).name,s=label(ST.season),K=me.crec=me.crec||{},C=K[n]=K[n]||{from:s,p:{}};
  addClub(C,squadOf(me.cl),s).last=s;
}

/* For the hidden records: what only the match itself can tell. me.tal = {cards, out, inj: a count per season, debut: a hat-trick on a club debut} */
const outBox=p=>p[3]&1&&!(p[3]&2)&&!(p[1]<=17&&p[0]>=22&&p[0]<=78);
function tallyMatch(r,m,club_,red,inj){
  const me=ST.me,T=me.tal=me.tal||{cards:{},out:{},inj:{},debut:null},s=label(ST.season),add=(k,n)=>{if(n)T[k][s]=(T[k][s]||0)+n};
  if(inj)add('inj',1);
  if(!club_)return;
  add('cards',(m.yc||0)+(red?1:0));add('out',(m.map.s||[]).filter(outBox).length);
  const name=club(me.cl).name;
  if(m.g>=3&&!T.debut&&clubSS(me,'ap')===1&&!me.rows.some(y=>!y.youth&&y.ap&&y.club===name))T.debut={s,club:name,o:r.sd?r.h:r.a,g:m.g};
}

/* My rivals: real players on my road, in my position, about my age and level, at a club of about my club's standing. So no stars until I am one.
   Potential plays no part. Those of last season stay while they still fit. */
function pickRivals(prev=[]){
  const me=ST.me;if(me.cl<0||me.role==='youth')return[];
  const base=club(me.cl).base,far=p=>(prev.includes(p.n)?-100:0)+Math.abs(p.ovr-me.ovr)+Math.abs(p.age-me.age)/2+Math.abs(club(p.cl).base-base)/10;
  return ST.W.pl.filter(p=>p&&!p.fk&&p.cl>=0&&p.cl!==me.cl&&p.pos===me.pos&&Math.abs(p.age-me.age)<=2&&p.ovr>=me.ovr-3&&p.ovr<=me.ovr+2&&Math.abs(club(p.cl).base-base)<=8)
    .sort((a,b)=>far(a)-far(b)||a.n.localeCompare(b.n)).slice(0,3).map(p=>p.n);
}
const chooseRivals=()=>{ST.me.rv={s:ST.season,n:pickRivals(ST.me.rv&&ST.me.rv.n)}};

// l is a line of ST.mineLog for a match I played in, boss my club's manager that day, best whether I was the player of the match
function careerAdd(l,boss,best){
  const me=ST.me,by=me.ss.by;if(!by)return;
  const k=logKind(l),comp=logComp(l),x=[1,l.m==='start'?1:0,l.g,l.a,me.pos==='GK'&&!l.ga&&l.mn>=60?1:0,l.mn,l.rt,l.gf>l.ga?1:0,l.gf===l.ga?1:0,l.gf<l.ga?1:0];
  sumLine(by[k],k==='n'?comp+'|'+matchYear(l.wk):comp,x);if(k!=='c')return;
  const S=me.cst,r=S.rec,old=me.rows.filter(y=>!y.youth&&!y.by),m={s:label(ST.season),c:comp,t:club(me.cl).name,o:l.o,h:l.h,gf:l.gf,ga:l.ga};
  sumLine(S.opp,l.o,x);sumLine(S.mgr,boss,x);sumLine(S.ha,(l.nt??/ · Final$/.test(l.c))?'Neutral ground':l.h?'Home':'Away',x);
  if(!r.deb&&!old.some(y=>y.ap))r.deb=m;   // a first time is only known when nothing before it is missing
  if(l.g&&!r.goal&&!old.some(y=>y.g))r.goal=m;
  if(l.g>=3)r.hat++;
  if(l.g>(r.most?r.most.n:0))r.most=Object.assign({n:l.g},m);
  r.run=l.g?r.run+1:0;if(r.run>(r.best?r.best.n:0))r.best={n:r.run,s:m.s};
  if(best)r.pm++;
}
// a save from before all this: the season it is in comes from the match log, if the log agrees with the season's totals. Older seasons keep only what they have
function fillStats(){
  const me=ST.me,ss=me.ss;if(me.cst)return;me.cst=newStats();if(!ss)return;
  const log=ST.mineLog,mine=log.filter(l=>l.rt!=null),KINDS={c:['lg','cup','eu'],n:['nat'],y:['yth']},F={ap:()=>1,st:l=>l.m==='start'?1:0,g:l=>l.g,a:l=>l.a,mn:l=>l.mn};
  const agrees=Object.keys(KINDS).every(k=>Object.keys(F).every(f=>mine.filter(l=>logKind(l)===k).reduce((t,l)=>t+F[f](l),0)===KINDS[k].reduce((t,x)=>t+ss[x][f],0)));
  if(!agrees||mine.some(l=>l.wk==null))return;
  ss.by=newBy();const row=me.rows[me.rows.length-1];if(row&&!row.youth&&row.s===label(ST.season))row.by=ss.by;   // the season is over, the next one has not begun
  log.forEach((l,i)=>{
    if(l.rt==null)return;const h=ST.hist[log.length-1-i],rep=h&&h.c===l.c&&h.wk===l.wk&&h.motm;   // only the last 40 reports are kept
    if(!rep&&logKind(l)==='c')me.cst.rec.pmGap=1;
    careerAdd(l,bossAt(l.wk),!!(rep&&rep.me));
  });
}
// who managed my club in week w of this season, going back through the changes the game told me about
// shortcut: a manager another club took is only found while its headline is kept (the last 40), else his matches count for the man who came after him. It only touches the one season an old save is opened in
function bossAt(w){
  const c=club(ST.me.cl),now=label(ST.season)+' · wk ',at=s=>s.startsWith(now)?+s.slice(now.length):-1,ch=[];
  for(const m of ST.inbox)if(m.title.startsWith('New manager: '))ch.push({w:at(m.s),now:m.title.slice(13),old:m.body.split(' has been sacked')[0]});
  let name=mgr(c);
  for(const n of ST.news){const m=n.k==='mg'&&/; (.+) takes over \(from (.+)\)$/.exec(n.t);if(m&&m[2]===c.name)ch.push({w:at(n.s),now:null,old:m[1]})}
  ch.sort((a,b)=>b.w-a.w);
  for(const x of ch)if(x.w>=w&&(x.now===null||x.now===name))name=x.old;
  return name;
}
