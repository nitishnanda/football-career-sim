// leaderboards: each season shows the lists of that season and no later one, and I stand in my place among them
const assert=require('assert'),{world,play}=require('./lib.js'),B=require('../data/boards.json');
for(const[c,k]of Object.entries(B))for(const[kind,ys]of Object.entries(k))for(const[y,t]of Object.entries(ys)){
  assert.equal(t.length,10,c+kind+y);assert.ok(+y>=2013&&+y<=2026);
  t.forEach((r,i)=>{assert.ok(/^\p{Lu}/u.test(r[0])&&!/[{}|\[\]]/.test(r[0]),r[0]);assert.ok(r[1]>0&&(!i||r[1]<=t[i-1][1]),c+kind+y)});
}
const e=world({startYear:2015,seed:'boards'}),view=()=>e.GAME.view('boards').boards,get=id=>view().find(b=>b.id===id);
const s=()=>e.st().season;
let pl=get('Premier League goals');assert.deepEqual(pl.rows.map(r=>r.total),B['Premier League'].goals[s()].map(r=>r[1]));assert.ok(!pl.rows.some(r=>r.me));
assert.ok(!get('Bundesliga goals'),'a list from a later season');assert.ok(!get('Premier League assists'));
play(e,n=>n.pending==='offers');
const me=e.st().me,mine=me.rows.reduce((t,r)=>t+(r.by&&r.by.c['Premier League']?r.by.c['Premier League'][2]:0),0);
pl=get('Premier League goals');const row=pl.rows.find(r=>r.me);assert.equal(row?row.total:0,mine);
// a big career stands where its total puts it
me.rows.push({s:'x',youth:0,by:{c:{'Premier League':[700,700,200,0,0,0,0,0,0,0]},n:{},y:{}}});
pl=get('Premier League goals');const at=pl.rows.findIndex(r=>r.me);assert.ok(at>=0&&pl.rows[at-1].total>=pl.rows[at].total&&pl.rows[at+1].total<pl.rows[at].total);assert.equal(pl.rows[at].rank,at+1);
e.st().season=2040;assert.equal(get('Premier League goals').asOf,'As they stood in 2026');
console.log('boards ok');
