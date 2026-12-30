// only Europe plays the Euro; everyone else plays their own cup, in the years it is really played
const assert=require('assert'),{world,play,step}=require('./lib');
const e=world({nat:'Brazil',seed:'cont',tier:3}),ev=e.run;
const years=(nat,name)=>{const out=[];for(let s=2013;s<2036;s++)for(const t of ev('toursOf')(s,nat))if(t.name===name)out.push(t.y);return out.join()};
assert.equal(years('Brazil','Copa América'),'2015,2016,2019,2021,2024,2028,2032,2036');
assert.equal(years('Ghana','Africa Cup of Nations'),'2015,2017,2019,2021,2023,2025,2027,2028,2031,2033,2035');
assert.equal(years('Japan','Asian Cup'),'2015,2019,2023,2027,2031,2035');
assert.equal(years('Mexico','Gold Cup'),'2015,2017,2019,2021,2023,2025,2027,2029,2031,2033,2035');
for(const n of['Brazil','Ghana','Japan','Mexico'])assert.equal(years(n,'European Championship'),'');
assert.equal(years('Poland','European Championship'),'2016,2021,2024,2028,2032,2036');
assert.equal(ev('intName')(0,2027,'Japan'),'Asian Cup qualifier');assert.equal(ev('intName')(0,2027,'Brazil'),'World Cup qualifier');assert.equal(ev('breakName')(3,2024,'Ghana'),'Friendly');
// a whole career: the matches, opponents and trophies are the confederation's own
for(const[nat,cup]of[['Brazil','Copa América'],['Ghana','Africa Cup of Nations'],['Japan','Asian Cup'],['USA','Gold Cup']]){
  const e=world({nat,seed:'cont '+nat,tier:3}),seen=new Set(),opp=new Set();
  play(e,()=>{for(const l of e.st().mineLog||[]){const[c]=l.c.split(' · ');if(e.run('TOURRE').test(l.c)){seen.add(c);if(c===cup)opp.add(l.o)}}return seen.has(cup)&&e.st().season>e.st().yr0+8+6},600);
  assert.ok(seen.has(cup)&&!seen.has('European Championship'),nat+': '+[...seen]);
  const conf=e.run('CONF[confOf(ST.me.nat)]');for(const o of opp)assert.ok(conf.nats.concat(Object.keys(conf.more)).includes(o),nat+' played '+o);
  const c=e.GAME.view('cabinet');assert.ok(c.team.some(x=>x.name===cup),nat);assert.ok(!c.team.some(x=>x.name==='European Championship'),nat);
  console.log(' ',nat,[...seen].join(', '));
}
// an old save of a South American in the middle of nothing loses its unplayed Euro and gains the Copa
const o=world({nat:'Argentina',seed:'old',tier:3});o.run("ST.phase='play';ST.season=2027;ST.si=0;ST.pend=null;ST.slots=[{t:'lg',w:46}].concat(Array.from({length:7},(_,r)=>({t:'tour',r,w:47+r})))");
assert.ok(o.GAME.load(o.GAME.save()));assert.deepEqual([...new Set(o.st().slots.filter(x=>x.t==='tour').map(x=>x.n))],['Copa América']);
console.log('continents ok');
