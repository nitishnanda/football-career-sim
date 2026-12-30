const label=y=>y+'/'+String(y+1).slice(2);
const HOMEC={England:'England',Scotland:'England',Spain:'Spain',Germany:'Germany',Italy:'Italy',France:'France'};
const BLK=[8,16,24,31];
const FIRST_HIST=2013,LAST_HIST=2025,DEFAULT_SEASON=2026;   // the Transfermarkt dump's lineup/appearance detail starts in 2013-14; before that there are only results, no squads
// what a new player can choose from, for the website's create screen and the app's
const FRAMES=['Lean Wire','Athletic','Power Solid'],HTR=[160,204];
const TALENTS=[['random','Random','Most start as grassroots talent. Anything can happen.'],...TIERS.map((t,i)=>[i,t.n,['Journeyman ceiling, a long way up','Top-flight starter potential','Future star','Once-in-a-generation'][i]])];
const ERAS=[[DEFAULT_SEASON,'Classic · today','Debut in the '+label(DEFAULT_SEASON)+' season. The world is real right now and invents players as it moves forward from here, same as it always has.'],
  [FIRST_HIST,'Historic · 2013','Debut in the '+label(FIRST_HIST)+' season. Every top-flight squad, manager and market value through '+label(LAST_HIST)+' is the real one: Messi, peak Drogba, teenage Mbappé, all at the right age. The top divisions start with their real clubs. The clubs below them have made-up squads of the right level. After '+label(LAST_HIST)+' the world starts inventing players, exactly like a Classic career does from the start.']];
const SURPRISE=['Surprise me','A hidden style is picked for you. Coaches reveal it when you turn pro at 15.'];
// by how long it keeps him out, so that a knock does not last half a year and a cruciate is not back in a fortnight
const INJ=[['Hamstring strain','Calf strain','Groin strain','Muscle fatigue','Ankle sprain','Concussion'],
  ['Torn hamstring','Ankle ligament damage','Broken metatarsal','Knee ligament sprain','Broken collarbone'],
  ['Torn cruciate ligament','Broken leg','Torn Achilles tendon','Knee cartilage damage']];
const ROLEN={starter:'Starter',rotation:'Rotation',bench:'Squad player',youth:'Youth team'};
const PGV={ST:.6,W:.65,AM:.6,CM:.85,DM:1,FB:1.1,CB:1.2,GK:0};
const z0=()=>({ap:0,st:0,g:0,a:0,mn:0,rs:0,rn:0,cs:0,sh:0,pc:0,pa:0,kp:0,xg:0,xa:0,dr:0,tk:0});
const sortT=a=>a.slice().sort((x,y)=>y.t.p-x.t.p||(y.t.gf-y.t.ga)-(x.t.gf-x.t.ga)||y.t.gf-x.t.gf||x.id-y.id);
// a league that ended early is settled on points a game: not every club had played as often
const table=lg=>{const L=sortT(ST.W.clubs.filter(c=>c.lg===lg));if(leagueStop(lg)>98)return L;const g=c=>c.t.p/Math.max(1,c.t.w+c.t.d+c.t.l);return L.sort((a,b)=>g(b)-g(a))};

/* ---------- player ---------- */
function refresh(me){
  const keys=me.pos==='GK'?GKK:OUTK,P=PROF[me.pos],AX=archOf(me),ar=AX.att||{},w=OVW[me.pos],G=groupAttrs(me,keys,AX.att||{}),A=G.A;
  me.attr=A;me.ovr=G.ovr;me.peak=Math.max(me.peak||0,me.ovr);
  buildSubs(me,A);
  me.amax=me.amax||{};for(const k of keys){const v=me.gd?me.gd[k]:A[k];if(v>(me.amax[k]||0))me.amax[k]=v}   // career-best of each attribute as shown: how far the defining one has fallen
  // goal and assist share: the group attribute plus how his finishing / vision / passing stand against what is typical for the role
  const sd=me.subd||{};
  me.sc=me.pos==='GK'?0:A.sho-P.sho+.5*(sd.fin||0)+.3*(sd.apo||0)+.2*(sd.com||0);me.ac=me.pos==='GK'?0:A.pas-P.pas+.4*(sd.vis||0)+.3*(sd.spa||0)+.2*(sd.lpa||0)+.1*(sd.cur||0);
  me.p={id:'me',n:me.name,age:me.age,arch:me.arch,pks:me.pks||0,tks:me.tks||0,iqs:me.iqs||0,pos:me.pos,ovr:me.ovr,sc:me.sc,ac:me.ac,gm:AX.gm||1,am:AX.am||1};
}
function mval(){const me=ST.me;return valueFor(me.ovr,me.age,me.pa,me.cl>=0?club(me.cl):null)}
// end-of-season growth; also ages the player a year
function develop(boost){
  const me=ST.me,g=R(ST.seed+'|P|dev|'+me.age);
  if(me.focus){trainBoost(me,me.focus,me.age<30?3:1.5);me.focus=null}
  me.age++;
  me.gap=clamp(me.gap*.75+g.norm(0,1.5)+boost,-9,3);
  me.base=me.pa*fOf(me,me.age)*archAge(me,me.age)+me.gap;
  // (the old flat pace decline from 30 is gone: attributes now age through attrAging, by component)
  refresh(me);
}
function roleAt(c,o){
  const me=ST.me,L=byPos(c)[me.pos]||[],k=NSL[me.pos],b=L.filter(p=>p.ovr>o).length;
  return b<k?'starter':b===k?'rotation':b===k+1?'bench':'youth';
}

