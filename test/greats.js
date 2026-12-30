// The all-time greats reach 93-94 in their peak years, and nobody else is rated any differently for it. Usage: node test/greats.js
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['logos','logos'],['hist','historical'],['euro','euro'],['comps','comps'],['winners','winners'],['managers','managers'],['nations','nations']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const js='const REAL='+JSON.stringify(REAL)+';\n'+fs.readdirSync(path.join(root,'src')).filter(f=>/^([0-4]\d-.*|54-pack|55-migrate|56-bridge)\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const world=(year,lift)=>{
  const e=new Function((lift?js:js.replace('const g=GREATS[n];','const g=null;'))+'\nreturn{GAME,greatOvr,st:()=>ST}')();
  e.GAME.start({name:'x',nat:'England',pos:'ST',side:'R',arch:'Poacher',foot:'Right',ht:182,frame:'Athletic',tier:3,seed:'s',startYear:year});
  return{players:e.st().W.pl.filter(p=>p&&p.cl>=0),great:p=>e.greatOvr(p.n,p.age)};
};
let lifted=0;
for(const year of[2013,2015,2017,2018,2020,2022,2023,2025,2026]){
  const a=world(year,true),b=world(year,false),was=new Map(b.players.map(p=>[p.id,p]));
  for(const p of a.players){
    const g=a.great(p);
    if(g){lifted++;assert.ok(p.ovr>=g&&p.ovr<=95,year+' '+p.n+' '+p.ovr)}
    else assert.equal(p.ovr,was.get(p.id).ovr,year+' '+p.n+' changed');
  }
}
const names=(year)=>world(year,true).players.filter(p=>p.n==='Luis Suárez').map(p=>p.ovr).sort((x,y)=>y-x);
assert.ok(names(2020)[1]<90,'the other Luis Suárez was lifted');
console.log('greats ok,',lifted,'lifts checked');
