// play-offs by season: who plays, how many rounds, and who goes up and down
const fs=require('fs'),path=require('path'),assert=require('assert'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const code=fs.readdirSync(path.join(root,'src')).filter(f=>/^[0-4]\d-.*\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const ev=new Function('REAL',code+'\nreturn s=>eval(s)')(REAL);
// every round built, as it is built
globalThis.SEEN=[];ev('{const f=poRound;poRound=(p,s,w)=>{const r=f(p,s,w);if(r)SEEN.push([p.d,r.name+"x"+r.ties.length+"/"+r.ties[0].legs]);return r}}');
const names=ev('LGN').map(l=>l.n),by=n=>names.indexOf(n);
// every season where something changes, and the ones beside it
const seasons=[2013,2015,2016,2017,2019,2020,2021,2022,2023,2025,2026];
for(const y of seasons){
  ev('newCareer')({seed:'po'+y,name:'T',nat:'England',pos:'CM',arch:'random',tier:2,startYear:y});
  const ST=ev('ST');ST.phase='play';ST.me.cl=0;ST.me.age=20;ST.me.role='starter';ev('setupSeason')();
  globalThis.SEEN.length=0;
  while(ST.si<ST.slots.length){ev('runSlot')();ST.pend=null}
  const seen={};for(const[d,k]of globalThis.SEEN)(seen[d]=seen[d]||[]).push(k);
  const list=ST.po.list;for(const p of list)assert.ok(p.k==='none'||p.k==='tie'||p.w!=null,y+' '+p.d+' has no winner');
  const has=n=>list.some(p=>p.d===n&&p.k!=='none');
  assert.equal(has('Ligue 2'),y>=2016&&y!==2019&&y!==2022,y+' France, top');assert.equal(has('Ligue 3'),y>=2016&&![2019,2022,2023].includes(y),y+' France, second');
  // the champions and everyone's size stay right after the summer
  const size=()=>names.map((_,i)=>ST.W.clubs.filter(c=>c.lg===i).length),before=size(),prevTop=n=>ev('table')(by(n)).map(c=>c.id);
  const T={};for(const n of names)T[n]=prevTop(n);
  const w=n=>list.find(p=>p.d===n).w;ev('finishSeason')();ev('promoRel')();
  assert.deepEqual(size(),before,y+' the divisions keep their size');
  const lg=id=>names[ST.W.clubs[id].nl!=null?ST.W.clubs[id].nl:ST.W.clubs[id].lg];
  assert.equal(lg(w('Championship')),'Premier League',y+' play-off winner goes up');
  assert.equal(lg(w('League Two')),'League One');assert.equal(T['League One'].slice(-4).filter(id=>lg(id)==='League Two').length,4,'four go down to League Two');
  assert.equal(T['League Two'].slice(0,3).filter(id=>lg(id)==='League One').length,3);
  const bl=list.find(p=>p.d==='2. Bundesliga');assert.equal(T.Bundesliga.filter(id=>lg(id)!=='Bundesliga').length,bl.w===T['2. Bundesliga'][2]?3:2,y+' Germany');
  assert.equal(seen.Championship[0].startsWith('Eliminator'),y>=2026,y+' six-club play-off');
  assert.deepEqual(seen['League One'],['Semi-finalx2/2','Finalx1/1'],y+' England');
  if(has('Ligue 2'))assert.equal(seen['Ligue 2'].length,y===2016?1:3,y+' French ladder');
  console.log('ok '+y+': '+Object.entries(seen).map(([k,v])=>k+' '+v.length).join(', '));
}
// if my club is in one, I play the matches: they are in my log, and the next one is in the fixtures
{
  ev('newCareer')({seed:'mine',name:'T',nat:'England',pos:'ST',arch:'random',tier:2,startYear:2015});
  const ST=ev('ST');ST.phase='play';ST.me.cl=0;ST.me.age=22;ST.me.role='starter';ev('setupSeason')();
  while(ST.slots[ST.si].t!=='po'){ev('runSlot')();ST.pend=null}
  ST.me.cl=ev('table')(by('Championship'))[2].id;ST.me.role='starter';ST.me.ovr=90;ST.me.trust=90;ST.me.inj=0;ST.me.sus=0;
  ev('poStart')();const next=ev('poFixture')(ST.me.cl);assert.match(next.c,/^Championship play-off · Semi-final · 1st leg$/);assert.equal(next.h,false,'the better placed club is away first');
  while(ST.si<ST.slots.length){ev('runSlot')();ST.pend=null}
  const mine=ST.mineLog.filter(l=>/^Championship play-off/.test(l.c));
  assert.ok(mine.length===2||mine.length===3,'two semi-final legs, and the final if we got there: '+mine.length);assert.ok(mine.some(l=>l.mn>0),'I never played');
  console.log('ok mine: '+mine.map(l=>l.c.split(' · ').slice(1).join(' ')+' '+l.gf+'-'+l.ga+' '+l.mn+"'").join(', '));
}
console.log('PLAYOFFS OK');
