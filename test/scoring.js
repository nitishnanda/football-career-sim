// my share of the team's goals stays within what real strikers manage. The many-career measurement is test/careers.js
const assert=require('assert'),{engine}=require('./lib'),e=engine(),share=(s,age)=>e.run(`myShare(${s},.289,${age})`);
assert.ok(share(.5,26)<.34,'even far above his team he does not take half the goals');
assert.ok(share(.5,26)>share(.3,26)&&share(.3,26)>share(.2,26),'better still scores more');
assert.ok(share(.3,37)<share(.3,30)*.75,'it falls away with age');
console.log('scoring ok');
