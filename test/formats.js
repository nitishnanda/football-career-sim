// Every European competition in every season, in the format it really had: how many clubs, who meets whom, home and away, who goes through, one winner.
// Loads the engine files with no DOM, like bridge.js. Usage: node test/formats.js [seeds]
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['logos','logos'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const js='const REAL='+JSON.stringify(REAL)+';\n'+fs.readdirSync(path.join(root,'src')).filter(f=>/^([0-4]\d-.*|54-pack|55-migrate|56-bridge)\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const engine=()=>new Function(js+'\nreturn{G:GAME,st:()=>ST,ev:s=>eval(s)}')(),N=+process.argv[2]||2,uniq=a=>new Set(a).size;
// what each competition was: [clubs, groups, games, ties by knockout round], and the seasons it had it
const WANT={ucl:y=>y<2024?[32,8,6,[0,8,4,2,1]]:[36,0,8,[8,8,4,2,1]],uel:y=>y<2021?[48,12,6,[16,8,4,2,1]]:y<2024?[32,8,6,[8,8,4,2,1]]:[36,0,8,[8,8,4,2,1]],
  uecl:y=>y<2021?null:y<2024?[32,8,6,[8,8,4,2,1]]:[36,0,6,[8,8,4,2,1]]};
let games=0,slow=0;
for(let n=0;n<N;n++){
  const E=engine(),{ev,st}=E;ev(`newCareer({name:'A',pos:'ST',nat:'England',seed:'formats${n}',startYear:2013});ST.me.cl=0;setupSeason()`);
  const land=id=>ev(`nation(${id})`),KEYS=ev('Object.keys(EUN)');
  for(let y=2013;y<=2028;y++){
    if(y>2013){const t=Date.now();ev('ST.prev=LGN.map((_,i)=>table(i).map(c=>c.id));promoRel();ST.season++;rollWorld();setupSeason()');slow=Math.max(slow,Date.now()-t)}
    const at=k=>`${y} ${k}, seed ${n}: `,eu=st().eu,after={};
    assert.deepEqual(Object.keys(eu),KEYS.filter(k=>WANT[k](y)),at('')+'which competitions there are');
    assert.equal(uniq(Object.values(eu).flatMap(e=>e.teams)),Object.values(eu).flatMap(e=>e.teams).length,at('')+'a club is in two');
    for(const s of st().slots.filter(s=>s.t==='eu')){
      ev(`playEuSlot(${JSON.stringify(s)},()=>false,()=>null,()=>null)`);
      for(const k in eu)if(s.p==='lp'&&s.m===eu[k].lp.fx.length)after[k]=JSON.parse(JSON.stringify([eu[k].rank,eu[k].drop||[],eu[k].wait||[]]));
    }
    for(const k in eu){
      const e=eu[k],[teams,groups,G,ties]=WANT[k](y);assert.equal(e.teams.length,teams,at(k)+'clubs');assert.equal(e.grp?e.grp.length:0,groups,at(k)+'groups');assert.equal(e.lp.fx.length,G,at(k)+'games');
      const home={},met={};
      for(const r of e.lp.fx){assert.equal(uniq(r.flat()),teams,at(k)+'everybody plays once a round');for(const[h,a]of r){games++;home[h]=(home[h]||0)+1;(met[h]=met[h]||[]).push(a);(met[a]=met[a]||[]).push(h);assert.notEqual(land(h),land(a),at(k)+'two clubs of a country meet')}}
      for(const id of e.teams)assert.ok(!/HHH|AAA/.test(e.lp.fx.map(r=>r.some(m=>m[0]===id)?'H':'A').join('')),at(k)+'three in a row at home or away');
      for(const id of e.teams){assert.equal(home[id],G/2,at(k)+'home games');assert.equal(met[id].length,G);assert.equal(uniq(met[id]),groups?3:G,at(k)+'opponents');assert.equal(e.lp.tab[id].pl,G)}
      if(!groups){   // an even spread over the pots
        const s=ev(`byLevel(ST.eu.${k}.teams)`),P=G===6?6:4;for(const id of e.teams){const by=Array(P).fill(0);for(const o of met[id])by[Math.floor(s.indexOf(o)*P/teams)]++;assert.ok(by.every(x=>Math.abs(x-G/P)<=1),at(k)+'pots '+by)}
      }
      // the knockouts
      assert.deepEqual(e.rounds.map(r=>r.length),ties,at(k)+'ties');assert.ok(e.win!=null);
      const group=id=>e.grp.findIndex(x=>x.includes(id)),[rank,drop,wait]=after[k],first=e.rounds.findIndex(r=>r.length);
      e.rounds.forEach((r,i)=>{
        assert.equal(uniq(r.flatMap(t=>[t.h,t.a])),2*r.length);
        for(const t of r){
          assert.ok(t.w===t.h||t.w===t.a);if(i<4&&!(ev('ST').season===2019&&i>=2))assert.deepEqual([t.l1.length,t.l2.length],[2,2],at(k)+'two legs');else assert.equal(t.l1,undefined,at(k)+'a single final');
          if(groups&&i<2)assert.notEqual(land(t.h),land(t.a),at(k)+'two clubs of a country meet in round '+i);
          if(groups&&i===first)assert.ok(group(t.h)<0||group(t.h)!==group(t.a),at(k)+'two clubs of a group meet');
        }
        const from=i?e.rounds[i-1].map(t=>t.w).concat(i===1?wait:[]):null;if(from&&i!==first)assert.deepEqual(r.flatMap(t=>[t.h,t.a]).sort(),from.sort(),at(k)+'who is in round '+i);
      });
      const at2=(r,s)=>e.rounds[r].map(t=>t[s]).sort((a,b)=>a-b),num=a=>a.slice().sort((a,b)=>a-b),W=groups;
      if(!groups){assert.deepEqual(num(wait),num(rank.slice(0,8)));assert.deepEqual(num(at2(0,'h').concat(at2(0,'a'))),num(rank.slice(8,24)))}
      else{
        const place=p=>e.grp.map(x=>x.slice().sort((a,b)=>rank.indexOf(a)-rank.indexOf(b))[p]);assert.deepEqual(num(rank.slice(0,W)),num(place(0)),at(k)+'winners first');
        const up={uel:'ucl',uecl:'uel'}[k];if(up)assert.deepEqual(drop,after[up][0].slice(-2*eu[up].grp.length,-eu[up].grp.length),at(k)+'who comes down');else assert.equal(drop.length,0);
        if(k==='ucl')assert.deepEqual([at2(1,'a'),at2(1,'h')],[num(place(0)),num(place(1))],at(k)+'winners play runners-up, second leg at home');
        else if(W===12)assert.deepEqual([at2(0,'a'),at2(0,'h')],[num(place(0).concat(drop.slice(0,4))),num(place(1).concat(drop.slice(4)))],at(k)+'the seeds');
        else{assert.deepEqual([at2(0,'a'),at2(0,'h')],[num(place(1)),num(drop)]);assert.deepEqual(at2(1,'a'),num(place(0)),at(k)+'winners wait for the last 16')}
      }
    }
  }
}
// the winner of the Conference League plays in the Europa League the season after, unless his league has put him in the Champions League
{
  const{ev,st}=engine();ev(`newCareer({name:'A',pos:'ST',nat:'England',seed:'holder',startYear:2021});ST.me.cl=0;setupSeason()`);let sent=0;
  for(let y=2021;y<2032;y++){
    for(const s of st().slots.filter(s=>s.t==='eu'))ev(`playEuSlot(${JSON.stringify(s)},()=>false,()=>null,()=>null)`);
    if(y%2)st().eu.uecl.win=ev('table(0)[12].id');   // a club that would not get in by its league
    const won=st().eu.uecl.win;ev('ST.prev=LGN.map((_,i)=>table(i).map(c=>c.id));promoRel();ST.season++;rollWorld();setupSeason()');
    if(!ev(`!!club(${won})`))continue;sent++;const e=st().eu;assert.equal(['ucl','uel','uecl'].filter(k=>e[k].teams.includes(won)).join(),e.ucl.teams.includes(won)?'ucl':'uel',y+': the holder');
  }
  assert.ok(sent>6);
}
// so few countries to fill from that one of them would pass eight in the Europa Conference League. Eight groups keep a country apart, so it must not
{
  const{ev,st}=engine();ev(`newCareer({name:'A',pos:'ST',nat:'England',seed:'apart0',startYear:2022});ST.me.cl=0;setupSeason()`);
  ev(`for(const c of xClubs())if(c.lg==='Portugal')c.lg='Turkey'`);ev('setupSeason()');
  for(const k in st().eu){const c={};for(const id of st().eu[k].teams){const n=ev(`club(${id}).lg`);c[n]=(c[n]||0)+1}assert.ok(Math.max(...Object.values(c))<=st().eu[k].grp.length,k+' '+JSON.stringify(c))}
}
// what the app and the website show in the years of the groups: a table each, who goes through, and his own club wherever it is
{
  const{G,ev,st}=engine();G.start({name:'Groups',nat:'England',pos:'ST',tier:3,seed:'shown2',startYear:2013});const said=new Set(),notes=new Set();let n=0,down=0;
  const step=()=>{const p=G.view('pending');if(p&&p.type==='offers'){const L=p.options.filter(o=>o.canAccept&&o.kind!=='retire');G.act('acc',{v:(L.find(o=>o.kind==='stay')||L[0]).index})}else if(p)G.act(p.type==='academy'?'sign':'cont');else if(G.view('season').promotion)G.act('promo');else G.act(G.view('season').phase==='youth'?'yr':'next')};
  while(G.view('season').phase==='youth')step();
  for(;st().season<2023&&n<3500;n++){
    step();if(n%3||st().phase!=='play'||G.view('pending'))continue;const y=st().season;
    const menu=G.view('league').leagues.filter(l=>l.country==='Europe').map(l=>l.name);assert.deepEqual(menu,['Champions League','Europa League'].concat(y<2021?[]:['Europa Conference League']),y+': the menu');assert.equal(G.view('browse').europe.length,menu.length);
    for(const[id,k]of[[100,'ucl'],[101,'uel'],[102,'uecl']].slice(0,menu.length)){
      const v=G.view('league',{lg:id}),e=st().eu[k],by={};for(const r of v.table)(by[r.group]=by[r.group]||[]).push(r);
      assert.deepEqual(Object.keys(by),e.grp.map((_,i)=>'Group '+String.fromCharCode(65+i)));for(const g in by){assert.deepEqual(by[g].map(r=>r.pos),[1,2,3,4]);assert.deepEqual(by[g].map(r=>r.zone),k==='ucl'?['Round of 16 place','Round of 16 place','Europa League place',null]:y<2021?['Round of 32 place','Round of 32 place',null,null]:['Round of 16 place','Play-off place',k==='uel'?'Europa Conference League place':null,null])}
      notes.add(v.tableNote);for(const r of v.rounds)assert.ok(G.view('league',{lg:id,tab:'matches',round:r.round}).matches.length,r.name);assert.ok(v.matches.length&&v.matches.every(m=>v.rounds[m.round-1].name===m.name));
      assert.equal(v.leaders.goals.every((x,i,a)=>!i||a[i-1].value>=x.value),true);
      if((e.drop||[]).includes(st().me.cl)){down++;const c=G.view('league',{lg:0,tab:'cups'}).cups;if(ev('LGN[club(ST.me.cl).lg].country')==='England')assert.equal(c[0].name,'Europa League','the cup he is still in comes first')}
    }
    for(const c of G.view('league',{lg:G.view('league').id%1000,tab:'cups'}).cups)for(const r of c.rows){said.add(r.title.replace(/^\S+ clubs/,'clubs')+(r.text?' / '+r.text.replace(/\d+/g,'n').replace(/Group [A-L]/,'Group x'):''))}
  }
  assert.ok([...said].some(t=>/n points? after n games?/.test(t))&&[...said].some(t=>/of n in Group x/.test(t)),[...said].join('\n'));assert.ok(said.has('clubs in the top two')||said.has('clubs still in'));
  assert.ok(down,'his club never came down from the Champions League');console.log([...notes].join('\n'));
}
console.log(games+' group and league games checked, the slowest summer took '+slow+' ms\nFORMATS OK');
