// money and life off the pitch: pay as the contract says, sponsors by level and year, and choices that change something
const assert=require('assert'),{world,play}=require('./lib');
const e=world({seed:'life',tier:1}),me=()=>e.st().me,view=()=>e.GAME.view('life'),act=(n,v)=>e.GAME.act(n,{v});
assert.deepEqual([view().offers.length,view().bank],[0,'€0'],'a child has neither');
play(e,()=>me().role!=='youth'&&me().age>=18&&view().offers.length>0);
const fee=()=>e.run('offersFor().map(o=>o.fee)');
// by level, and by year
const [ovr,o0,season,wg]=[me().ovr,me().o0,e.st().season,me().ct.w];
me().ct.w=1;me().o0=me().ovr=92;assert.ok(fee()[1]<=52,'never far above the wage');me().ct.w=600;
const at=(o,y)=>{me().o0=me().ovr=o;e.st().season=y;const f=fee();return f.length?f[0]:0};
assert.ok(at(60,2026)===0,'nobody pays a reserve');
assert.ok(at(75,2026)<at(85,2026)&&at(85,2026)<at(92,2026));
assert.ok(at(85,2013)<at(85,2026),'less money in 2013');
assert.ok(at(92,2026)<=20000,'thousands a year: no deal past €20M');
[me().o0,me().ovr,e.st().season,me().ct.w]=[o0,ovr,season,wg];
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
