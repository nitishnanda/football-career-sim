// The rules that change with the year, on both sides of each change.
// Usage: node test/rules.js
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const code=fs.readdirSync(path.join(root,'src')).filter(f=>/^[0-4]\d-.*\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const ev=new Function('REAL',code+'\nreturn s=>eval(s)')(REAL);
const names=(s,ny)=>ev('awardsAt')(s,ny).map(a=>a.name+' '+a.size).join(', ');
// awards: what each season gives at the New Year and at its end
assert.equal(names(2013,true),"FIFA Ballon d'Or 23, Golden Boy 20");
assert.equal(names(2016,true),"Ballon d'Or 30, Golden Boy 20");
assert.equal(names(2018,true),"Ballon d'Or 30, Golden Boy 20, Kopa Trophy 10");
assert.equal(names(2019,true),"Ballon d'Or 30, Golden Boy 20, Kopa Trophy 10, Yashin Trophy 10");
assert.equal(names(2020,true),'Golden Boy 20');
assert.equal(names(2020,false),'');
assert.equal(names(2021,false),"Ballon d'Or 30, Kopa Trophy 10, Yashin Trophy 10");
assert.equal(names(2022,true),'Golden Boy 20');
// tournaments: none in the summer of 2020, a winter World Cup in 2022/23
const tour=s=>{const t=ev('tourOf')(s);return t?t.y+' '+t.name+(t.winter?' winter':''):null};
assert.deepEqual([2013,2014,2015,2018,2019,2020,2021,2022,2023,2025].map(tour),['2014 World Cup',null,'2016 European Championship',null,null,'2021 European Championship',null,'2022 World Cup winter','2024 European Championship','2026 World Cup']);
assert.deepEqual([2013,2015,2018,2019,2020,2022,2024].map(s=>ev('intName')(0,s)),['World Cup qualifier','Euro qualifier','Euro qualifier','Euro qualifier','World Cup qualifier','Euro qualifier','World Cup qualifier']);
assert.equal(ev('breakName')(3,2017),'Friendly');assert.equal(ev('breakName')(3,2018),'Nations League');
// substitutes: three until the Covid restart; the Premier League and the EFL went back to three
const lg=n=>ev('LGN').findIndex(l=>l.n===n),subs=(n,s,w=1)=>ev('subsMax')(lg(n),s,w);
assert.deepEqual([subs('Premier League',2018),subs('Premier League',2019,20),subs('Premier League',2019,32),subs('Premier League',2020),subs('Premier League',2021),subs('Premier League',2022)],[3,3,5,3,3,5]);
assert.deepEqual([subs('La Liga',2020),subs('Championship',2020,5),subs('Championship',2020,20),subs('Championship',2021),subs('Championship',2022)],[5,3,5,3,5]);
// Covid: single-match ties from the 2020 quarter-finals only
assert.deepEqual([ev('oneLeg')(2019,1),ev('oneLeg')(2019,2),ev('oneLeg')(2018,2),ev('oneLeg')(2018,4)],[false,true,false,true]);
// and a whole 2019/20 season: the leagues that stopped play no more, and the season still ends
{ev('newCareer')({seed:'rules',name:'Test',nat:'England',pos:'CM',arch:'random',tier:2,startYear:2019});const ST=ev('ST');ST.phase='play';ST.me.cl=0;ST.me.age=18;ST.me.role='bench';ST.pend=null;ev('setupSeason')();
  for(let n=0;n<3000&&ST.season===2019;n++){if(ST.si<ST.slots.length){ev('runSlot')();ST.pend=null}else{ev('finishSeason')()}if(ST.pend&&ST.pend.t==='season')break}
  const played=n=>Math.max(...ST.W.clubs.filter(c=>c.lg===lg(n)).map(c=>c.t.p===0?0:c.t.w+c.t.d+c.t.l));
  assert.deepEqual(['Ligue 1','League One','League Two','Premier League'].map(played),[28,35,37,38]);
  assert.ok(ST.eu.ucl.win!=null);
  assert.deepEqual(ST.won.map(w=>w.y+' '+w.k),['2019 bdo','2019 gboy','2019 kopa','2019 yashin']);}
console.log('RULES OK');
// position wording: the club above until the last third, then the closest race still open
{const L=ev('posLine'),T=(pts,left,zones)=>pts.map((p,j)=>({name:'C'+(j+1),pts:p,left,zone:zones[j]||null}));
  const z=['Champions League place','Champions League place','Europa League place',null,null,'Relegation place'],pts=[70,69,60,59,40,30];
  assert.equal(L(T(pts,30,z),1,38,1),'1 point behind C1');
  assert.equal(L(T(pts,30,z),0,38,1),'1 point clear of C2');
  assert.equal(L(T([50,50,40],30,[]),1,38,1),'level on points with C1');
  assert.equal(L(T(pts,5,z),1,38,1),'1 point behind C1 in the title race');
  assert.equal(L(T(pts,5,z),3,38,1),'1 point behind the Europa League places');
  assert.equal(L(T(pts,5,z),4,38,1),'10 points clear of relegation');   // too far behind Europe: that race is over
  assert.equal(L(T(pts,3,z),4,38,1),'19 points behind C4');            // safe and out of everything: no race is named
  assert.equal(L(T(pts,0,z),0,38,1),'1 point clear of C2');            // the last day
  assert.equal(L(T(pts,0,z),5,38,1),'10 points behind C5');
  assert.equal(L(T([60,60,58],1,['Promotion place','Promotion place']),2,46,1),'2 points behind the promotion places');
  assert.equal(L(T([80,60,59,58],2,['Promotion place','Play-off place','Play-off place']),1,46,1),'2 points inside the play-off places');
}
console.log('WORDING OK');
