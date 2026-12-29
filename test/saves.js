// Old saves still play. test/saves/ holds two careers saved by main at 38a96c2, early in 2019/20 and 2020/21, their player in the national squad.
// Usage: node test/saves.js
const fs=require('fs'),path=require('path'),zlib=require('zlib'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['logos','logos'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const js=fs.readdirSync(path.join(root,'src')).filter(f=>/^([0-4]\d-.*|54-pack|55-migrate|56-bridge)\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const engine=()=>new Function('REAL',js+'\nreturn{G:GAME,st:()=>ST}')(REAL);
const load=text=>{const E=engine();assert.equal(E.G.load(text),true);E.G.view('season');return E};
const old=y=>load(zlib.gunzipSync(fs.readFileSync(path.join(__dirname,'saves','main-'+y+'.json.gz'))).toString());
const tour=st=>st().slots.filter(s=>s.t==='tour');
// to the end of the season, looking at what the app shows at every step. Gives back how many tournament weeks he went through
function season({G,st}){
  const y=st().season;let n=0,most=0;
  for(;n<600&&st().season===y;n++){
    const p=G.view('pending');
    if(p&&p.type==='offers'){const L=p.options.filter(o=>o.canAccept&&o.kind!=='retire');G.act('acc',{v:(L.find(o=>o.kind==='stay')||L[0]).index})}
    else if(p)G.act(p.type==='academy'?'sign':'cont');else if(G.view('season').promotion)G.act('promo');else G.act('next');
    G.view('season');if(st().season===y)most=Math.max(most,st().slots.slice(0,st().si).filter(s=>s.t==='tour').length);
  }
  assert.ok(st().season>y,'the season never ended');return most;
}
// main queued Euro 2020 for the summer of 2020. It was played a year later
{const E=old(2019);assert.equal(E.st().season,2019);assert.equal(tour(E.st).length,0,'2019/20 has no tournament');assert.equal(season(E),0);assert.equal(season(E),7,'and Euro 2021 follows')}
// and queued nothing for the summer of 2021
{const E=old(2020);assert.equal(tour(E.st).length,7,'Euro 2021');assert.equal(season(E),7)}
// the same rule for the winter World Cup, which main did not have, and for the 2026 World Cup, a round longer than main's
for(const[start,was,now,week]of[[2022,0,7,14],[2025,7,8,47]]){
  const E=engine();E.G.start({name:'Old',nat:'England',pos:'ST',tier:3,seed:'old'+start,startYear:start});while(E.st().phase==='youth')E.G.act(E.G.view('pending')?'sign':'yr');
  const s=E.st();s.slots=s.slots.filter(x=>x.t!=='tour').concat(s.slots.filter(x=>x.t==='tour').slice(0,was));
  const H=load(E.G.save()),T=tour(H.st);assert.equal(H.st().season,start);assert.equal(T.length,now,start+': rounds');assert.equal(T[0].w,week);
}
console.log('SAVES OK');
