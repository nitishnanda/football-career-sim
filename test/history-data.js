// The real managers of past seasons, and the past winners of a career.
// Usage: node test/history-data.js
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const code=fs.readdirSync(path.join(root,'src')).filter(f=>/^[0-4]\d-.*\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const ev=new Function('REAL',code+'\nreturn s=>eval(s)')(REAL),id=n=>REAL.clubs.findIndex(c=>c.name===n),go=(startYear,seed='h')=>{ev('newCareer')({seed,name:'Test',nat:'England',pos:'CM',arch:'random',tier:2,startYear});return ev('ST')};
let made=0,real=0;
for(let y=2013;y<=2025;y++){
  const ST=go(y);
  for(const c of ST.W.clubs){
    const then=(REAL.hist[y][c.id]||{}).mgr||(REAL.managers[y]||{})[c.id],today=REAL.clubs[c.id].manager;
    assert.ok(c.mgr,`${y}: ${c.name} has no manager`);
    if(then){real++;assert.equal(c.mgr,then,`${y}: ${c.name}`)}else{made++;assert.notEqual(c.mgr,today,`${y}: ${c.name} has today's manager`)}
  }
}
assert.notEqual(go(2013).W.clubs[id('Brentford')].mgr,'Keith Andrews');
console.log(`${real} real managers, ${made} made up, over 13 starts`);

// a career from 2013: the winners from before it, and its own
{const ST=go(2013);
  const names=n=>ev('pastWinners')(n).map(r=>r.season+' '+r.winner);
  assert.equal(names('Premier League')[0],'2012/13 Manchester United');
  assert.equal(names("Ballon d'Or")[0],'2012 Lionel Messi');
  assert.deepEqual(names('Kopa Trophy'),[]);
  ST.phase='play';ST.me.cl=id('Arsenal');ST.me.age=18;ST.me.role='bench';ST.pend=null;ev('setupSeason')();
  for(let n=0;n<3000&&!ST.hof.length;n++){if(ST.si<ST.slots.length){ev('runSlot')();ST.pend=null}else ev('finishSeason')()}
  for(const n of['Premier League','FA Cup','Champions League',"Ballon d'Or",'Golden Boy','Premier League top scorer'])assert.ok(names(n)[0].startsWith(n==="Ballon d'Or"||n==='Golden Boy'?'2013 ':'2013/14 '),n+': '+names(n)[0]);
  delete ST.hof[0].cups;assert.equal(names('FA Cup')[0],'2013/14 Not recorded');}
{go(2026);const r=ev('pastWinners')("Ballon d'Or");assert.equal(r[0].season,'2026');assert.ok(!r.some(x=>x.season==='2020'))}
console.log('HISTORY DATA OK');
