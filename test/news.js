// headlines and posts follow what happened to him, not every match, and never give away what is hidden
const assert=require('assert'),{world,play}=require('./lib');
const e=world({nat:'England',seed:'news',tier:3});
play(e,()=>e.st().season>=e.st().yr0+8+6);
const all=e.st().buzz,me=e.st().me;
assert.ok(all.length>3,'nothing said: '+(all||[]).length);
assert.ok(all.length<=30&&all.every(x=>x.p.length>=2&&x.p.length<=3));
assert.ok(!/potential|undefined|NaN|null|\[object/.test(JSON.stringify(all)),JSON.stringify(all));
const apps=me.rows.reduce((t,r)=>t+r.ap,0),match=all.filter(x=>/against|Questions for/.test(x.t));
assert.ok(match.length<apps/4,match.length+' of '+apps);
assert.strictEqual(e.GAME.view('season').buzz.length,Math.min(10,all.length));
// an older save has none
delete e.st().buzz;assert.deepStrictEqual(e.GAME.view('season').buzz,[]);
e.run("ST.seed='x';buzzAwards([\"Ballon d'Or: #3\"])");assert.ok(/finishes third for the Ballon/.test(e.st().buzz[0].t),e.st().buzz[0].t);
e.run("buzzRecord('Premier League all-time goals')");assert.ok(e.st().inbox[0].title.startsWith('Record broken'));
console.log('news ok',all.length,'of',apps,'games');
for(const x of all.slice(0,6))console.log(' ',x.s,x.t);
