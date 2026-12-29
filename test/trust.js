// Manager trust changes minutes, every new manager starts again with him, and the words fit his role.
// Usage: node test/trust.js
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const code=fs.readdirSync(path.join(root,'src')).filter(f=>/^[0-4]\d-.*\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const ev=new Function('REAL',code+'\nreturn s=>eval(s)')(REAL),club=REAL.clubs.findIndex(c=>c.name==='Barcelona');
ev('newCareer')({seed:'trust',name:'Test',nat:'England',pos:'W',side:'Left',arch:'random',tier:2,startYear:2013});
const ST=ev('ST'),me=ST.me;me.cl=club;me.age=18;me.role='bench';me.form=[];me.ss={};me.inj=0;me.sus=0;ST.phase='play';ST.slots=[];ST.si=0;
const rival=()=>ev('selData()').rows[0].ovr,at=(trust,ovr)=>{me.trust=trust;me.ovr=ovr;return ev('playProbs')('lg')};
// a rival within 3 of him either way: low to high trust is worth 15 points of the chance to start
for(const gap of[-3,0,3]){const o=rival()-gap,d=at(99,o).ps-at(20,o).ps;assert.ok(d>=.15,`rival ${gap} above: trust moves the start chance by ${(d*100).toFixed(0)} points`)}
// far behind a star he does not start, but trust still moves his chance off the bench
{const o=rival()-14;assert.ok(at(99,o).pb-at(20,o).pb>=.15,'trust does not change minutes off the bench')}
// a new manager, however he arrives, does not inherit the old one's opinion
for(const how of['sack','season']){
  const c=ev('club')(club);me.trust=99;
  if(how==='sack')ev('sack')(c,ev('R')('x'),'for the test');
  else{c.mgr='Nobody At All';ev('applyHistoricSeason')(ev('R')('y'))}
  assert.equal(Math.round(me.trust),Math.round(55+44*.4),how+': trust is not reset');
}
// the word for his trust fits his place in the team
me.role='bench';assert.equal(ev('trustWord')(92),'Trusts you off the bench');me.role='starter';assert.equal(ev('trustWord')(92),'Full trust');
console.log('TRUST OK');
