// Polish is a nationality a player can have, with its own names, coach, badge and record
const assert=require('assert'),{world,play}=require('./lib');
const e=world({nat:'Poland',seed:'pl',tier:3});
assert.ok(e.GAME.view('choices').nations.some(n=>n.key==='Poland'));
assert.strictEqual(e.run("poolOf('Poland')"),'pol');
assert.ok(e.run('NSTR.Poland')>60&&e.run("natMgr('Poland')")!=='The national coach');
assert.ok(e.run("REAL.nations.Poland")>0);
play(e,()=>e.st().me.caps>0);
assert.ok(e.st().me.caps>0,'never called up');
const c=e.GAME.view('career');assert.ok(c.country.name==='Poland'&&c.country.badge,JSON.stringify(c.country));
assert.ok(c.chase.concat([]).some(x=>x.title==='Poland all-time goals'),c.chase.map(x=>x.title).join());
console.log('poland ok',e.st().me.caps,'caps');
