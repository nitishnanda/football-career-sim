// Starts in the past: the real clubs in their real divisions, levels that fit, and careers from before that brought into line.
// Usage: node test/eras.js            the checks
//        node test/eras.js 20 8       and then 20 careers of 8 seasons from 2013, 2018 and 2026: the strongest clubs and who won what
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const code=fs.readdirSync(path.join(root,'src')).filter(f=>/^[0-4]\d-.*\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const ev=new Function('REAL',code+'\nreturn s=>eval(s)')(REAL),st=()=>ev('ST');
const start=(startYear,seed,pos='CM')=>{ev('newCareer')({seed,name:'Test',nat:'England',pos,arch:'random',tier:2,startYear});return st()};
const top=n=>ev('ST.W.clubs.concat(xClubs()).map(c=>[c,xLevel(c)]).sort((a,b)=>b[1]-a[1])').slice(0,n);
const GREAT=new Set(Object.keys(ev('GREATS')));   // the all-time greats stand above their year on purpose
const best=n=>{const a=st().W.pl.filter(p=>p&&p.cl>=0&&p.cl<1000&&ev('club')(p.cl).lg<5).map(p=>GREAT.has(p.n)?Math.min(p.ovr,91):p.ovr).sort((a,b)=>b-a);return a.slice(0,n).reduce((s,x)=>s+x,0)/n};
const summer=()=>ev('ST.prev=LGN.map((_,i)=>table(i).map(c=>c.id));promoRel();ST.season++;rollWorld();setupSeason()');
const C=ev('CO'),LG=ev('LGN'),id=n=>REAL.clubs.findIndex(c=>c.name===n);

start(2026,'now');const now=[1,10,50,300].map(best),low=lg=>{const L=st().W.clubs.filter(c=>c.lg===lg).map(c=>ev('xLevel')(c));return L.reduce((a,b)=>a+b,0)/L.length},lows=LG.map((l,i)=>l.eu?null:low(i));
for(let y=2013;y<=2025;y++){
  const ST=start(y,'era'+y),H=REAL.hist[y],by=LG.map(()=>[]);for(const c of ST.W.clubs)by[c.lg].push(c);
  by.forEach((L,i)=>assert.equal(L.length,LG[i].md/2+1,`${y}: ${LG[i].n} has ${L.length} clubs`));
  for(const ct of C){   // a real top-flight club is in the top division, unless there are more of them than places
    const lg=LG.findIndex(l=>l.country===ct&&l.tier===1),real=ST.W.clubs.filter(c=>H[c.id]&&LG[c.lg].country===ct),out=real.filter(c=>c.lg!==lg);
    assert.equal(out.length,Math.max(0,real.length-by[lg].length),`${y}: ${out.map(c=>c.name)} not in ${LG[lg].n}`);
    if(out.length)assert.ok(out.every(c=>LG[c.lg].tier===2));
  }
  assert.ok(top(20).every(([c])=>c.id>=1000||H[c.id]),`${y}: no real squad, but among the 20 strongest: ${top(20).filter(([c])=>c.id<1000&&!H[c.id]).map(([c])=>c.name)}`);
  [1,10,50,300].forEach((n,i)=>assert.ok(Math.abs(best(n)-now[i])<1.7,`${y}: the best ${n} average ${best(n).toFixed(1)}, and ${now[i].toFixed(1)} in 2026`));
  LG.forEach((l,i)=>{if(!l.eu&&l.tier>1)assert.ok(Math.abs(low(i)-lows[i])<4.5,`${y}: ${l.n} averages ${low(i).toFixed(1)}, and ${lows[i].toFixed(1)} in 2026`)});
}
{const ST=start(2013,'names'),lg=n=>LG[ST.W.clubs[id(n)].lg].s;for(const n of['Swansea','West Brom','Stoke City','Norwich'])assert.equal(lg(n),'PL',n);for(const n of['Leicester','Brentford','Brighton'])assert.equal(lg(n),'CH',n);
  const cr=ST.W.pl.find(p=>p.n==='Cristiano Ronaldo');assert.ok(cr.ovr>=88,'Ronaldo is '+cr.ovr)}
console.log('starts from 2013 to 2025: real clubs, real divisions, levels like 2026');

// made-up names: never a letter at the end, never someone else's or a real player's
{const ST=start(2013,'made');for(let i=0;i<6;i++)summer();
  const made=ST.W.pl.filter(p=>p&&p.cl>=0&&p.fk),real=new Set(ev('realNames()')),seen=new Set();
  for(const p of made){assert.ok(!/ [A-Z]\.$/.test(p.n),p.n);assert.ok(!real.has(p.n),p.n+' is a real player');assert.ok(!seen.has(p.n),p.n+' twice');seen.add(p.n)}
  console.log(made.length+' made-up players, all with a name of their own')}

// the all-time greats at their peak, and an old save brought to the scale of its season with everyone's standing kept
{const ST=start(2016,'great'),ovr=n=>ST.W.pl.find(p=>p&&p.cl>=0&&p.n===n).ovr;
  assert.ok(ovr('Lionel Messi')>=94&&ovr('Cristiano Ronaldo')>=93,'the greats');
  delete ST.hs;ev("applyHistoricSeason(R('old'))");
  for(const p of ST.W.pl)if(p&&p.n==='Lionel Messi'){p.ovr=83}
  const before=ST.W.pl.filter(p=>p&&p.cl>=0&&!GREAT.has(p.n)).map(p=>[p,p.ovr]),me=ST.me.ovr,above=before.filter(x=>x[1]>me).length,rows=JSON.stringify(ST.me.rows);
  assert.equal(ev('toEraScale()'),true);ev('refresh(ST.me)');assert.equal(ev('toEraScale()'),false,'once only');
  assert.equal(ovr('Lionel Messi'),94);assert.equal(JSON.stringify(ST.me.rows),rows);
  before.sort((a,b)=>a[1]-b[1]);for(let i=1;i<before.length;i++)assert.ok(before[i][0].ovr>=before[i-1][0].ovr,'order kept');
  assert.ok(Math.abs(before.filter(x=>x[0].ovr>ST.me.ovr).length-above)<=before.length*.08,'my standing');
}
console.log('greats at their peak, and an old save on the scale of its season');

// Covid: no internationals once football stopped in March 2020
{const ints=y=>{const ST=start(y,'covid');ST.me.cl=0;ev('setupSeason()');return ST.slots.filter(s=>s.t==='int')};assert.ok(ints(2019).length&&ints(2019).every(s=>s.w<31));assert.equal(ints(2018).length,4)}
// a career from before this: today's divisions and strengths, and the old rating scale
{const ST=start(2013,'old');delete ST.hs;delete ST.lv;const RC=REAL.clubs,g=ev('R')('old');
  ST.W.clubs.forEach((c,i)=>{c.lg=ev('DIVI')[RC[i].div];if(!REAL.hist[2013][i]){c.base=c.b0=c.lg<5?77:68;for(const p of c.sq.map(x=>ST.W.pl[x])){p.ovr=Math.round(c.base+g.norm(0,3));p.pa=p.ovr+1}c._bp=null}});
  for(const c of ST.W.clubs)c.t={p:0,w:0,d:0,l:0,gf:0,ga:0};ev('setupSeason()');
  const me=ST.me.ovr;assert.ok(top(10).some(([c])=>c.id<1000&&!REAL.hist[2013][c.id]),'the old world had them on top');
  const where=ev('ST.prev=LGN.map((_,i)=>table(i).map(c=>c.id));promoRel();ST.W.clubs.map(c=>c.lg)');ev('ST.season++;rollWorld()');
  assert.deepEqual(ST.W.clubs.map(c=>c.lg),where,'its divisions stay');assert.equal(ST.me.ovr,me);assert.equal(ST.hs,undefined);assert.equal(ST.lv,1);
  assert.ok(top(20).every(([c])=>c.id>=1000||REAL.hist[2014][c.id]),'too strong: '+top(20).filter(([c])=>c.id<1000&&!REAL.hist[2014][c.id]).map(([c])=>c.name));
  const m=ST.W.pl.find(p=>p.n==='Lionel Messi'&&p.cl>=0),v=REAL.hist[2014][id('Barcelona')].p.find(p=>p[0]==='Lionel Messi');assert.equal(m.ovr,Math.round(ev('rawRating')(v[4],2014-v[2],v[1])),'the old scale');
  assert.equal(ST.inbox.filter(m=>m.title==='Clubs brought into line').length,1);const n=ST.inbox.length;ev('setupSeason()');summer();assert.equal(ST.inbox.slice(0,ST.inbox.length-n).filter(m=>m.title==='Clubs brought into line').length,0,'only once');
  const now=start(2026,'old26');delete now.lv;ev('setupSeason()');summer();assert.ok(!now.inbox.some(m=>m.title==='Clubs brought into line'),'a career from today has nothing to bring into line');
  console.log('a career from before: its divisions, its scale, and nobody too strong')}
// the manager's trust: 25 points are worth 2 overall in the fight for a place
{const ST=start(2026,'trust');ST.me.cl=0;ev('setupSeason()');const sel=t=>{ST.me.trust=t;return ev('selData()').mySel};assert.ok(Math.abs(sel(85)-sel(60)-2)<1e-9);assert.ok(Math.abs(sel(60)-sel(35)-2)<1e-9)}
console.log('ERAS OK');

// ---------- the simulation ----------
const N=+process.argv[2]||0,YS=+process.argv[3]||8;
for(const y0 of N?(process.argv[4]||'2013,2018,2026').split(',').map(Number):[]){
  const lv={0:{},4:{},8:{}},won={},add=(o,k,v)=>{const x=o[k]=o[k]||[0,0];x[0]++;x[1]+=v},line=(o,n,f)=>Object.entries(o).sort((a,b)=>b[1][0]-a[1][0]||b[1][1]-a[1][1]).slice(0,n).map(f).join(', ');
  const nohist={0:0,4:0,8:0},snap=k=>top(300).forEach(([c,l],i)=>{add(lv[k],c.name,l);if(i<20&&c.id<1000&&y0<2026&&!Object.values(REAL.hist).some(h=>h[c.id]))nohist[k]++});
  for(let i=0;i<N;i++){
    const ST=start(y0,'sim'+i,['ST','W','CM','CB','GK','AM','FB','DM'][i%8]);let n=0,season=0;
    while(n<YS){
      if(ST.phase==='youth'){if(ST.pend)ev('pickAcademy')(0);else ev('youthYear')();continue}
      if(season!==ST.season){season=ST.season;if(lv[n])snap(n)}
      if(ST.pend){
        if(ST.pend.t==='season'){
          LG.forEach((l,lg)=>{if(!l.eu&&l.tier===1)add(won[l.n]=won[l.n]||{},ev('table')(lg)[0].name,0)});add(won['Champions League']=won['Champions League']||{},ev('club')(ST.eu.ucl.win).name,0);
          n++;const o=ST.pend.opts;ev('applyOffer')(Math.max(0,o.findIndex(x=>x.k==='keep'||x.k==='stay'||x.k==='return')));if(n===YS&&lv[n])snap(n);continue}
        ev('closePend')();continue;
      }
      ev('step')();
    }
  }
  console.log(`\n===== ${N} careers from ${y0}, ${YS} seasons each =====`);
  for(const k of[0,4,8])if(k<=YS)console.log(`${k?'After '+k+' seasons':'At the start'}, the 10 strongest: `+Object.entries(lv[k]).map(([c,[,s]])=>[c,s/N]).sort((a,b)=>b[1]-a[1]).slice(0,10).map(([c,s])=>c+' '+s.toFixed(1)).join(', '));
  for(const k in won)console.log(`${k} (${N*YS} titles): `+line(won[k],8,([c,[x]])=>c+' '+x));
}