// a player's personal debut / regular-rotation / established-starter ages, drawn from the real distribution for
// their position and tier (see BRKAGE); a cohort's "doesn't always nail down a starting role" trait pushes the
// starter age further out for players who miss that roll
function rollBrk(g,pos,tier){
  const row=(BRKAGE[pos]||BRKAGE.CM)[tier]||BRKAGE.CM['Promising'],[dM,dS,rM,rS,sM,sS,pStart]=row;
  const d=clamp(g.norm(dM,dS),15,25),r=Math.max(d,clamp(g.norm(rM,rS),15,27));
  let s=Math.max(r,clamp(g.norm(sM,sS),15,33));
  if(g.r()*100>=pStart)s=Math.min(33,s*1.4);
  return{d:Math.round(d*10)/10,r:Math.round(r*10)/10,s:Math.round(s*10)/10};
}
function newCareer(o){
  const seed=o.seed||String(Math.floor(Math.random()*1e9)),g=R(seed+'|create');
  const t=o.tier==='random'||o.tier==null?TIERS[g.wpick([0,1,2,3],i=>[.45,.35,.17,.03][i])]:TIERS[+o.tier];
  const pa=clamp(g.norm(t.m,t.s),66,98);
  let arch=o.arch,hid=0;if(!arch||arch==='random'||!ARX[o.pos][arch]){arch=g.pick(Object.keys(ARX[o.pos]));hid=o.arch==='random'?1:0}
  const me={name:o.name||'Player',nat:o.nat||'England',pos:o.pos,sd:o.pos==='W'||o.pos==='FB'?(o.side||(o.foot==='Left'?'L':'R')):undefined,arch,archHidden:hid,foot:o.foot||'Right',ht:o.ht||180,pa:Math.round(pa*10)/10,tier:t.n,age:7,gap:0,dev:{},sdev:{},base:0,cl:-1,parent:-1,role:'youth',form:[],inj:0,sus:0,rows:[],hon:[],aw:[],moves:[],log:[],focus:null,ss:null,trust:60,caps:0,ig:0,nr:null,tx:{},cst:newStats(),a0:null,tn:0,wf:o.foot==='Both'?5:3,frame:o.frame||'Athletic'};
  me.brk=rollBrk(g,o.pos,t.n);
  // personal peak shifts in years for the physical, technical and IQ components (see COMPS): negative peaks early, positive late
  me.pks=clamp(Math.round(R(seed+'|pks').norm(0,2.2)*10)/10,-5,5);me.tks=clamp(Math.round(R(seed+'|tks').norm(0,2.2)*10)/10,-5,5);me.iqs=clamp(Math.round(R(seed+'|iqs').norm(0,3.2)*10)/10,-7,7);
  const fp=o.pos==='GK'?'ref':'pac';
  me.dev=o.pos==='GK'?(me.frame==='Lean Wire'?{[fp]:2,phy:-2}:me.frame==='Power Solid'?{[fp]:-2,phy:3}:{[fp]:1,phy:1}):{};   // outfield builds act through FRAMEG / FRAMES
  me.base=me.pa*fAge(7);   // the early climb is shared by every position
  const season=clamp(Math.round(o.startYear)||DEFAULT_SEASON,FIRST_HIST,DEFAULT_SEASON);
  ST={v:VER,seed,phase:'youth',season,yr0:season-8,W:{pl:[],free:[],clubs:[]},me,pend:null,hof:[],stat:{n:0,g:0,hw:0,dr:0},inbox:[],archive:[],mid:1,bud:2,tour:null,lv:1};
  if(season<=LAST_HIST)ST.hs=1;   // rated on the scale of its season (valRating)
  refresh(me);genWorld();return ST;
}
function youthYear(){
  const me=ST.me,g=R(ST.seed+'|P|youth|'+me.age),age=me.age;
  const lvl=age<12?'Local club':club(me.cl).name+' Academy';
  const apN=g.int(18,26),rt={ST:.9,W:.55,AM:.45,CM:.25,DM:.12,FB:.1,CB:.1,GK:0}[me.pos]*clamp(1+me.gap*.06,.5,1.6);
  me.rows.push({s:label(ST.yr0+age-7),age,club:lvl,ap:apN,g:g.pois(rt*apN),a:g.pois(rt*.6*apN),ovr:me.ovr,youth:true});
  develop((age>=12?(club(me.cl).base-70)*.03:0));
  if(me.age===12){
    const q=clamp((me.pa-66)/30,0,1),ga=R(ST.seed+'|P|acad'),home=HOMEC[me.nat];
    const near=(arr,qq)=>{const s2=arr.slice().sort((a,b)=>b.base-a.base),c=Math.round(Math.pow(1-qq,1.6)*(s2.length-6))+3;return ga.shuffle(s2.slice(Math.max(0,c-6),c+6))};
    // an academy is capped to your talent tier: grassroots kids top out around League One/Two, wonderkids usually
    // land a Championship academy and only sometimes a Premier League one, generational talent is a given for the
    // very top -- weighted by tier, falling back to whichever tiers actually exist in a thinner country pyramid
    const ACADW={'Grassroots talent':[[3,.45],[4,.55]],Promising:[[2,.4],[3,.6]],Wonderkid:[[1,.22],[2,.78]],Generational:[[1,1]]};
    const acBase=home?ST.W.clubs.filter(c=>LGN[c.lg].country===home):ST.W.clubs.filter(c=>LGN[c.lg].tier<=2);
    const acAvail=new Set(acBase.map(c=>LGN[c.lg].tier));
    let acW=(ACADW[me.tier]||ACADW.Promising).filter(([t])=>acAvail.has(t));
    if(!acW.length){const acMaxT=acAvail.size?Math.max(...acAvail):1;acW=[[acMaxT,1]]}
    const acTgt=ga.wpick(acW,x=>x[1])[0],acCapped=acBase.filter(c=>LGN[c.lg].tier===acTgt);
    // kids mostly join academies in their own country; only elite talent is lured abroad, and only by the biggest clubs
    let pool=near(acCapped.length?acCapped:acBase,q);
    pool=pool.slice(0,3);
    if(home&&q>=.7&&ga.chance(.55)){const ab=ST.W.clubs.filter(c=>LGN[c.lg].country!==home&&LGN[c.lg].tier===1).sort((a,b)=>b.base-a.base).slice(0,10).filter(c=>!pool.includes(c));pool[2]=ga.pick(ab)}
    ST.pend={t:'academy',opts:pool.map(x=>x.id).sort((a,b)=>club(b).base-club(a).base)};
  }else if(me.age===15)startSenior();
}
function pickAcademy(i){ST.me.cl=ST.pend.opts[i];ST.pend=null}
function revealArch(){
  const me=ST.me;if(!me.archHidden)return;me.archHidden=0;const x=archOf(me),r=x.refs.wk.concat(x.refs.gen).slice(0,3);
  addMsg('club','Coaches\' report: your playing style','The coaching staff now see you as a '+me.arch+'. '+x.blurb+(r.length?' Think '+r.join(', ')+'.':''));
}
function startSenior(){ST.phase='play';revealArch();setupSeason();setRole(calcRole());ST.pend={t:'train'}}

