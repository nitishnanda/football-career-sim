// Awards night holds what was given that night, and only the prizes that existed that season. Usage: node test/awards.js
const assert=require('assert/strict'),{world,play}=require('./lib');
const e=world({startYear:2015}),seen={};
play(e,n=>{if(n.night)seen[n.night.id]=n.night;return e.st().season>=2023});
const names=id=>seen[id].prizes.map(p=>p.name).sort(),years=Object.keys(seen).map(id=>parseInt(id,10));
assert.ok(years.some(y=>y<2018)&&years.some(y=>y>=2021),'both eras were played: '+Object.keys(seen));
for(const[id,n]of Object.entries(seen)){
  const s=parseInt(id,10),all=e.run(`awardsAt(${s},${id.endsWith('|ny')})`);
  assert.deepEqual(names(id),all.filter(a=>a.k!=='bdo').map(a=>a.name).sort(),id);
  assert.equal(n.ballonDor,(all.find(a=>a.k==='bdo')||{}).name||null,id);
  if(n.ballonDor){assert.ok(n.list.length===10&&n.mine);assert.deepEqual(n.list.map(x=>x.rank),[1,2,3,4,5,6,7,8,9,10])}else assert.equal(n.list.length,0);
  if(s<2018)assert.ok(!names(id).includes('Kopa Trophy'),id+': there was no Kopa Trophy yet');
}
console.log('awards ok,',Object.keys(seen).length,'nights');
