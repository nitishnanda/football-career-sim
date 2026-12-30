// hidden records and feats: nothing shows before it is earned, each is earned by what happened, and an old save gets only what its data proves
const assert=require('assert'),{world,play}=require('./lib');
const e=world({seed:'feats',tier:3}),list=()=>e.GAME.view('records').records,keys=()=>list().map(x=>x.key).sort().join();
play(e,n=>n.phase==='play');
assert.equal(keys(),'','nothing earned, nothing shown');
assert.equal(e.GAME.view('career').feats,0);
assert.ok(!JSON.stringify(e.GAME.view('stats',{of:'club'})).match(/streak/i),'no scoring run shown as a target');
const st=e.st(),me=st.me,now=e.run('label(ST.season)'),clubs=st.W.clubs,mine=clubs[me.cl];
me.log=[];st.inbox=[];delete me.tal;delete me.got;
const line=(season,o,g,a)=>me.log.push([season,'PL · Matchday 1',o,2,0,1,7,g,a,90,'',0]);
for(let i=0;i<4;i++)line(st.season,'X'+i,1,0);
assert.equal(keys(),'','four in a row is not a run');
line(st.season,'X4',1,0);assert.equal(keys(),'scoring');
for(let i=0;i<3;i++)line(st.season,'Y'+i,0,1);assert.equal(keys(),'involved,scoring');
// a former club, and every other club of a league
const other=clubs.find(c=>c.lg===mine.lg&&c.id!==mine.id);
me.rows.push({s:'2000/01',club:other.name,ap:10,g:0,a:0,age:17,youth:false});line(st.season,other.name,1,0);
assert.ok(keys().includes('former'));
for(const c of clubs)if(c.lg===mine.lg&&c.id!==mine.id)line(st.season,c.name,1,0);
assert.ok(keys().includes('league'));
// season tallies
me.tal={cards:{[now]:7},out:{[now]:4},inj:{[now]:2},debut:null};
assert.ok(!/cards|outside|injuries/.test(keys()));
me.tal={cards:{[now]:8},out:{[now]:5},inj:{},debut:{s:now,club:mine.name,o:'X0',g:3}};
for(let i=0;i<3;i++)st.inbox.push({title:'Injury: Knock',s:now+' · wk '+i,body:''});   // the old messages prove these
assert.ok(/cards/.test(keys())&&/outside/.test(keys())&&/injuries/.test(keys())&&/debut/.test(keys()));
assert.ok(!keys().includes('clubs'));
for(const n of['A','B','C','D','E'])me.rows.push({s:'2001/02',club:n,ap:1,g:0,a:0,age:17,youth:false});
assert.ok(keys().includes('clubs'));
// each is a screen of its own once, with an id that stays, and it survives a save
const ids=e.GAME.view('season').feats.filter(f=>f.kind==='record').map(f=>f.id);
assert.equal(ids.length,list().length);
const before=keys();me.log=[];st.inbox=[];assert.equal(keys(),before,'once earned it stays');
assert.ok(e.GAME.load(e.GAME.save()));assert.equal(keys(),before);
// a real career: the tallies are kept by the matches themselves
const w=world({seed:'feats real',tier:3});play(w,()=>w.st().me.rows.filter(r=>!r.youth).length>=6);
const T=w.st().me.tal;assert.ok(T&&Object.keys(T.cards).length,'cards were counted');
console.log('feats ok; six senior seasons earned:',w.GAME.view('records').records.map(x=>x.title+' '+x.value).join(', ')||'nothing');
