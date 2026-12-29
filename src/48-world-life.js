/* The world around you moves: a summer transfer window between AI clubs, and managers who get sacked and replaced.
   Clubs shop from weaker clubs, so departures cascade down the divisions and real lower-league players move up;
   made-up players are only created at the bottom when a squad is still short. */
function boardGoal(c){
  const l=LGN[c.lg],cs=ST.W.clubs.filter(x=>x.lg===c.lg).sort((a,b)=>b.base-a.base),n=cs.length,r=cs.findIndex(x=>x.id===c.id)+1;
  const sib=LGN.filter(x=>x.country===l.country),top=Math.max(...sib.map(x=>x.tier)),grp=sib.filter(x=>x.tier===l.tier).length>1;
  if(l.tier===1){
    if(r<=2)return{t:'Challenge for the title',max:2};
    const eu=euNext(c.lg),cl=eu[0][1],all=eu.reduce((t,x)=>t+x[1],0);
    if(r<=cl)return{t:'Qualify for the Champions League',max:cl};
    if(r<=all+1)return{t:'Qualify for Europe',max:all};
    if(r<=n-6)return{t:'Finish in the top half',max:Math.floor(n/2)};
    return{t:'Avoid relegation',max:n-3};
  }
  const up=grp?2:3;
  if(r<=Math.max(3,up+1))return{t:'Win promotion',max:up};
  if(r<=n-6||l.tier===top)return{t:'Finish in the top half',max:Math.floor(n/2)};
  return{t:'Avoid relegation',max:n-3};
}

function posOf(c){return table(c.lg).findIndex(x=>x.id===c.id)+1}
const ordE=n=>n+(['th','st','nd','rd'][(n%100>>3^1&&n%10<4)?n%10:0]||'th');
const newsTr=(t)=>addNews('tr',t);
function moveAI(p,from,to,fee,free){
  const W=ST.W;from.sq=from.sq.filter(x=>x!==p.id);to.sq.push(p.id);p.cl=to.id;from._bp=null;to._bp=null;from._av=null;to._av=null;
  p.wg=wageFor(to,wageVal(p.ovr,p.age,p.pa,to,p.pk));p.ce=ST.season+(p.age>=31?1:3)+((p.id*7+ST.season)%3);p.jn=ST.season;
  const me=ST.me,mine=me.cl===to.id||me.cl===from.id,big=fee>=25||mine||p.ovr>=84;
  if(big)_moves.push([p.n,to.id,()=>{
  newsTr(`${p.n} joins ${to.name} from ${from.name}${free?' on a free':' for '+fmtM(fee)}`);
  if(mine)addMsg('club',me.cl===to.id?'New signing: '+p.n:'Departure: '+p.n,me.cl===to.id?`${to.name} have signed ${p.n} (${plab(p)}, ${p.age}) from ${from.name}${free?' on a free transfer':' for '+fmtM(fee)}.${p.pos===me.pos?' He plays in your position.':''}`:`${p.n} has left for ${to.name}${free?' on a free':' for '+fmtM(fee)}.${p.pos===me.pos?' One less player ahead of you for a place.':''}`);
  }]);
}
// The summer's moves are announced once every squad is final: in the seasons with real squads, those can undo a move
const _moves=[];
function tellMoves(){for(const[n,to,tell]of _moves.splice(0))if(club(to).sq.some(id=>ST.W.pl[id].n===n))tell()}
/* Summer window. Three kinds of move, in this order:
     1. veterans (releaseVeterans): expired deals, 31 and over, to a club where they would still play
     2. upgrades: a club short of a starter buys one, from below, from a rival now and then, or a squad player from above
     3. squad players: a good player stuck on the bench steps down a level to play
   Nobody who joined in the last two summers moves again, direct rivals almost never trade, clubs in the third tier and below
   shop at home, and a club sells a key player only if the buyer is a real step up. */