/* ---------- season set-up ---------- */
function setupSeason(){
  const W=ST.W;
  for(const c of W.clubs)c.t={p:0,w:0,d:0,l:0,gf:0,ga:0};
  ST.res={};ST.news=ST.news||[];ST.fxv=1;ST._fxs=null;   // fxv: seasons saved without it keep their old home and away order until they end
  for(const p of W.pl){p.g=p.a=p.ap=p.rs=p.eg=p.cs=p.mn=p.st=0;p.x=[];p.zp=0;p.o0=p.ovr;p.ovf=null;delete p.ed}
  ST.me.zp=0;ST.me.o0=ST.me.ovr;
  const big={};
  for(let lg=0;lg<NTOP;lg++){
    const mem=W.clubs.filter(c=>c.lg===lg),inl=new Set(mem.map(c=>c.id));
    let t=ST.prev?ST.prev[lg].filter(id=>inl.has(id)):[];
    t=t.concat(mem.filter(c=>!t.includes(c.id)).sort((a,b)=>b.base-a.base).map(c=>c.id));
    big[LGN[lg].country]=t;
  }
  readyX();const old=ST.cups,oldEu=ST.eu;initEurope(euroField(big,cupPlaces(old,ST.season-1)));initCups(big,old,oldEu);
  const cupWks=new Set(Object.values(ST.cups).flatMap(c=>c.R.flatMap(r=>r.w)));
  ST.slots=[];const tours=toursOf(ST.season,ST.me.nat),tour=t=>{for(let r=0;r<tourRounds(t);r++)ST.slots.push({t:'tour',r,w:t.w<47?t.w:47+r,n:t.name,y:t.y})};
  for(let w=1;w<=46;w++){
    if(cupWks.has(w))ST.slots.push({t:'cup',w});
    const lm=EULPW.indexOf(w);if(lm>=0)ST.slots.push({t:'eu',p:'lp',m:lm+1,w});
    EUKOW.forEach((ws,rd)=>{const li=ws.indexOf(w);if(li>=0)ST.slots.push({t:'eu',p:'ko',rd,leg:li+1,w})});
    ST.slots.push({t:'lg',w});
    if(w%2===0)ST.slots.push({t:'yth',w});
    if(INTW.includes(w)&&!(ST.season===2019&&w>=31))ST.slots.push({t:'int',w});   // Covid: internationals stopped from March 2020
    tours.filter(t=>t.w===w).forEach(tour);
  }
  ST.po=null;for(let r=0;r<PO_LEGS;r++)ST.slots.push({t:'po',r,w:PO_WEEK+r});
  tours.filter(t=>t.w===47).forEach(tour);
  ST.si=0;ST.last=null;ST.mineLog=[];ST.tour=null;ST.bud=2;
  delete ST.yopp;ST.u18=ST.me.cl>=0?{sq:u18Squad(ST.me.cl),res:{}}:null;
  const me=ST.me;me.ss={lg:z0(),cup:z0(),eu:z0(),yth:z0(),nat:z0(),by:newBy()};me.a0=Object.assign({},me.attr);me.s0=Object.assign({},me.sub||{});me.trk=[{w:0,v:trainVals(me)}];
  const nr=natRole();if(nr&&!me.nr)addMsg('national','Senior call-up: '+me.nat,'The '+me.nat+' manager has included you in the squad for the coming internationals.');
  me.nr=nr;
}
// n clubs in n-1 rounds, each pair once. alt lets every club switch between home and away
function roundRobin(arr,alt){
  const n=arr.length,rounds=[];
  for(let r=0;r<n-1;r++){
    const m=[];
    for(let i=0;i<n/2;i++){let h=arr[i],a=arr[n-1-i];if(i?alt&&i%2:r%2)[h,a]=[a,h];m.push([h,a])}
    rounds.push(m);arr.splice(1,0,arr.pop());
  }
  return rounds;
}
function fixtures(lg){
  if(ST._fxs!==ST.season){ST._fx=[];ST._fxs=ST.season}
  if(ST._fx[lg])return ST._fx[lg];
  const g=R(ST.seed+'|L|fix|'+ST.season+'|'+lg),arr=g.shuffle(ST.W.clubs.filter(c=>c.lg===lg).map(c=>c.id)),rounds=roundRobin(arr,ST.fxv);
  return ST._fx[lg]=rounds.concat(rounds.map(m=>m.map(([h,a])=>[a,h])));
}
/* ---------- playing time ---------- */
function decidePlay(kind,key,rest){
  const me=ST.me,gp=R(ST.seed+'|P|play|'+key);
  if(me.inj>0)return{mode:'out',why:'Injured'};
  if(me.sus>0)return{mode:'out',why:'Suspended'};
  const{ps,pb}=playProbs(kind,rest);
  let mode,min;
  if(gp.r()<ps){mode='start';min=gp.chance(.62)?90:gp.int(55,89)}
  else if(gp.r()<pb){mode='sub';min=gp.int(8,40)}
  else return{mode:'dnp'};
  const o={mode,min};
  if(gp.r()<.012*(archOf(me).inj||1)*(1+Math.max(0,me.age-29)*.1)*(1.3-me.attr.phy/150)*(min/90+.1)){
    const q=gp.r(),k=q<.62?0:q<.92?1:2,t=gp.pick(INJ[k]);o.inj={t,w:gp.int(...[[1,4],[4,12],[16,40]][k])};
    o.min=Math.max(6,Math.round(min*gp.r()));
  }
  if(gp.r()<.005*min/90){o.red=1;o.min=Math.min(o.min,gp.int(25,80))}
  return o;
}

