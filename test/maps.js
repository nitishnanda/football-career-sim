// shot and touch places are recorded as a match is played; a match without them shows nothing
const assert=require('assert'),{world,play,step}=require('./lib');
const mine=e=>e.st().me,club=e=>['lg','cup','eu'].reduce((t,k)=>t+mine(e).ss[k].sh,0);
const run=()=>{const e=world({seed:'maps1'});play(e,()=>{const s=e.st(),l=s.last;return s.me.role!=='youth'&&l&&l.st&&l.st.g>0&&/Matchday/.test(l.c)&&club(e)>5});return e};
const e=run(),l=e.st().last,s=l.st,m=s.map;
assert.strictEqual(m.s.length,s.sh,'one place for every shot');
assert.strictEqual(m.s.filter(p=>p[3]&1).length,s.g,'goals among them');
assert.strictEqual(m.a.length,s.a);
assert.strictEqual(s.xg,Math.round(m.s.reduce((t,p)=>t+p[2],0)*100)/100,'xG is the sum of the shots');
for(const p of m.s)assert.ok(p[2]>0&&p[2]<1&&p[0]>=0&&p[0]<=100&&p[1]>0&&p[1]<=45);
assert.strictEqual(JSON.stringify(run().st().last.st.map),JSON.stringify(m),'the same every time');
const sh=e.GAME.view('season').shots;
assert.strictEqual(sh.shots.length,club(e));assert.strictEqual(sh.missing,0);
assert.strictEqual(sh.heat.length,80);assert.ok(sh.heat.some(n=>n>0));
let v=e.GAME.view('match',{});
assert.strictEqual(v.touches.goals.length,v.score.goals);assert.strictEqual(v.touches.shots.length,s.sh-s.g);
assert.ok(v.touches.goals.every(p=>p.x>70&&p.minute));
// an older save: the numbers stay, nothing is drawn for them
for(const r of e.st().hist)if(r.st)delete r.st.map;delete mine(e).shots;
assert.strictEqual(e.GAME.view('match',{}).touches,null);
const old=e.GAME.view('season').shots;
assert.strictEqual(old.shots.length,0);assert.strictEqual(old.missing,club(e));assert.ok(old.heat.every(n=>n===0));
const before=club(e),year=e.st().season;play(e,()=>e.st().season===year?club(e)>before:club(e)>0);
assert.strictEqual(e.GAME.view('season').shots.shots.length,club(e)-(e.st().season===year?before:0),'recorded from here on');
console.log('maps ok',JSON.stringify({shots:before,xg:s.xg}));