const RIVALS=['Arsenal|Tottenham','Arsenal|Chelsea','Chelsea|Tottenham','Liverpool|Manchester United','Liverpool|Everton','Manchester City|Manchester United','Leeds|Manchester United','Newcastle|Sunderland','Brighton|Crystal Palace','Aston Villa|Birmingham','Barcelona|Real Madrid','Atletico Madrid|Real Madrid','Real Betis|Sevilla','Athletic Club|Real Sociedad','Barcelona|Espanyol','AC Milan|Inter','Inter|Juventus','AS Roma|Lazio','Juventus|Torino','AS Roma|Napoli','Bayern München|Borussia Dortmund','Borussia Dortmund|FC Schalke 04','1. FC Köln|Borussia Mönchengladbach','Marseille|Paris Saint Germain','Lyon|Marseille','Lille|Lens','Nice|Monaco'];
const _RV=new Set(RIVALS.map(x=>x.split('|').sort().join('|')));
const isRival=(a,b)=>_RV.has([a.name,b.name].sort().join('|'));
const TW={stay:2,rival:.04,home:1,lang:.8,abroadT2:-2.5,age:.7,peer:.1,key:.2,step:4,out:.13,star:88,rundown:.12};
const settled=p=>p.jn!=null&&ST.season-p.jn<TW.stay;            // joined this summer or last
const expired=p=>p.ce!=null&&p.ce<=ST.season;                   // his deal is up this summer (ST.season is already the new season)
const depthOf=(c,p)=>(byPos(c)[p.pos]||[]).findIndex(x=>x.id===p.id);   // 0 = first choice
// may this pair of clubs do business over this player at all?
function canTrade(p,from,to,g){
  if(from.id===to.id||settled(p))return false;
  const a=LGN[from.lg],b=LGN[to.lg];
  if(a.country!==b.country&&(a.tier>=3||b.tier>=3))return false;
  if(isRival(from,to)&&!g.chance(TW.rival))return false;
  return true;
}
// how much the buyer likes the move beyond the player's rating: home country, his own country, and age
function fitOf(p,from,to){
  const a=LGN[from.lg],b=LGN[to.lg];
  return(a.country===b.country?TW.home:b.tier===2?TW.abroadT2:0)+(p.nat===b.country?TW.lang:0)-Math.max(0,p.age-26)*TW.age+(p.age<=23?1:0);
}
function summerWindow(g){
  const W=ST.W,byP={};
  for(const p of W.pl){if(p&&p.cl>=0&&!isX(p.cl))(byP[p.pos]=byP[p.pos]||[]).push(p)}
  const clubs=W.clubs.slice().sort((a,b)=>b.base-a.base);let moves=0,spent=0;
  for(const c of clubs){
    let budget=clubMeans(c)*1.4,signed=0;const bp=byPos(c),needs=[],T1=LGN[c.lg].tier;
    for(const pos in NSL){const L=bp[pos]||[];
      for(let i=0;i<NSL[pos];i++){
        const sd=SIDED[pos]?(i?'R':'L'):null,p=sd?L.find(x=>x.sd===sd):L[i];
        if(!p||p.ovr<c.base-(c.base>=78?1.5:3)||(p.age>=31&&g.chance(.4)))needs.push({pos,sd,cur:p?p.ovr:0});
      }}
    g.shuffle(needs);
    for(const nd of needs){
      if(signed>=(T1===1?4:3))break;
      let best=null;
      for(const p of byP[nd.pos]||[]){
        if(p.cl===c.id||p.cl<0||p.age>31||p.age<18||(nd.sd&&p.sd!==nd.sd))continue;
        if(p.ovr<Math.max(nd.cur+2,c.base-5))continue;
        const sc=W.clubs[p.cl],step=c.base-sc.base,d=depthOf(sc,p),starts=d>=0&&d<NSL[p.pos];
        if(starts){   // a regular leaves for a real step up; between equals only now and then, and never downwards
          if(step<1&&!(step>-3&&g.chance(TW.peer)))continue;
          if(step<TW.step&&p.ovr>=sc.base+3&&!g.chance(p.ovr>=TW.star?TW.key/4:TW.key))continue;   // a star is not for sale to a near-equal
        }else if(step<-14)continue;
        if(!canTrade(p,sc,c,g))continue;
        const v=valueFor(p.ovr,p.age,p.pa,sc),free=expired(p),fee=free?0:v;
        if(fee>budget||(!free&&v>clubMeans(c)))continue;
        const s=p.ovr+fitOf(p,sc,c)-fee*.015+g.r()*2.5;
        if(!best||s>best.s)best={p,sc,v,free,s};
      }
      if(!best)continue;
      // the selling club wants a fair fee, more for key players (the real fee/value spread runs 0.6x to 1.7x)
      const fee=best.free?0:Math.round(best.v*(.85+g.r()*.45)*10)/10;
      if(fee>budget)continue;
      moveAI(best.p,best.sc,c,fee,best.free);budget-=fee;spent+=fee;signed++;moves++;
    }
  }
  // squad players who should be starting somewhere: 21-30, not first or second in line, good enough for the club below
  for(const c of clubs){
    if(LGN[c.lg].tier>2)continue;let out=0;
    for(const id of c.sq.slice()){
      const p=W.pl[id];if(out>=2)break;
      if(!p||p.age<21||p.age>30||settled(p)||p.pos==='GK'&&p.age<25)continue;
      const d=depthOf(c,p);if(d<NSL[p.pos]+1||!g.chance(TW.out))continue;
      let best=null;
      for(const t of clubs){
        if(t.base>=c.base-2||t.base<Math.max(c.base-14,p.ovr-8)||t.sq.length>=30||!canTrade(p,c,t,g))continue;
        const L=byPos(t)[p.pos]||[],bar=L[NSL[p.pos]-1];if(bar&&p.ovr<bar.ovr+1)continue;
        const v=valueFor(p.ovr,p.age,p.pa,c),fee=expired(p)?0:Math.round(v*(.7+g.r()*.35)*10)/10;if(fee>clubMeans(t))continue;
        const s=t.base+fitOf(p,c,t)+g.r()*6;if(!best||s>best.s)best={t,fee,s};
      }
      if(best){moveAI(p,c,best.t,best.fee,best.fee===0);spent+=best.fee;moves++;out++}
    }
  }
  W.lastWindow={s:ST.season,moves,spent:Math.round(spent)};
}
// AI contracts: every player has an end date; older players' deals run out and some are released to find a new club
function ensureContracts(g){for(const p of ST.W.pl)if(p&&p.cl>=0&&p.ce==null)p.ce=ST.season+1+g.int(0,4)}
function releaseVeterans(g){
  const W=ST.W;
  for(const c of W.clubs)for(const id of c.sq.slice()){const p=W.pl[id];if(!p||!expired(p))continue;
    let to=null;
    if(p.age>=31&&p.ovr<c.base-1&&g.chance(.5)){
      // a club a level or two down where he would be first or second choice, usually in the same country
      let bs=-1e9;
      for(const t of W.clubs){
        if(t.base>=c.base-1||t.base<p.ovr-6||t.base>p.ovr+3||t.sq.length>=30||!canTrade(p,c,t,g))continue;
        const L=byPos(t)[p.pos]||[],bar=L[NSL[p.pos]];if(bar&&p.ovr<bar.ovr)continue;
        const same=LGN[t.lg].country===LGN[c.lg].country,s=t.base+(same?3:0)+(p.nat===LGN[t.lg].country?2:0)+g.r()*5;if(s>bs){bs=s;to=t}
      }
    }
    if(to)moveAI(p,c,to,0,true);
    else if(p.age<31&&p.ce===ST.season&&g.chance(TW.rundown))continue;   // runs his deal down: anyone in the window below can sign him for nothing
    else p.ce=ST.season+(p.age>=33?1:p.age>=31?g.int(1,2):g.int(2,5));   // re-signed
  }
}