/* ---------- slots ---------- */
function applyLeague(r){
  const hc=ST.W.clubs[r.h],ac=ST.W.clubs[r.a],h=hc.t,a=ac.t,S=ST.stat,top=hc.lg<NTOP;
  h.gf+=r.hg;h.ga+=r.ag;a.gf+=r.ag;a.ga+=r.hg;
  if(top){S.n++;S.g+=r.hg+r.ag}
  if(r.hg>r.ag){h.hw=(h.hw|0)+1;a.al=(a.al|0)+1}else if(r.hg<r.ag){h.hl=(h.hl|0)+1;a.aw=(a.aw|0)+1}else{h.hd=(h.hd|0)+1;a.ad=(a.ad|0)+1}
  if(r.ag===0)h.cs=(h.cs|0)+1;if(r.hg===0)a.cs=(a.cs|0)+1;
  const fm=(c,x)=>c.f=((c.f||'')+x).slice(-5);
  if(r.hg>r.ag){h.p+=3;h.w++;a.l++;if(top)S.hw++;fm(hc,'W');fm(ac,'L')}
  else if(r.hg<r.ag){a.p+=3;a.w++;h.l++;fm(hc,'L');fm(ac,'W')}
  else{h.p++;a.p++;h.d++;a.d++;if(top)S.dr++;fm(hc,'D');fm(ac,'D')}
}
function mkReport(res,kind,lab,hc,ac,pl){
  const me=ST.me,sd=res.side,gf=sd?res.ag:res.hg,ga=sd?res.hg:res.ag;
  const r={k:kind,c:lab,h:hc.name,a:ac.name,hid:hc.id,aid:ac.id,lu:res.lu||null,ts:res.ts||null,hg:res.hg,ag:res.ag,pen:res.pen?1:0,wn:res.w!=null?(res.w===hc.id?hc.name:ac.name):'',wk:(ST.slots[ST.si-1]||{}).w||0,duel:res.duel||null,sd,mp:pl.mode,min:res.me?res.me.min:(pl.min||0),len:res.len||null,et:res.et?1:0,iv:res.meIv||null,why:pl.why||'',motm:res.motm||null,
    evs:(res.evs||[]).map(e=>({m:e.m,t:e.t,mt:e.mt,s:e.s,n:e.sc.p.n,a:e.as?e.as.p.n:'',me:e.sc.me?1:0,am:e.as&&e.as.me?1:0}))};
  const s=me.ss[kind];
  if(res.me){
    const m=res.me;r.st=m;s.ap++;if(pl.mode==='start')s.st++;
    s.g+=m.g;s.a+=m.a;s.mn+=m.min;s.rs+=m.rating;s.rn++;s.sh+=m.sh;s.pc+=m.pc;s.pa+=m.pa;
    const at=((r.lu||[])[sd]||[]).find(x=>x.me);m.map=matchSpots(at?at.pos:me.pos,me.sd,m,ST.seed+'|spots|'+ST.season+'|'+lab+'|'+r.wk);if(kind==='lg'||kind==='cup'||kind==='eu')keepSpots(m.map);
    m.xg=Math.round(m.map.s.reduce((t,p)=>t+p[2],0)*100)/100;m.xa=Math.round(.11*m.kp*100)/100;s.kp+=m.kp;s.xg+=m.xg;s.xa+=m.xa;s.dr=(s.dr||0)+m.dr;s.tk=(s.tk||0)+m.tk;for(const k of['ic','bl','du','duw','dra','past','fd','fc','sv','yc','sot'])s[k]=(s[k]||0)+(m[k]||0);
    me.trust=clamp((me.trust||60)+(m.rating-RAVG)*1.6+(pl.mode==='start'?.3:0),5,99);
    if(me.focus){const x=me.tx[me.focus]=me.tx[me.focus]||{xp:0,t:1};x.xp+=20*m.min/90*trainRate();if(x.xp>=1000){x.xp-=1000;x.t++;trainBoost(me,me.focus,2.4);refresh(me);addMsg('club','Training tier '+x.t+' unlocked',fLabel(me.focus)+' mastery has improved.')}}
    if(kind==='nat'){
      me.caps++;me.ig+=m.g;me.ina=(me.ina||0)+m.a;me.natRs=(me.natRs||0)+m.rating;me.natRn=(me.natRn||0)+1;
      if(me.nr==='squad')me.natSquadApps=(me.natSquadApps||0)+1;
      if(!me.natProven&&(me.natSquadApps||0)>=3&&me.natRs/me.natRn>=6.9)me.natProven=1;
    }
    if(me.pos==='GK'&&ga===0&&m.min>=60)s.cs++;
    if(m.bd&&m.min>=20)bkAdd(me,m.bd);   // the average game for this role
    me.form.push(m.rating);if(me.form.length>10)me.form.shift();
    if(pl.red){me.sus=1;r.red=1}
    if(pl.inj){
      pl.inj.w=weeksOut(pl.inj.w);me.inj=pl.inj.w+1;me.hurt=pl.inj.t;r.inj=pl.inj;addMsg('medical','Injury: '+pl.inj.t,'Expected to be out for about '+pl.inj.w+' week'+(pl.inj.w>1?'s':'')+'.');
      if(pl.inj.w>=12)injuryCost(me,pl.inj);
    }
  }
  if(res.me){buzzMatch(r,res.me,pl.red);tallyMatch(r,res.me,kind==='lg'||kind==='cup'||kind==='eu',pl.red,pl.inj)}
  if(pl.inj&&res.me)buzzInjury(pl.inj.t,pl.inj.w);
  ST.mineLog.push({c:lab,o:sd?hc.name:ac.name,h:sd?0:1,gf,ga,rt:res.me?res.me.rating:null,bd:res.me&&res.me.bd?res.me.bd.bs:null,g:res.me?res.me.g:0,a:res.me?res.me.a:0,m:pl.mode,mn:res.me?res.me.min:0,wk:r.wk,nt:res.nt});
  keepMatch(ST.mineLog[ST.mineLog.length-1],matchKey(r));
  if(res.me)careerAdd(ST.mineLog[ST.mineLog.length-1],mgr(club(me.cl)),!!(r.motm&&r.motm.me));
  ST.hist=ST.hist||[];ST.hist.unshift(r);if(ST.hist.length>40)ST.hist.pop();
  return r;
}
// the attributes as shown, week by week, so the app can say what changed over the last month. The last few weeks are enough
const trainVals=me=>Object.assign({},me.pos!=='GK'&&me.sub?me.sub:me.attr);
function trainSnap(w){const me=ST.me,t=me.trk=me.trk||[];t.push({w,v:trainVals(me)});if(t.length>6)t.shift()}
function runSlot(){
  const s=ST.slots[ST.si++],me=ST.me,W=ST.W;let rep=null;
  if(ST.nyDone!==ST.season&&matchYear(s.w)>ST.season)newYear();
  if(ST.season===2019&&s.w>=31&&!ST.covid){ST.covid=1;addMsg('club','Football stops for Covid-19','Play stopped in March 2020. It starts again in June behind closed doors, with five substitutes. Leagues that cannot finish are settled on points a game, and the Champions League ends in August with single matches.')}
  const inSen=(h,a)=>me.role!=='youth'&&(me.cl===h||me.cl===a);
  if(s.t==='lg'){
    for(let lg=0;lg<LGN.length;lg++){
      if(s.w>LGN[lg].md||s.w>leagueStop(lg))continue;
      for(const[h,a]of fixtures(lg)[s.w-1]){
        const hc=W.clubs[h],ac=W.clubs[a],mine=inSen(h,a),rk=ST.season+'|lg'+s.w+'|'+h+'|'+a,pl=mine?decidePlay('lg',rk):null;
        const res=playMatch(hc,ac,rk,{detail:true,upd:true,me:mine?me:null,play:pl,side:mine?(me.cl===h?0:1):-1});
        applyLeague(res);
        ((ST.res[lg]=ST.res[lg]||{})[s.w]=ST.res[lg][s.w]||[]).push([h,a,res.hg,res.ag]);
        newsFrom(res,hc,ac);
        if(mine)rep=mkReport(res,'lg',LGN[lg].s+' · Matchday '+s.w,hc,ac,pl);
      }
    }
    if(me.inj>0){me.inj--;if(me.inj===0)addMsg('medical','Physio clearance','Fitness test passed. You are available for selection.')}
    if(me.sus>0)me.sus--;ST.bud=2;
    if(BLK.includes(s.w)){inSeasonDev(BLK.indexOf(s.w)+1);if(BLK.indexOf(s.w)>=1)managerReview(true);ST.pend={t:'block',n:BLK.indexOf(s.w)+1}}
    trainSnap(s.w);
  }else if(s.t==='cup'){
    rep=playCupSlot(s,inSen,decidePlay,mkReport);
  }else if(s.t==='po'){
    rep=playPoSlot(s,inSen,decidePlay,mkReport);
  }else if(s.t==='eu'){
    rep=playEuSlot(s,inSen,decidePlay,mkReport);
  }else if(s.t==='int'&&me.nr){
    const rk=ST.season+'|int'+s.w,on=intOpp(s.w);
    rep=natMatch(rk,me.nat,on,me.nat+' · '+intName(INTW.indexOf(s.w),ST.season,me.nat),false,false).rep;
  }else if(s.t==='tour'&&me.nr){
    rep=tourSlot(s);
  }else if(s.t==='yth'&&ST.u18){
    rep=playU18(s,decidePlay,mkReport);
  }else if(s.t==='yth'&&me.role==='youth'&&me.cl>=0){   // a season saved before ST.u18
    const rk=ST.season+'|yth'+s.w,g=R(ST.seed+'|L|yth|'+rk),c=club(me.cl),opp=W.clubs[ST.yopp&&ST.yopp[s.w]]||g.pick(W.clubs.filter(x=>x.id!==c.id));
    const nm=()=>{const p=POOLS[g.pick(Object.keys(POOLS))];return g.pick(p[0])+' '+g.pick(p[1])};
    const mk=b=>SLOTS.map(pos=>({p:{id:'y',n:nm(),ovr:Math.round(b+g.norm(0,3)),pos},pos,min:90,from:1}));
    const hc={id:-1,name:c.name+' U18',xi:mk(c.base-11)},ac={id:-2,name:opp.name+' U18',xi:mk(opp.base-11)},pl=decidePlay('yth',rk);
    if(pl.mode==='start'||pl.mode==='sub'){
      const res=playMatch(hc,ac,rk,{detail:true,me,play:pl,side:0});
      rep=mkReport(res,'yth','U18 League · Match '+(s.w/2),hc,ac,pl);
    }
  }
  return rep;
}
function step(){
  if(ST.pend||ST.phase!=='play')return;
  while(ST.si<ST.slots.length){const rep=runSlot();if(rep){ST.last=rep;return}if(ST.pend)return}
  finishSeason();
}
function simTo(all){
  for(let n=0;n<600;n++){
    step();if(ST.phase!=='play')break;
    if(ST.pend){if(all&&ST.pend.t==='block'){closePend();continue}break}
  }
}
function closePend(){
  const p=ST.pend;ST.pend=null;
  if(p&&p.t==='block'){const old=ST.me.role;setRole(calcRole());if(old!==ST.me.role)ST.note='Role changed: '+ROLEN[old]+' → '+ROLEN[ST.me.role]}
}

