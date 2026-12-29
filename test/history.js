// Plays careers that start in 2013, among the real squads of each season. Usage: node test/history.js [careers]
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const code=fs.readdirSync(path.join(root,'src')).filter(f=>/^[0-4]\d-.*\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const E=new Function('REAL',code+'\nreturn{REAL,newCareer,youthYear,pickAcademy,step,closePend,applyOffer,club,getST:()=>ST}')(REAL),N=+process.argv[2]||2;
const elite=ST=>ST.W.pl.filter(p=>p&&p.cl>=0).sort((a,b)=>b.ovr-a.ovr).slice(0,300).map(p=>[p,p.ovr,p.n]);

let news=0;
for(const startYear of[2013,2026])for(let i=0;i<N;i++){
  E.newCareer({seed:'hist'+i,name:'Test',nat:'England',pos:'CM',arch:'box',tier:3,startYear});
  const ST=E.getST(),falls=[],told=new Set();let top=null,season=0;
  while(falls.length<6){
    if(ST.phase==='youth'){if(ST.pend)E.pickAcademy(0);else E.youthYear();continue}
    if(ST.season!==season&&ST.phase==='play'){
      season=ST.season;top=elite(ST);
      const at=n=>ST.W.clubs.filter(c=>c.sq.some(id=>ST.W.pl[id].n===n)).map(c=>c.name);
      // what the inbox says about this summer is still so
      for(const m of ST.inbox){
        const t=m.title,x=/^(Departure|New signing): (.+)$/.exec(t);if(!x||told.has(m))continue;told.add(m);news++;
        const mine=at(x[2]).includes(E.club(ST.me.cl).name);assert.equal(mine,x[1]==='New signing',`${season}: "${t}", but he is at ${at(x[2])}`);
      }
      const real=E.REAL.hist[season];
      if(real){   // a real player is at one club, and nobody plays years before his time
        const seen={};for(const c of ST.W.clubs)for(const id of c.sq){const p=ST.W.pl[id];if(!p.fk)(seen[p.n]=seen[p.n]||[]).push(c)}
        for(const n of new Set(Object.values(real).flatMap(c=>c.p.map(p=>p[0]))))if(seen[n])assert.ok(seen[n].every(c=>real[c.id]),`${season}: ${n} is at ${seen[n].map(c=>c.name)}`);
        for(const c of ST.W.clubs)if(!real[c.id])for(const p of E.REAL.clubs[c.id].players)if(p[3]>season-15)assert.ok(!(seen[p[0]]||[]).includes(c),`${season}: ${p[0]}, born ${p[3]}, is at ${c.name}`);
      }
    }
    if(ST.pend){
      if(ST.pend.t==='season'){const o=ST.pend.opts;E.applyOffer(Math.max(0,o.findIndex(x=>x.k==='keep'||x.k==='stay'||x.k==='return')));continue}
      if(ST.pend.n===2&&top){falls.push(top.filter(([p,was])=>p.cl>=0&&was-p.ovr>=3).length);top=null}
      E.closePend();continue;
    }
    E.step();
  }
  console.log(`${startYear} start, career ${i}: of the 300 best, how many had lost 3 or more by mid-season, years 1 to 6: ${falls.join(', ')}`);
  if(startYear===2013)assert.ok(falls.every(n=>n<5),'too many of the best fall in a season');
}
assert.ok(news,'no move at his own club was announced');
console.log(news+' moves at his own club announced, all still true. HISTORY OK');
