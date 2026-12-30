// the cabinet holds every prize he has, with when and where, and a place for those still to win
const assert=require('assert'),{world,play}=require('./lib');
const e=world({nat:'England',seed:'news',tier:3});
let v=e.GAME.view('cabinet');
assert.ok(v.team.every(x=>!x.wins.length)&&v.personal.every(x=>!x.wins.length)&&v.personal.some(x=>x.key==='gboy'),'a new career has only empty places');
play(e,()=>e.st().me.hon.length>6&&e.st().me.aw.some(a=>!/#/.test(a.t)));
v=e.GAME.view('cabinet');const me=e.st().me,all=v.team.concat(v.personal);
assert.strictEqual(all.reduce((t,x)=>t+x.wins.length,0),me.hon.length+me.aw.filter(a=>!/: #\d+$/.test(a.t)).length,'a prize is missing or doubled');
assert.strictEqual(new Set(all.map(x=>x.name)).size,all.length);
assert.ok(all.every(x=>x.wins.every(w=>w.season&&w.club)),JSON.stringify(all));
assert.ok(v.team.some(x=>!x.wins.length));
console.log('cabinet ok',all.filter(x=>x.wins.length).length,'of',all.length);