/* ---------- awards ---------- */
// how far a club got in Europe this season: Champions League rounds count most, the Europa League far less and the Conference League least
// individual output + visibility (a player whose club is not in Europe is far less likely to be voted for) + team success + star reputation
// Weights fitted (scratch fit over 84 simulated seasons) so the positions of winners and top-3 finishers match the real
// Ballon d'Or 1995-2025: winners ~38 percent strikers, 30 wingers, 14 attacking mids, 9 central/holding mids, 7 centre-backs.
// Ratings count against the player's own position's average, and voters give some positions extra credit (BDOPB).
const BDOPB={"ST": 2.5, "W": -1.2, "AM": -0.06, "CM": 2.97, "DM": 0.12, "FB": -7.03, "CB": 4.96, "GK": 11},BDOW={"wr": 17.498, "wa": 0.382, "wt": 1.25, "wo": 0.33, "csw": 0.35};
function pscore(pos,ap,g,a,avg,eg,cs,tb,ovr,vis){
  const mu=(RM&&RM.real[pos]?RM.real[pos].mean:RAVG);
  const b=BDOW.wr*(avg-mu)+(g+eg*.8)*PGV[pos]+a*BDOW.wa+((pos==='GK'||pos==='CB')?cs*BDOW.csw:0);
  const sc=b*Math.min(1,Math.sqrt(ap/28))*vis+BDOW.wt*tb+Math.max(0,ovr-78)*BDOW.wo+(BDOPB[pos]||0)*Math.min(1,ap/30);   // the position allowance is earned over a season, not handed out after four games
  return sc>55?55+(sc-55)*.6:sc;   // a freak season still wins, but not by a street
}
/* Before the season has said much, voters go on reputation: what a player of this standing, position and club usually scores.
   prog = share of the league season played. The live score is a blend, so October looks like a real shortlist and May looks like the final vote. */
const BDOREP={ST:4,W:4,AM:2,CM:0,DM:-3,FB:-7,CB:-6,GK:-9};
const repScore=(pos,ovr,eu)=>(20+2.2*(ovr-78)+(BDOREP[pos]||0))*(eu?1:.75);
const seasonProg=()=>{let a=0,n=0;for(const c of ST.W.clubs)if(c.lg<NTOP){a+=(c.t.w+c.t.d+c.t.l)/LGN[c.lg].md;n++}return n?clamp(a/n,0,1):0};
// chance of winning from the scores: wide open early, decided late. Every screen that shows a percentage uses this.
function bdoOdds(rows,n){const T=4+7*(1-seasonProg()),top=rows.length?rows[0].sc:0,a=rows.slice(0,n||10).map(r=>Math.exp((r.sc-top)/T)),s=a.reduce((x,y)=>x+y,0)||1;return a.map(x=>x/s)}
/* What a player has done in the time an award judges: this league season, or the calendar year. ST.h2 holds what was done after
   last New Year in last season, ST.dec what had been done by this New Year. eg: European goals */
