// club records: a real one only where it is confirmed for that season, else the best in the save; an old save still counts my own figures
const assert=require('assert'),{world,play}=require('./lib');
const e=world({seed:'club records',tier:3}),rec=()=>e.GAME.view('clubRecords').clubs,line=(c,l)=>c.rows.find(r=>r.label===l);
play(e,()=>e.st().me.rows.filter(r=>!r.youth).length>=3);
const me=e.st().me,clubs=rec();
assert.ok(clubs.length,'a club to show');
for(const c of clubs){
  assert.equal(c.rows.length,6);assert.ok(c.rows.every(r=>r.value&&r.text));
  const mine=me.rows.filter(r=>!r.youth&&r.club===c.name).reduce((t,r)=>t+r.ap,0),best=+line(c,'Appearances').value;
  assert.ok(best>=mine,c.name+': the record is at least my '+mine);
}
// the current season is counted once: the view is the same however often it is read, and after a reload
const now=JSON.stringify(rec());assert.equal(JSON.stringify(rec()),now);assert.ok(e.GAME.load(e.GAME.save()));assert.equal(JSON.stringify(rec()),now);
// real figures only where confirmed that season
const view=(season,club)=>{e.st().season=season;const id=e.st().W.clubs.findIndex(c=>c.name===club);e.st().me.cl=id;e.st().me.role='starter';return rec().find(c=>c.name===club)};
assert.equal(line(view(2013,'Arsenal'),'Goals').value,'228');
assert.ok(!line(view(2013,'Chelsea'),'Goals').text.includes('real'),'Lampard had not passed Tambling yet');
assert.equal(line(view(2014,'Chelsea'),'Goals').text.split(' · ')[0],'Frank Lampard');
assert.ok(!line(view(2017,'Manchester United'),'Goals').text.includes('real'));
assert.ok(line(view(2030,'Liverpool'),'Goals').text.includes('as in 2026'));
assert.ok(!line(view(2026,'Borussia Dortmund'),'Goals').text.includes('real'));
// a figure in the save that passes the real one says so
e.st().me.rows.push({s:'2031/32',age:41,club:'Arsenal',ap:900,g:300,a:5,avg:7,ovr:90});
const a=view(2032,'Arsenal');
assert.ok(+line(a,'Goals').value>=300&&+line(a,'Appearances').value>=900);assert.equal(line(a,'Oldest scorer').value,'41');
assert.ok(line(a,'Goals').text.startsWith('You · past Thierry Henry'));
// a save from before this has no team-mates kept, and still counts my own seasons
delete e.st().me.crec;assert.ok(rec().some(c=>c.name==='Arsenal'&&+line(c,'Appearances').value>=900));
console.log('club records ok',clubs.map(c=>c.name+': '+c.rows.map(r=>r.value).join('/')).join('; '));
