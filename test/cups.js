// Every domestic cup and super cup in every season, by the rules in docs/plan/PLAN.md ("The rules"): who enters, legs, replays, neutral ground, one winner, and nobody twice in a midweek.
// Loads the engine files with no DOM, like bridge.js. Usage: node test/cups.js [seeds]
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['logos','logos'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const js='const REAL='+JSON.stringify(REAL)+';\n'+fs.readdirSync(path.join(root,'src')).filter(f=>/^([0-4]\d-.*|54-pack|55-migrate|56-bridge)\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const engine=()=>new Function(js+'\nreturn{G:GAME,st:()=>ST,ev:s=>eval(s)}')(),N=+process.argv[2]||2,uniq=a=>new Set(a).size,num=a=>a.slice().sort((a,b)=>a-b);
const both=y=>['fa','cdr','dfb','ci','cdf','lc',...(y<=2019?['cdl']:[]),'eflt','usc','cs','sde','dsc','si','tdc'];
// ties by round from the round the biggest clubs are in, or all of them
const TIES={fa:()=>[8,20,32,16,8,4,2,1],lc:()=>[16,8,4,2,1],cdr:()=>[16,8,4,2,1],dfb:()=>[22,16,8,4,2,1],ci:y=>y<=2020?[16,8,8,4,2,1]:[16,8,8,4,2,1],cdf:()=>[16,8,4,2,1],cdl:()=>[8,4,2,1],eflt:y=>y<=2015?[16,16,8,4,2,1]:[32,32,32,16,8,4,2,1]};
const REPLAY=y=>y<=2015?6:y<=2017?5:y<=2019?4:y===2020?0:y===2021?2:y<=2023?4:0;
const TWO=(k,y)=>k==='lc'?y===2020?[]:['Semi-final']:k==='cdr'?y<=2018?['Round of 32','Round of 16','Quarter-final','Semi-final']:['Semi-final']:k==='ci'?['Semi-final']:k==='eflt'?y<=2015?['Area final']:[]:k==='sde'&&y<=2017?['Final']:[];
const seen={replay:0,away:0,pens:0,places:0,lower:0};let ties=0,busiest=0;
for(let n=0;n<N;n++){
  const E=engine(),{ev,st}=E;ev(`newCareer({name:'A',pos:'ST',nat:'England',seed:'cups${n}',startYear:2013});ST.me.cl=0;setupSeason()`);let last=null;
  const tier=id=>ev(`LGN[club(${id}).lg].tier`),land=id=>ev(`LGN[club(${id}).lg].country`),name=id=>ev(`club(${id}).name`);
  for(let y=2013;y<=2028;y++){
    if(y>2013)ev('ST.prev=LGN.map((_,i)=>table(i).map(c=>c.id));promoRel();ST.season++;rollWorld();setupSeason()');
    const at=k=>`${y} ${k}, seed ${n}: `,S=st(),C=S.cups,inEu=id=>Object.values(S.eu).some(e=>e.teams.includes(id)||(e.drop||[]).includes(id)),top=c=>S.W.clubs.filter(x=>land(x.id)===c&&tier(x.id)===1).map(x=>x.id);
    assert.deepEqual(Object.keys(C),both(y),at('')+'which cups there are');
    // every place a cup gave is used
    if(last)for(const[c,k,id]of last.won){const got=Object.keys(S.eu).find(x=>S.eu[x].teams.includes(id)),P=Object.keys(S.eu).map(x=>[x,ev(`euPlaces(${y})`)[x][c]||0]),want=P.find(([x,q])=>q&&x!=='ucl'&&(x===k||k==='uel'));if(want){assert.ok(got,at(k)+name(id)+' won a cup and is not in Europe');seen.places++;if(got!=='ucl')assert.ok(got===want[0]||got==='uel',at(k)+got)}}
    for(const c of['England','Spain','Germany','Italy','France'])for(const k in S.eu)if(ev(`euPlaces(${y})`)[k])assert.ok(S.eu[k].teams.filter(id=>land(id)===c).length>=(k==='uel'||k==='uecl'?(ev(`euPlaces(${y})`)[k][c]||0)-1:ev(`euPlaces(${y})`)[k][c]||0),at(k)+c);
    // the super cups are between the right clubs
    if(last)for(const[k,c]of[['cs','England'],['sde','Spain'],['dsc','Germany'],['si','Italy'],['tdc','France']]){
      const T=C[k].cur,m=last.main[c],four=k==='sde'&&y>=2019||k==='si'&&y>=2023&&y<=2025;assert.equal(T.length,four?4:2,at(k)+'clubs');assert.equal(uniq(T),T.length);
      const champ=S.prev[ev(`LGN.findIndex(l=>l.country==='${c}')`)];assert.equal(T[0],champ[0],at(k)+'the champions');assert.ok(T.includes(m.win),at(k)+'the cup winners');
      if(four)assert.ok(T.includes(champ[1])&&T.includes(m.ru),at(k)+'the four');else if(champ[0]===m.win)assert.equal(T[1],k==='sde'||k==='si'?m.ru:champ[1],at(k)+'after a double');
    }
    if(last&&last.eu.every(id=>ev(`!!club(${id})`)))assert.deepEqual(num(C.usc.cur),num(last.eu),at('usc')+'the winners of the two');else assert.deepEqual([C.cs.cur.map(name),C.usc.cur.map(name)],[['Manchester United','Wigan'],['Bayern München','Chelsea']]);
    // play it, slot by slot, noting who is on the pitch in each midweek
    for(let w=1;w<=46;w++){
      const on=[],was=JSON.stringify(Object.entries(C).map(([k,c])=>c.rounds.map(r=>r.length)));
      for(const s of S.slots.filter(s=>s.w===w&&(s.t==='cup'||s.t==='eu'))){
        if(s.t==='cup')for(const k in C){   // what the calendar says before the match has to be what is played
          const f=C[k].R.findIndex((r,i)=>r.w.includes(w));if(f<0)continue;
          const open=ev(`cupOpen(ST.cups.${k})`),leg=C[k].R[f].w.indexOf(w);if(leg&&!open)continue;
          const T=open?C[k].rounds[f].filter(t=>t.w==null):ev(`cupDraw('${k}').ties`);assert.ok(T.length,at(k)+'no ties in week '+w);on.push(...T.flatMap(t=>[t.h,t.a]));
          for(const t of T.slice(0,3))for(const id of[t.h,t.a]){const x=ev(`slotFixture({t:'cup',w:${w}},${id})`);assert.ok(x&&x.o===(id===t.h?t.a:t.h)&&x.h===((id===t.h)===!leg),at(k)+'the calendar')}
          ties+=T.length;
        }else if(s.p==='lp')for(const k in S.eu)on.push(...(S.eu[k].lp.fx[s.m-1]||[]).flat());else for(const k in S.eu)on.push(...(S.eu[k].rounds[s.rd]||[]).flatMap(t=>[t.h,t.a]));
        ev(`play${s.t==='cup'?'Cup':'Eu'}Slot(${JSON.stringify(s)},()=>false,()=>null,()=>null)`);
      }
      assert.equal(uniq(on),on.length,at('week '+w)+on.filter((x,i)=>on.indexOf(x)!==i).map(name));
    }
    const games={};
    for(const k in C){
      const c=C[k],R=c.R,L=c.rounds.map(r=>r.length),big=(TIES[k]||(()=>null))(y);
      assert.ok(c.win!=null,at(k)+'a winner');assert.equal(c.rounds.length,R.length,at(k)+'rounds played');assert.equal(R[R.length-1].n,'Final');if(big)assert.deepEqual(L.slice(-big.length),big,at(k)+'ties '+L);
      const all=c.rounds.flat().flatMap(t=>[t.h,t.a]).concat(c.byes.flat());for(const id of all){assert.ok(!/ II$/.test(name(id)),at(k)+name(id)+' is a reserve team');if(k!=='usc')assert.equal(land(id),{fa:'England',lc:'England',eflt:'England',cs:'England',cdr:'Spain',sde:'Spain',dfb:'Germany',dsc:'Germany',ci:'Italy',si:'Italy'}[k]||'France')}
      if(['fa','dfb','ci','cdf','cdr','lc'].includes(k))for(const id of top({fa:'England',lc:'England',dfb:'Germany',ci:'Italy',cdf:'France',cdr:'Spain'}[k]))assert.ok(all.includes(id),at(k)+name(id)+' is missing');
      c.rounds.forEach((r,i)=>{
        const x=R[i],who=r.flatMap(t=>[t.h,t.a]);assert.equal(uniq(who.concat(c.byes[i])),who.length+c.byes[i].length,at(k)+x.n);
        assert.equal(!!x.two,TWO(k,y).includes(x.n),at(k)+x.n+' legs');assert.equal(!!x.rp,k==='fa'&&i<REPLAY(y),at(k)+x.n+' replays');assert.equal(x.w.length,x.two||x.rp?2:1);
        if(i===R.length-1)assert.equal(!!x.nt,k!=='dsc'&&!x.two,at(k)+'neutral final');
        for(const t of r){
          for(const id of[t.h,t.a])games[id]=(games[id]||0)+1+(t.l1?1:0);
          assert.ok(t.w===t.h||t.w===t.a);if(x.two)assert.deepEqual([t.l1[0]+t.l2[0],t.l1[1]+t.l2[1]],[t.hg,t.ag]);else if(t.l1){assert.ok(x.rp&&t.rp&&t.l1[0]===t.l1[1]);seen.replay++}else assert.ok(!t.rp);
          if(t.pen){seen.pens++;assert.equal(t.hg,t.ag)}else if(t.aw){seen.away++;assert.ok(x.aw&&t.hg===t.ag&&t.l2[0]!==t.l1[1]);assert.equal(t.w,t.l2[0]>t.l1[1]?t.h:t.a)}else assert.equal(t.w,t.hg>t.ag?t.h:t.a);
          if(k==='cdr'&&!x.nt)assert.ok(tier(t.h)>=tier(t.a),at(k)+'the lower division is at home');if(k==='dfb'&&!x.nt&&tier(t.a)>2)assert.ok(tier(t.h)>2);
        }
      });
      if(k!=='eflt'&&tier(c.win)>1)seen.lower++;
    }
    // the clubs in Europe join later
    const lc=C.lc,first=lc.R.findIndex(r=>r.n==='Round 3'),in3=lc.rounds[first].flatMap(t=>[t.h,t.a]),early=lc.rounds.slice(0,first).flat().flatMap(t=>[t.h,t.a]);
    assert.equal(in3.length,32);for(const id of early)if(tier(id)===1)assert.ok(!inEu(id)||Object.values(S.eu).some(e=>(e.drop||[]).includes(id)),at('lc')+name(id));for(const t of lc.rounds[lc.R.findIndex(r=>r.n==='Round 1')])assert.ok(tier(t.h)>1&&tier(t.a)>1);
    if(C.cdl){const c=C.cdl,i=c.R.findIndex(r=>r.n==='Round of 16');for(const id of top('France').filter(inEu))assert.ok(!c.rounds.slice(0,i).flat().some(t=>t.h===id||t.a===id),at('cdl')+name(id))}
    // the EFL Trophy: sixteen under-21 teams, always away in the groups
    const T=C.eflt,young=[...new Set(T.rounds.flat().flatMap(t=>[t.h,t.a]))].filter(id=>id<0&&tier(id)<3);
    if(y<=2015)assert.equal(young.length,0);else{
      assert.equal(young.length,16,at('eflt')+'under-21 teams');assert.ok(T.grp.every(g=>g.length===4&&g.filter(id=>id<0&&tier(id)<3).length===1));const g3=T.rounds.slice(0,3).flat();
      for(const id of T.grp.flat()){const m=g3.filter(t=>t.h===id||t.a===id);assert.equal(m.length,3);if(young.includes(id))assert.ok(m.every(t=>t.a===id));}
      for(const id of T.rounds[3].flatMap(t=>[t.h,t.a])){const g=T.grp.findIndex(x=>x.includes(id));assert.ok(ev(`cupGroup(ST.cups.eflt,${g})`).findIndex(x=>x.id===id)<2)}
      for(const t of T.rounds[3].concat(T.rounds[4]))assert.equal(T.north.includes(t.h),T.north.includes(t.a),at('eflt')+'north and south');
    }
    for(const id in games)if(id>=0&&id<1000)busiest=Math.max(busiest,games[id]);
    const fin=k=>{const t=C[k].rounds[C[k].rounds.length-1][0];return{win:C[k].win,ru:t.w===t.h?t.a:t.h}},N2=y>=2020?'uecl':'uel';
    last={main:{England:fin('fa'),Spain:fin('cdr'),Germany:fin('dfb'),Italy:fin('ci'),France:fin('cdf')},eu:[S.eu.ucl.win,S.eu.uel.win],won:[['England','uel',C.fa.win],['England',N2,C.lc.win],['Spain','uel',C.cdr.win],['Germany','uel',C.dfb.win],['Italy','uel',C.ci.win],['France','uel',C.cdf.win],...(C.cdl?[['France',N2,C.cdl.win]]:[])]};
  }
}
// a season from before these rules finishes with its five cups, one match a tie, and the season after has them all
{
  const E=engine(),{ev,st}=E;ev("newCareer({name:'A',pos:'ST',nat:'England',seed:'oldcups',startYear:2026});ST.me.cl=0;setupSeason()");
  // the five cups the way version 19 kept them, at the start of a season
  st().cup=[0,1,2,3,4].map(lg=>{const c=ev(`LGN[${lg}].country`),L=st().W.clubs.filter(x=>ev(`LGN[${x.lg}].country`)===c),low=Math.max(...L.map(x=>ev(`LGN[${x.lg}].tier`))),ent=[];
    for(const x of L){const t=ev(`LGN[${x.lg}].tier`),r=t===1?Math.min(low-1,2):low>3&&t===2||low===3&&t===2?1:0;(ent[r]=ent[r]||[]).push(x.id)}
    const names=[];let f=0;for(let r=0;r<ent.length||f>1;r++){f+=(ent[r]||[]).length;names.push({2:'Final',4:'Semi-final',8:'Quarter-final',16:'Round of 16',32:'Round of 32'}[f]||'Round '+(r+1));const p=2**Math.floor(Math.log2(f));f=p===f?f/2:p}
    return{nr:names.length,sizes:[],names,cur:ent[0],ent:[[],...ent.slice(1)],rounds:[],byes:[],win:null}});
  st().slots=st().slots.filter(s=>s.t!=='cup');for(const[r,w]of[2,7,11,15,21,25,33,38].entries())st().slots.push({t:'cup',r,w});st().slots.sort((a,b)=>a.w-b.w);
  delete st().cups;st()._from=19;ev('upgradeSave()');const C=st().cups;assert.deepEqual(Object.keys(C),['fa','cdr','dfb','ci','cdf']);assert.equal(st().cup,undefined);
  for(const s of st().slots.filter(s=>s.t==='cup'))ev(`playCupSlot(${JSON.stringify(s)},()=>false,()=>null,()=>null)`);
  for(const k in C){assert.ok(C[k].win!=null&&C[k].rounds.length===C[k].R.length,k+' of an old save');assert.ok(C[k].rounds.flat().every(t=>!t.l1));assert.equal(C[k].rounds.at(-1).length,1)}
  ev('ST.prev=LGN.map((_,i)=>table(i).map(c=>c.id));promoRel();ST.season++;rollWorld();setupSeason()');assert.deepEqual(Object.keys(st().cups),both(2027),'the season after an old one');
}
// a club from another country can win in Europe and not be in the data of the next season: another takes its place in the super cup
{
  const E=engine(),{ev,st}=E;ev("newCareer({name:'A',pos:'ST',nat:'England',seed:'gone',startYear:2021});ST.me.cl=0;setupSeason()");
  for(const s of st().slots.filter(s=>s.t==='eu'))ev(`playEuSlot(${JSON.stringify(s)},()=>false,()=>null,()=>null)`);
  const gone=+Object.keys(REAL.euro.seasons[2021]).find(i=>!REAL.euro.seasons[2022][i]),won=st().eu.ucl.win=0;st().eu.uel.win=1000+gone;
  ev('ST.prev=LGN.map((_,i)=>table(i).map(c=>c.id));promoRel();ST.season++;rollWorld();setupSeason()');const T=st().cups.usc.cur;
  assert.ok(T.length===2&&T[0]===won&&T[1]!==won&&T.every(id=>ev(`!!club(${id})`)),'the super cup after a winner who is gone: '+T);
}
// managers rest players in the smaller cups: about half the first choices, so the others and the young ones play
{
  const E=engine(),{ev}=E;ev("newCareer({name:'A',pos:'ST',nat:'England',seed:'rest',startYear:2026});ST.me.cl=0;setupSeason()");
  const team=rest=>ev(`(()=>{let first=0,young=0,n=0;for(const c of ST.W.clubs.filter(c=>c.lg<5)){const best=new Set(pickXI(c,{r:()=>1}).map(x=>x.p));for(let i=0;i<20;i++)for(const x of pickXI(c,R('rest'+c.id+'|'+i),${rest})){n++;if(best.has(x.p))first++;if(x.p.age<22)young++}}return[first/n,young/n]})()`),[a,ya]=team(0),[b,yb]=team(1);
  assert.ok(a>.85&&b>.4&&b<.68,`first choices: ${a} usually, ${b} rested`);assert.ok(yb>ya*1.15,`players under 22: ${ya} usually, ${yb} rested`);
  // and him: a young squad player starts more often there, a first choice less often
  const p=(role,age,rest)=>ev(`ST.me.role='${role}';ST.me.age=${age};playProbs('cup',${rest}).ps`);assert.ok(p('bench',18,1)>p('bench',18,0));assert.ok(p('starter',27,1)<p('starter',27,0));
}
assert.ok(seen.replay>20&&seen.away>2&&seen.pens>50&&seen.places>50,JSON.stringify(seen));
console.log('CUPS OK,',ties,'ties',JSON.stringify(seen),'most cup games by a club in a season',busiest);