const AWK5=['ap','g','a','rs','cs','eg'],five=o=>AWK5.map(k=>o[k]||0);
function span(id,o,byYear){
  const now=five(o);if(!byYear)return now;
  const after=ST.nyDone===ST.season,x=after?ST.dec&&ST.dec[id]:ST.h2&&ST.h2[id];
  return x?now.map((v,i)=>v+(after?-x[i]:x[i])):now;
}
const myLine=()=>Object.assign({},ST.me.ss.lg,{eg:ST.me.ss.eu.g});
// everyone in the top divisions with at least min league games in the time judged, scored by sc
function cands(byYear,min,sc){
  const me=ST.me,rows=[];
  const add=(id,p,o,mine)=>{
    const[ap,g,a,rs,cs,eg]=span(id,o,byYear);if(ap<min||p.cl<0||club(p.cl).lg>=NTOP)return;
    const r={n:p.n,c:p.cl,pos:p.pos,sd:p.sd,age:p.age,g,a,ap,sc:sc(p,ap,g,a,rs/ap,eg,cs)};
    rows.push(Object.assign(r,mine?{me:1}:{id:p.id,fk:p.fk?1:0}));
  };
  for(const p of ST.W.pl)if(p.cl>=0)add(p.id,p,p);
  add('me',{n:me.name,cl:me.cl,pos:me.pos,sd:me.sd,age:me.age,ovr:me.ovr},myLine(),1);
  return rows;
}
// team-mates share the voters: each one behind a club's best loses a little more. Keeps a shortlist as mixed as the real ones (3 to 5 from a club at most)
function splitVote(rows){const n={};rows.sort((a,b)=>b.sc-a.sc);for(const r of rows){const k=n[r.c]||0;r.sc-=k*2.5;n[r.c]=k+1}return rows.sort((a,b)=>b.sc-a.sc)}
function race(){
  const byYear=bdoByYear(),pg=seasonProg(),mn=Math.max(4,Math.floor(38*(byYear&&ST.nyDone===ST.season?Math.max(0,pg-.5):pg)*.5));
  const live=(pos,ovr,eu,sc)=>{const w=Math.pow(pg,.7);return w*sc+(1-w)*repScore(pos,ovr,eu)};
  const rows=cands(byYear,mn,(p,ap,g,a,avg,eg,cs)=>{const e=eurPts(p.cl);return live(p.pos,p.ovr,e.eu,pscore(p.pos,ap,g,a,avg,eg,cs,e.pts,p.ovr,e.eu?1:.75))});
  for(const r of rows)r.sc=bdoAdj(r.sc,r.me,r.n);
  return splitVote(rows);
}
/* The vote for the awards of the New Year or of the season's end. Returns my awards, the Ballon d'Or list when there was one, and my place on it
   (0: not on the shortlist). ST.won keeps every winner, for the history pages */