/* ---------- managers ---------- */
// c.exm: the managers this club sacked and when. It does not take one back for 3 seasons, from the free list, from another club or as a new name
const sackedHere=(c,n)=>(c.exm||[]).some(x=>x.n===n&&ST.season-x.s<=3);
function genMgr(c){const g=R('mgr|'+c.id+'|'+ST.season),p=POOLS[poolOf(LGN[c.lg].country)]||POOLS[Object.keys(POOLS)[0]];let n;do n=g.pick(p[0])+' '+g.pick(p[1]);while(sackedHere(c,n));return n}
function appoint(c,g,depth){
  const W=ST.W;W.mfree=W.mfree||[];
  // first choice: a manager overachieving at a smaller club; then the best recently-sacked one; then a new face
  if(depth&&(c.id===ST.me.cl||c.id===ST.me.parent))newEyes();   // another club took his manager
  const poach=depth<1?W.clubs.filter(x=>x.id!==c.id&&x.mgr&&!sackedHere(c,x.mgr)&&x.base<c.base-2&&x.base>c.base-14&&posOf(x)<=boardGoal(x).max-2).sort((a,b)=>b.base-a.base)[0]:null;
  const fa=W.mfree.filter(m=>m.lvl>=c.base-8&&ST.season-m.s<=4&&!sackedHere(c,m.n)).sort((a,b)=>b.lvl-a.lvl)[0];
  if(poach&&g.chance(.55)){c.mgr=poach.mgr;poach.mgr=null;appoint(poach,g,depth+1);return'from '+poach.name}
  if(fa&&g.chance(.8)){c.mgr=fa.n;W.mfree.splice(W.mfree.indexOf(fa),1);return'after leaving '+fa.from}
  c.mgr=genMgr(c);return'his first job at this level';
}
function sack(c,g,why){
  const W=ST.W,me=ST.me;W.mfree=W.mfree||[];const old=mgr(c);
  W.mfree.push({n:old,lvl:c.base,s:ST.season,from:c.name});if(W.mfree.length>60)W.mfree.shift();
  c.exm=(c.exm||[]).filter(x=>ST.season-x.s<=3);c.exm.push({n:old,s:ST.season});
  const how=appoint(c,g,0);c.ea=(c.ea||0)+.04;   // a small new-manager bounce
  W.mchanges=(W.mchanges||0)+1;
  if(c.lg<NTOP||c.id===me.cl)addNews('mg',`${c.name} sack ${old} ${why}; ${c.mgr} takes over (${how})`);
  if(c.id===me.cl||(me.parent>=0&&c.id===me.parent)){addMsg('club','New manager: '+c.mgr,`${old} has been sacked ${why}. ${c.mgr} takes over (${how}). Everyone starts again in his eyes.`);newEyes()}
}
// run at the end of a season (mid=false) and at the in-season reviews (mid=true). At the end it leaves out clubs where next season's real manager is known: he takes over whatever happened
const realNext=c=>{const H=REAL.hist&&REAL.hist[String(ST.season+1)];return!!(H&&H[c.id]&&H[c.id].mgr||mgrThen(ST.season+1,c.id))};
function managerReview(mid){
  const W=ST.W,g=R(ST.seed+'|L|mgr|'+ST.season+(mid?'|'+ST.si:''));
  for(const c of W.clubs){
    if(!mid&&realNext(c))continue;
    const n=table(c.lg).length,pos=posOf(c),bad=pos-boardGoal(c).max,played=c.t.w+c.t.d+c.t.l;
    if(mid&&played<10)continue;
    let p=0;
    if(mid)p=bad>=6?.16:bad>=3?.06:0;
    else p=bad>=6?.6:bad>=3?.35:bad>=1?.15:.06;   // even a good season sees some managers leave or retire
    if(g.chance(p))sack(c,g,mid?'mid-season, with the club '+ordE(pos):'after finishing '+ordE(pos));
  }
}
