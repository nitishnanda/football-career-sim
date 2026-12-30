// money and life off the pitch: pay as the contract says, sponsors by level and year, and choices that change something
const assert=require('assert'),{world,play}=require('./lib');
const e=world({seed:'life',tier:1}),me=()=>e.st().me,view=()=>e.GAME.view('life'),act=(n,v)=>e.GAME.act(n,{v});
assert.deepEqual([view().offers.length,view().bank],[0,'€0'],'a child has neither');
play(e,()=>me().role!=='youth'&&me().age>=18&&view().offers.length>0);
const fee=()=>e.run('offersFor().map(o=>o.fee)');
// by level, age, fame and year, and never out of proportion to the wage
const m=me(),was={ovr:m.ovr,o0:m.o0,age:m.age,caps:m.caps,w:m.ct.w,aw:m.aw,season:e.st().season};
const best=(o={})=>{Object.assign(m,{age:26,caps:0,aw:[]},{o0:o.ovr||80,ovr:o.ovr||80},o.me);m.ct.w=o.w||600;e.st().season=o.year||2026;const f=fee();return f.length?f[0]:0};
assert.strictEqual(best({ovr:60}),0,'nobody pays a reserve');
assert.ok(best({ovr:75})<best({ovr:85})&&best({ovr:85})<best({ovr:92}));
assert.ok(best({ovr:85,year:2013})<best({ovr:85}),'less money in 2013');
assert.ok(best({me:{age:19}})<best(),'a teenager is worth less to a brand');
assert.ok(best({me:{caps:60}})>best(),'so is a man nobody has seen play for his country');
for(const style of['comfortable','lavish']){m.life={...m.life,bank:0,since:null,style,physio:false,coach:false,deal:null,last:null};
  const young=best({w:3.3,me:{age:19,caps:5}});assert.ok(young>0&&young<=3.3*52*.2,style+' teenager: '+young);
  assert.ok(best({w:100})<=100*52*.75,style+' prime');
  assert.ok(best({ovr:93,w:100,me:{aw:[{t:"Ballon d'Or"}]}})<=100*52*1.5,style+' the best in the world')}
assert.ok(best({ovr:94})<=20000*1.25);
delete m.life;Object.assign(m,{ovr:was.ovr,o0:was.o0,age:was.age,caps:was.caps,aw:was.aw});m.ct.w=was.w;e.st().season=was.season;
// a deal is signed once and the others go
const offers=view().offers;assert.equal(offers.length,2);act('deal',offers[0].index);
assert.ok(view().deal);assert.equal(view().offers.length,0);const signed=me().life.deal.fee;act('deal',1);assert.equal(me().life.deal.fee,signed);
// a lifestyle and staff are choices, and cost
act('style','lavish');assert.equal(view().styles.find(s=>s.on).key,'lavish');act('style','nonsense');assert.equal(me().life.style,'lavish');
me().life.bank=1000;act('staff','physio');assert.equal(me().life.physio,true);act('staff','physio');assert.equal(me().life.physio,false);act('staff','physio');
// a season's money is settled when it ends
const wage=me().ct.w,bank=me().life.bank,y=e.st().season;play(e,()=>e.st().season>y);
const last=me().life.last;assert.equal(last.season,y);assert.equal(last.wages,Math.round(wage*52));assert.ok(last.sponsor>0&&last.tax>0&&last.living>0&&last.staff>0);
assert.equal(last.net,last.wages+last.sponsor-last.tax-last.living-last.staff);assert.equal(me().life.bank,Math.max(0,bank+last.net));
assert.ok(view().last.length>0);
// the physio shortens a lay-off, the coach speeds training
assert.equal(e.run('weeksOut(8)'),6);assert.equal(e.run('weeksOut(1)'),1);act('staff','physio');assert.equal(e.run('weeksOut(8)'),8);
assert.equal(e.run('trainRate()'),1);me().life.bank=1000;act('staff','coach');assert.equal(e.run('trainRate()'),1.25);
// what cannot be paid for is not taken on
me().life.bank=0;me().ct.w=1;act('staff','physio');assert.equal(me().life.physio,false);
// an older save starts from nothing, with nothing made up for the years before
delete me().life;assert.equal(view().bank,'€0');assert.equal(view().since,null);assert.equal(view().last.length,0);
console.log('life ok',JSON.stringify({wage,last}));