function giveAwards(newYear){
  const list=awardsAt(ST.season,newYear),out={aw:[],bdo:null,rank:0,name:null};if(!list.length)return out;
  const me=ST.me,last=ST.hof[ST.hof.length-1],lab=label(ST.season);
  const won=id=>newYear
    ?eurPts(id).pts+(last&&last.champs.includes(club(id).name)?3:0)+(last&&last.ucl===club(id).name?3:0)   // half a season in: last season's titles still count
    :(ST.champ.includes(id)?4:0)+eurPts(id).pts+Object.keys(ST.cups).reduce((t,k)=>t+(ST.cups[k].win===id?[1.5,0,.6,0,.2][CUPS[k].t||0]:0),0);
  const rows=cands(newYear,12,(p,ap,g,a,avg,eg,cs)=>pscore(p.pos,ap,g,a,avg,eg,cs,won(p.cl),p.ovr,eurPts(p.cl).eu?1:.75));
  const gn=R(ST.seed+'|L|bdo|'+ST.season+(newYear?'|ny':''));for(const r of rows)r.sc=bdoAdj(r.sc,r.me,r.n)*(1+gn.norm(0,.04));
  splitVote(rows);
  ST.won=ST.won||[];
  const night={id:ST.season+(newYear?'|ny':''),year:list[0].y,bdo:null,list:[],rank:0,young:[]};   // the last awards night, for the app to tell
  for(const A of list){
    const short=rows.filter(r=>(!A.age||r.age<=A.age)&&(!A.gk||r.pos==='GK')&&(!A.once||!ST.won.some(w=>w.k===A.k&&w.n===r.n))).slice(0,A.size);
    if(!short.length)continue;
    const w=short[0],mine=short.findIndex(r=>r.me)+1;
    ST.won.push({k:A.k,t:A.name,y:A.y,s:lab,n:w.n,c:club(w.c).name,me:w.me?1:0,r:mine});   // r: where I came on its shortlist, 0 if not on it
    addNews('aw',`${w.n} (${club(w.c).name}) wins the ${A.y} ${A.name}`);
    if(mine===1)out.aw.push(A.name);
    if(A.k==='bdo'){out.bdo=short;out.rank=mine;out.name=A.name;if(mine>1)out.aw.push(A.name+': #'+mine);
      Object.assign(night,{bdo:A.name,year:A.y,rank:mine,list:short.slice(0,10).map(r=>({n:r.n,c:club(r.c).name,me:r.me?1:0}))})}
    else night.young.push({t:A.name,n:w.n,c:club(w.c).name,me:w.me?1:0,r:mine,age:A.age||0});
  }
  ST.night=night;
  return out;
}
// the New Year in the middle of a season: the calendar-year awards
function newYear(){
  const me=ST.me,x=giveAwards(true);
  me.aw.push(...x.aw.map(t=>({t,s:label(ST.season)})));
  buzzAwards(x.aw);
  if(x.aw.length)addMsg('media','Award: '+x.aw.join(', '),'The votes for '+ST.season+' are in.');
  ST.nyAw=x;ST.dec={me:five(myLine())};for(const p of ST.W.pl)if(p.cl>=0&&p.ap)ST.dec[p.id]=five(p);
  ST.h2=null;ST.nyDone=ST.season;
}
// at the season's end: keeps what was done since New Year, for the next one
function keepSecondHalf(){
  const dec=ST.nyDone===ST.season&&ST.dec,h={},add=(id,o)=>{const d=dec&&dec[id],v=five(o).map((n,i)=>n-(d?d[i]:0));if(v[0]>0)h[id]=v};
  if(dec){add('me',myLine());for(const p of ST.W.pl)if(p.cl>=0&&p.ap)add(p.id,p)}
  ST.h2=h;ST.dec=null;
}
// the best young players in the top divisions, under 21, on this season's league form. The chances are shared between as many as the Golden Boy's shortlist holds. The website and the app both show it
const ypn=()=>awardsAt(ST.season,true).find(a=>a.k==='gboy').size;
function youngRace(){
  const me=ST.me,L=me.ss.lg,row=(p,avg,eg)=>({n:p.n,c:p.cl,g:p.g,a:p.a,p,sc:pscore(p.pos,p.ap,p.g,p.a,avg,eg,p.cs,0,p.ovr,1)}),ok=(age,ap,c)=>age<=20&&ap>=3&&club(c).lg<NTOP;
  const rows=ST.W.pl.filter(p=>p.cl>=0&&ok(p.age,p.ap,p.cl)).map(p=>row(p,p.rs/p.ap,p.eg));
  if(ok(me.age,L.ap,me.cl))rows.push(Object.assign(row({n:me.name,cl:me.cl,pos:me.pos,ap:L.ap,g:L.g,a:L.a,cs:L.cs,ovr:me.ovr},L.rs/L.rn,0),{me:1,p:null}));
  return rows.sort((a,b)=>b.sc-a.sc);
}
function youngOdds(rows){const top=rows.length?rows[0].sc:0,a=rows.slice(0,ypn()).map(r=>Math.exp((r.sc-top)/Math.max(2,Math.abs(top)*.2))),s=a.reduce((x,y)=>x+y,0)||1;return a.map(x=>x/s)}
// league position, cup round and Europe status for a candidate's club -- what powers the Ballon d'Or race's expand view
function clubCompStatus(cid){
  const c=club(cid),lg=c.lg,t=table(lg),pos=t.findIndex(x=>x.id===cid)+1;
  const eu=EUN[euKeys().find(k=>inEu(k,cid))]||null;
  const cp=ST.cups&&ST.cups[mainCup(lg)],r=cp?cp.rounds.findLastIndex(x=>x.some(t=>t.h===cid||t.a===cid)):-1;
  return{pos,lgName:LGN[lg].n,eu,cupTxt:r<0?null:cp.R[r].n,cupName:LGN[lg].cup};
}
function finishSeason(){
  managerReview(false);
  const W=ST.W,me=ST.me,lab=label(ST.season),ss=me.ss,L=ss.lg,C=ss.cup,E=ss.eu,Y=ss.yth;
  const tabs=LGN.map((_,i)=>table(i)),champ=tabs.map(t=>t[0].id),ucl=ST.eu.ucl.win,uel=ST.eu.uel.win,uecl=ST.eu.uecl?ST.eu.uecl.win:null;
  ST.champ=champ;
  const lgM=club(me.cl).lg,vis=id=>eurPts(id).eu?1:.75,tb=id=>(champ.includes(id)?4:0)+eurPts(id).pts;
  const end=giveAwards(false),mid=ST.nyDone===ST.season&&ST.nyAw||{aw:[],bdo:null,rank:0,name:null},B=end.bdo?end:mid;
  const rank=B.rank,aw=end.aw.slice(),hon=[];
  // the league's own prize, on the season, by the same vote
  const own=cands(false,12,(p,ap,g,a,avg,eg,cs)=>pscore(p.pos,ap,g,a,avg,eg,cs,tb(p.cl),p.ovr,vis(p.cl))).filter(r=>club(r.c).lg===lgM).sort((a,b)=>b.sc-a.sc);
  const boots=LGN.map((_,lg)=>{let b={n:'-',g:0};for(const p of W.pl)if(p.cl>=0&&club(p.cl).lg===lg&&p.g>b.g)b={n:p.n,g:p.g};return b});
  if(own[0]&&own[0].me)aw.push(LGN[lgM].s+' Player of the Season');
  if(L.g>0&&L.g>=boots[lgM].g)aw.push(LGN[lgM].s+' Golden Boot');
  if(L.ap>=10&&champ.includes(me.cl))hon.push(LGN[lgM].n);
  if(E.ap>=1&&me.cl===ucl)hon.push('Champions League');
  if(E.ap>=1&&me.cl===uel)hon.push('Europa League');
  if(E.ap>=1&&me.cl===uecl)hon.push('Conference League');
  for(const k in ST.cups)if(ST.cups[k].win===me.cl&&(ss.by?ss.by.c[CUPS[k].n]:C.ap))hon.push(CUPS[k].n);   // he played in it
  me.hon.push(...hon.map(t=>({t,s:lab,c:club(me.cl).name})));
  me.aw.push(...aw.map(t=>({t,s:lab})));
  buzzTrophies(hon);buzzAwards(aw);
  const tot=L.ap+C.ap+E.ap,rn=L.rn+C.rn+E.rn,rsum=L.rs+C.rs+E.rs;
  const avg=rn?rsum/rn:Y.rn?Y.rs/Y.rn:0;
  const row={s:lab,age:me.age,club:club(me.cl).name,loan:me.parent>=0,ap:tot,g:L.g+C.g+E.g,a:L.a+C.a+E.a,avg,ovr:me.ovr,hon:hon.length,rank,y:Y.ap?{ap:Y.ap,g:Y.g,a:Y.a}:null,by:ss.by,v:valueFor(me.ovr,me.age,me.ovr,club(me.cl))};
  me.rows.push(row);keepClub();
  const H={s:lab,champs:tabs.map(t=>t[0].name),ucl:club(ucl).name,uel:club(uel).name,uecl:uecl==null?null:club(uecl).name,bdo:B.bdo?{n:B.bdo[0].n,c:club(B.bdo[0].c).name,me:!!B.bdo[0].me}:null,boots,top:tabs.map(t=>t.slice(0,3).map(c=>c.name)),
    cups:Object.fromEntries(Object.keys(ST.cups).filter(k=>ST.cups[k].win!=null).map(k=>[CUPS[k].n,club(ST.cups[k].win).name]))};
  ST.hof.push(H);
  ST.prev=tabs.map(t=>t.map(c=>c.id));ST.prevPpg={};
  for(const c of W.clubs)ST.prevPpg[c.id]=c.t.p/Math.max(1,c.t.w+c.t.d+c.t.l);
  const mins=L.mn+C.mn+E.mn+Y.mn*.6;
  let boost=(clamp(mins/2600,0,1.2)-.5)*1.8+((avg||RAVG)-RAVG)*.5;   // the other half of the performance effect has already been applied block by block
  if(me.age>=27)boost*=.4;
  develop(boost);
  const bdo=(B.bdo||[]).slice(0,10).map(r=>({n:r.n,c:club(r.c).name,pos:r.pos,sc:Math.round(r.sc),me:r.me?1:0,fk:r.fk||0}));
  keepSecondHalf();delete ST.champ;
  lifeSettle();ST.pend={t:'season',s:lab,H,bdo,bdoName:B.name,rank,aw:mid.aw.concat(aw),hon,row,rev:0,avg:avg||RAVG,rein:reinventCheck(),opts:makeOffers(avg||RAVG)};
}

