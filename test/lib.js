// the engine as the app runs it, for the tests of single features: world(year) starts a career and play() takes the plainest choice until told to stop
const fs=require('fs'),path=require('path'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['logos','logos'],['hist','historical'],['euro','euro'],['comps','comps'],['winners','winners'],['managers','managers'],['nations','nations'],['boards','boards']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const js='const REAL='+JSON.stringify(REAL)+';\n'+fs.readdirSync(path.join(root,'src')).filter(f=>/^([0-4]\d-.*|54-pack|55-migrate|56-bridge)\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const engine=()=>new Function(js+'\nreturn{GAME,st:()=>ST,run:c=>eval(c),unpack:unpackSave,pack:packSave}')();
function world(o={}){
  const e=engine();e.GAME.start(Object.assign({name:'Test Kid',nat:'England',pos:'ST',side:'R',arch:'Poacher',foot:'Right',ht:182,frame:'Athletic',tier:3,seed:'demo'},o));
  return e;
}
// one step of a career: the plainest answer to whatever waits, else on to the next decision
function step({GAME}){
  const n=GAME.view('season');if(n.promotion)return GAME.act('promo');
  if(!n.pending)return GAME.act(n.phase==='youth'?'yr':'ssn');
  const c=GAME.view('pending');if(c.type==='academy')return GAME.act('sign');if(c.type!=='offers')return GAME.act('cont');
  const open=c.options.filter(o=>o.canAccept),p=open.find(o=>['stay','keep','return'].includes(o.kind))||open[0];return GAME.act('acc',{v:p.index});
}
function play(e,until){for(let i=0;i<600;i++){const n=e.GAME.view('season');if(until(n,e))return n;if(n.phase==='retired')return n;step(e)}throw new Error('never got there')}
module.exports={engine,world,play,step,root};
