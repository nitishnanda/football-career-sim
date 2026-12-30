/* Bringing old saves up to date. No browser code here: the website (55-saves.js) and the iPhone app (56-bridge.js) both use it. */
// Saves are upgraded, never rejected: missing fields get defaults here, and upgradeSave() rebuilds anything whose shape
// changed once the save is loaded (below).
function migrate(s){
  if(!s||!s.me||!s.W)return null;
  s._from=s.v||1;s.v=VER;s.inbox=s.inbox||[];s.archive=s.archive||[];s.mid=s.mid||1;s.bud=s.bud==null?2:s.bud;s.yr0=s.yr0==null?(s.season||2026)-8:s.yr0;
  const m=s.me;m.tx=m.tx||{};m.trust=m.trust||60;m.caps=m.caps||0;m.ig=m.ig||0;m.tn=m.tn||0;m.wf=m.wf||3;m.frame=m.frame||'Athletic';
  if(m.ss&&!m.ss.nat)m.ss.nat=z0();
  return s;
}

/* Bring a save from any earlier version up to date. Everything about the career and the world is kept; fields added since
   get sensible values. If the season's structure itself changed (the cup and European formats), the current season is
   restarted from matchday 1 so it runs on the new rules, and the player is told. */
function upgradeSave(){
  const S=ST,W=S.W,me=S.me,g=R(S.seed+'|upgrade|'+S.season);let notes=[];
  S.news=S.news||[];S.hist=S.hist||[];S.hof=S.hof||[];S.mineLog=S.mineLog||[];S.res=S.res||{};
  me.archHidden=me.archHidden||0;me.peak=me.peak||me.ovr;if(!ARX[me.pos][me.arch]&&!ARALIAS[me.arch])me.arch=Object.keys(ARX[me.pos])[0];
  for(const k of['lg','cup','eu','yth','nat'])if(me.ss&&me.ss[k])for(const f of['dr','tk','ic','bl','du','duw','dra','past','fd','fc','sv','yc','sot'])me.ss[k][f]=me.ss[k][f]||0;
  // v15: ability is now built from physical / technical / IQ components (see COMPS). Rescale each player's potential so today's rating is unchanged.
  const oldF=a=>F[clamp(Math.round(a),7,43)-7];
  if(S._from&&S._from<15){
    me.pks=clamp(Math.round(R(S.seed+'|pks').norm(0,2.2)*10)/10,-5,5);me.tks=clamp(Math.round(R(S.seed+'|tks').norm(0,2.2)*10)/10,-5,5);me.iqs=clamp(Math.round(R(S.seed+'|iqs').norm(0,3.2)*10)/10,-7,7);
    me.pa=Math.round(me.pa*oldF(me.age)/fOf(me,me.age)*10)/10;
    for(const p of W.pl){if(!p)continue;shiftsOf(p);p.pa=Math.round(p.pa*oldF(p.age)/fOf(p,p.age)*10)/10;delete p.sks}
    notes.push('separate physical, technical and IQ peaks');
  }
  // v18/v19: wingers and full-backs have a side (LW / RW, LB / RB)
  if(SIDED[me.pos]&&!me.sd)me.sd=me.foot==='Left'?'L':'R';
  for(const pos of['W','FB'])for(const c of W.clubs){const ws=c.sq.map(id=>W.pl[id]).filter(p=>p&&p.pos===pos&&!p.sd).sort((a,b)=>b.ovr-a.ovr);if(ws.length){const m=assignSides(ws);for(const p of ws)p.sd=m.get(p)}}
  for(const p of W.pl)if(p&&SIDED[p.pos]&&!p.sd)p.sd=sideHash(p.n);
  if(!me.bkr)me.bkr={};
  for(const k of Object.keys(me.bkr))if(me.bkr[k].v!==5)delete me.bkr[k];   // the rating breakdown moved to five category scores
  if(ST.mineLog)for(const l of ST.mineLog)if(l.bd&&l.bd.length!==5)l.bd=null;
  if(!me.sdev)me.sdev={};
  if(!me.amax)me.amax=Object.assign({},me.attr);
  if(me.pks==null)me.pks=0;if(me.tks==null)me.tks=0;if(me.iqs==null)me.iqs=0;delete me.sks;
  let wages=0;
  for(const p of W.pl){if(!p)continue;
    if(p.pk==null)p.pk=p.age>=29?Math.min(p.ovr+12,Math.round(p.ovr/fOf(p,p.age))):p.ovr;
    if(!Array.isArray(p.x))p.x=[];p.mn=p.mn||0;p.st=p.st||0;
  }
  for(const c of W.clubs){c._bp=null;c._av=null;for(const id of c.sq){const p=W.pl[id];if(p&&p.wg==null){p.wg=wageFor(c,wageVal(p.ovr,p.age,p.pa,c,p.pk));wages++}}}
  if(wages)notes.push('player wages');
  if(!W.q0)W.q0=topDist();
  ensureContracts(g);
  // v20: every cup by its own rules. The season under way keeps its five cups as they were, one match a tie, and the others start with the next one
  if(S.cup&&S.cup[0]&&S.cup[0].nr!=null){
    const W8=[2,7,11,15,21,25,33,38];S.cups={};
    S.cup.forEach(({names,ent,cur,rounds,byes,win},i)=>{S.cups[mainCup(i)]={old:i,R:names.map((n,r)=>({n,w:[W8[8-names.length+r]],et:1,nt:r===names.length-1?1:0,to:0})),ent,cur,rounds,byes,win}});
    for(const k in S.cups){const c=S.cups[k];let f=c.cur.length;for(let r=c.rounds.length;r<c.R.length;r++){f+=c.ent[r]?c.ent[r].length:0;const p=2**Math.floor(Math.log2(f));f=c.R[r].to=p===f?f/2:p}while(c.ent.length<c.R.length)c.ent.push([])}
    delete S.cup;
  }
  const oldCups=!S.cups,oldEu=!S.eu||!S.eu.ucl||!S.eu.ucl.teams;
  if((oldCups||oldEu)&&S.phase==='play'){
    setupSeason();S.me.role=calcRole();S.pend={t:'train'};
    notes.push('the new cup and European formats (this season restarts from matchday 1)');
  }
  // the summer tournament follows the real calendar. A save from before that can hold one its season never had (Euro 2020 was played in 2021),
  // lack one it did (that Euro, the winter World Cup, a continental cup) or be a round short of the 2026 World Cup. One already under way or over is left as it is
  if(S.phase==='play'&&S.slots&&!(S.pend&&S.pend.t==='season')){
    const name=x=>x.n||(tourOf(S.season)||{}).name,begun=new Set(S.slots.slice(0,S.si).filter(x=>x.t==='tour').map(name));
    const L=S.slots.filter((x,i)=>x.t!=='tour'||i<S.si||begun.has(name(x)));
    for(const t of toursOf(S.season,S.me.nat)){
      if(begun.has(t.name))continue;
      const at=t.w<47?L.findIndex(x=>x.w>t.w):L.length;
      if(at>=S.si)L.splice(at,0,...Array.from({length:tourRounds(t)},(_,r)=>({t:'tour',r,w:t.w<47?t.w:47+r,n:t.name,y:t.y})));
    }
    S.slots=L;
  }
  if(toEraScale())notes.push('ratings now follow the season being played');
  if(me.first==null&&(me.rows.some(r=>r.ap)||S.phase==='play'&&me.role!=='youth'))me.first=S.season;   // in the first team before this was kept
  if(!me.log){   // before every match was kept: only this season's are still here
    me.log=[];me.logFrom=label(S.season);
    for(const l of S.mineLog){const r=(S.hist||[]).find(x=>x.c===l.c&&x.wk===l.wk);keepMatch(l,r?matchKey(r):null)}
  }
  refresh(me);if(!me.s0)me.s0=Object.assign({},me.sub||{});   // builds the sub-attributes for saves from before they existed
  if(S._from&&S._from<VER||notes.length)addMsg('club','Game updated',notes.length?'Your save was brought up to date: '+notes.join(', ')+'. Your career history is unchanged.':'Your save was brought up to date. Nothing in your career changed.');
  delete S._from;
  fillStats();
}