// every winner of a competition or a prize, newest first: the seasons of this career, then the real ones from before it
const AWARD_NAMES=["Ballon d'Or",'Golden Boy','Kopa Trophy','Yashin Trophy'];
function pastWinners(name){
  const start=ST.yr0+8,rows=[],past=(REAL.winners&&REAL.winners[name])||{},row=(y,when,winner,club,me)=>rows.push({y,season:when,winner,club:club||null,me:!!me});
  if(AWARD_NAMES.includes(name)){
    const k={"Ballon d'Or":'bdo','Golden Boy':'gboy','Kopa Trophy':'kopa','Yashin Trophy':'yashin'}[name];
    for(let s=start;s<=ST.season;s++)for(const newYearVote of[true,false]){
      const A=awardsAt(s,newYearVote).find(a=>a.k===k);if(!A)continue;
      const w=(ST.won||[]).find(x=>x.k===k&&x.y===A.y),h=ST.hof.find(x=>x.s===label(s)),b=k==='bdo'&&h&&h.bdo;
      if(w)row(A.y,String(A.y),w.n,w.c,w.me);else if(b)row(A.y,String(A.y),b.n,b.c,b.me);else if(h)row(A.y,String(A.y),'Not recorded');
    }
    // the prize judged on a season has been given by the time a career starts in the autumn after it
    for(const y in past)if(+y<start||+y===start&&+y>=2022&&k!=='gboy')row(+y,y,past[y][0]);
  }else{
    const lg=LGN.findIndex(l=>l.n===name),top=/ top scorer$/.test(name)?LGN.findIndex(l=>l.n+' top scorer'===name):-1,eu={'Champions League':'ucl','Europa League':'uel','Conference League':'uecl'}[name];
    for(const h of ST.hof){
      const y=parseInt(h.s,10);
      if(lg>=0)row(y,h.s,h.champs[lg],null,myHonour(name,h.s));
      else if(eu){if(h[eu])row(y,h.s,h[eu],null,myHonour(name,h.s))}
      else if(top>=0){const b=h.boots&&h.boots[top];if(b)row(y,h.s,b.n,null,b.n===ST.me.name)}
      else if(!h.cups)row(y,h.s,'Not recorded');   // a season saved before cup winners were kept
      else if(h.cups[name])row(y,h.s,h.cups[name],null,myHonour(name,h.s));
    }
    for(const y in past)if(+y<start)row(+y,label(+y),past[y][0]);
  }
  return rows.sort((a,b)=>b.y-a.y).map(({y,...r})=>r);
}
const myHonour=(t,s)=>ST.me.hon.some(h=>h.t===t&&h.s===s);

/* ---------- offers, moves, retirement ---------- */
function applyOffer(i){
  const me=ST.me,o=ST.pend.opts[i];if(!o)return;
  if(o.k==='transfer'&&o.sell&&o.sell!=='ok'){ST.note=club(o.c).name+' cannot sign you yet: '+club(me.parent>=0?me.parent:me.cl).name+' have not agreed to sell.';return}
  if(o.k==='retire'){retire();return}
  const from=club(me.cl).name;
  if(o.k==='loan'){if(o.sell&&o.sell!=='ok'){ST.note='The extension has not been agreed.';return}if(me.parent<0)me.parent=me.cl;me.cl=o.c}
  else if(o.k==='stay'&&me.parent>=0){me.cl=me.parent;me.parent=-1}   // a new deal with the club that owns him brings him back
  else if(o.k==='return'){me.cl=me.parent;me.parent=-1}
  else if(o.k==='transfer'){me.cl=o.c;me.parent=-1}
  if(o.k==='loan'&&me.ct){me.ct.exp=Math.max(me.ct.exp,ST.season+3)}   // a loan is no new contract: his club only makes sure he still has one when he is back
  else if(!o.cur)me.ct={w:o.w,y:o.y,exp:ST.season+1+o.y};   // 'keep' and a loan return carry on with the existing deal
  logArch((o.k==='stay'?'Extended with ':o.k==='keep'?'Stayed on current deal at ':o.k==='loan'?'Loan to ':o.k==='return'?'Returned to ':o.free?'Joined on a free transfer: ':'Joined ')+club(o.c).name+' · €'+o.w+'k/wk');
  if(o.k!=='stay'&&o.k!=='keep')me.tn=-1;
  if(o.k!=='stay'&&o.k!=='keep')me.moves.push({s:label(ST.season+1),k:o.k,from,to:club(o.c).name,fee:o.fee});
  newSeason(o.role);
  if(o.k!=='keep')buzzMove(o.k,from,club(o.c).name);
}
// role: what the contract promises. It holds until the first review
function newSeason(role){
  ST.me.tn=(ST.me.tn||0)+1;promoRel();ST.season++;rollWorld();setupSeason();
  // an offer's youth place is judged again, with the season's own clubs
  setRole(role&&role!=='youth'?role:calcRole());chooseRivals();lifeSeason();ST.note='';ST.pend={t:'train'};
}
function retire(){
  const me=ST.me,rs=me.rows.filter(r=>!r.youth),T=k=>rs.reduce((a,r)=>a+r[k],0);
  const bd=me.aw.filter(a=>/Ballon d'Or$/.test(a.t)).length,lg=me.hon.filter(h=>LGN.some(l=>l.n===h.t&&l.tier===1)).length,ucl=me.hon.filter(h=>h.t==='Champions League').length;
  const sup=me.hon.filter(h=>(CUPS[cupByName(h.t)]||{}).t===4).length,oth=me.hon.length-lg-ucl,aw=me.aw.length-bd;
  const sc=2.5*lg+7*ucl+1.5*(oth-sup)+.5*sup+22*bd+2*aw+(me.peak-70)*.9+T('g')*.04+T('a')*.03+T('ap')*.01;
  const tier=sc<8?'Journeyman':sc<20?'Solid professional':sc<40?'Club legend':sc<75?'World-class':sc<130?'All-time great':'The GOAT';
  ST.sum={ap:T('ap'),g:T('g'),a:T('a'),lg,ucl,oth,bd,aw,peak:me.peak,sc:Math.round(sc),tier,seasons:rs.length};
  ST.phase='retired';ST.pend=null;
}
