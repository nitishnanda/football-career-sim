/* The clubs from other countries that fill the European competitions (data/euro.json, scripts/build_euro.py). They have a squad and a manager but no
   league, and they buy and sell with nobody. They live in ST.X={s: the season they are ready for, clubs}, apart from ST.W.clubs, so everything about
   leagues, transfers, wages and offers goes past them; club(id) finds them from 1000 up. Their players are in ST.W.pl like everyone's.
   In a season with real squads only the clubs the data has that season exist. After the last one those carry on, ageing and replacing like the others. */
const EUD=REAL.euro||{clubs:[],players:[],seasons:{},places:{}},XID=1000,isX=id=>id>=XID;
const XCO=[...new Set(EUD.clubs.map(c=>c[1]))],XLAST=Math.max(0,...Object.keys(EUD.seasons).map(Number));
// a country's entry sits beside the divisions under its name, not its number, so nothing that goes through the divisions meets it
for(const n of XCO)LGN[n]={n,s:n,nat:n,country:n,tier:1,cup:null,md:0,eu:1};
if(REAL.logos)for(const[n,,id]of EUD.clubs)if(id)REAL.logos[n]=id;
const xClubs=()=>ST.X?ST.X.clubs.filter(Boolean):[];
// made-up names for these countries, from their real players: first name and surname of two different men
{const by={};for(const[n,,,nat]of EUD.players){const w=n.split(' ');if(XCO.includes(nat)&&w.length===2&&!/\./.test(n)){const x=by[nat]=by[nat]||[[],[]];x[0].push(w[0]);x[1].push(w[1])}}Object.assign(POOLS,by)}

// who is at which club in the European data that season: [name, position, born, nationality, value, minutes]
const xSquad=e=>{const o=[];for(let i=0;i<e[2].length;i+=3)o.push([...EUD.players[e[2][i]],e[2][i+1],e[2][i+2]]);return o};
let _XN={};
const xNames=y=>_XN[y]||(_XN[y]=new Set(Object.values(EUD.seasons[y]||{}).flatMap(e=>xSquad(e).map(p=>p[0]))));
let _TN=null;
const todayNames=()=>_TN||(_TN=new Set(REAL.clubs.flatMap(c=>c.players.map(p=>norm0(p[0].replace(/\s*\(.*\)$/,''))))));

function xLevel(c){const bp=byPos(c),used={};let t=0;for(const pos of SLOTS){const k=used[pos]=used[pos]||0;used[pos]++;t+=((bp[pos]||[])[k]||{ovr:c.base-6}).ovr}return t/11}
function xEmpty(c){for(const id of c.sq){ST.W.pl[id].cl=-1;ST.W.free.push(id)}c.sq=[];c._bp=null}
// real squads for the season, or, for a save that is already past them, clubs of the same level with made-up players
function buildX(y){
  const S=EUD.seasons[y],real=ST.season-y<=1,old=ST.X?ST.X.clubs:[],X=[];for(const c of old)if(c)xEmpty(c);
  for(const i in S){
    const[n,country]=EUD.clubs[i],e=S[i],g=R(ST.seed+'|L|euro|'+ST.season+'|'+i),L=xSquad(e).filter(p=>ST.season===y||!todayNames().has(norm0(p[0])));
    const c=X[i]={id:XID+ +i,lg:country,name:n,gd:e[0],mgr:e[1],base:realBase(xSquad(e),y),b0:0,sq:[],t:{p:0,w:0,d:0,l:0,gf:0,ga:0},ea:0,ed:0};ST.X={s:ST.season,clubs:X};
    if(real)addReal(g,c,L.map(([a,pos,by,nat,v,mn])=>[a,'',pos,by,nat,0,0,v,mn,0,null,null,null,0]));
    else{for(const[pos,k]of SQ)for(let r=0;r<k-(k>2?1:0);r++)addPlayer(g,c,pos,Math.round(c.base-(r<NSL[pos]?0:4)+g.norm(0,3)),g.int(19,32));c.mgr=genMgr(c)}
    fillSquad(g,c);c.base=c.b0=xLevel(c);
  }
}
// a summer without real squads: everyone a year older, some new faces, now and then a new manager
function rollX(){
  for(const c of xClubs()){
    const g=R(ST.seed+'|L|euro|'+ST.season+'|'+c.id);ageClub(g,c);trimSquad(g,c);
    // nobody sells to these clubs in the window, so a first choice below their level is replaced here
    const bp=byPos(c);for(const pos in NSL)for(let i=0;i<NSL[pos];i++){const p=(bp[pos]||[])[i];if((!p||p.ovr<c.base-3)&&g.chance(.6))addPlayer(g,c,pos,Math.round(c.base+g.norm(0,2)),g.int(20,28))}
    while(c.sq.length>26){const p=c.sq.map(id=>ST.W.pl[id]).filter(p=>p.pos!=='GK').sort((a,b)=>a.ovr-a.age*.3-(b.ovr-b.age*.3))[0];p.cl=-1;ST.W.free.push(p.id);c.sq=c.sq.filter(x=>x!==p.id);c._bp=null}
    fillSquad(g,c);if(g.chance(.2))c.mgr=genMgr(c);
  }
  ST.X.s=ST.season;
}
// called before the draw. The seasons they are ready for are always one apart, except in a save from before these clubs
function readyX(){
  if(!EUD.clubs.length||ST.X&&ST.X.s===ST.season)return;
  if(EUD.seasons[ST.season])buildX(ST.season);else if(ST.X)rollX();else buildX(XLAST);
}

/* ---------- who plays in Europe ---------- */
// places by country. After the last known season it keeps that season's, without the sixth English place in the Champions League, which was for winning the Europa League
function euPlaces(y){const P=EUD.places[Math.min(y,XLAST)];if(y<=XLAST)return P;const o=JSON.parse(JSON.stringify(P));o.ucl.England=Math.min(5,o.ucl.England);return o}
// what a finishing place in a top division is worth next season, first place being 0: the competition's key, or null
const euNext=lg=>{const P=euPlaces(ST.season+1);return Object.keys(EUN).map(k=>[k,P&&P[k]&&P[k][LGN[lg].country]||0])};
// {club: the competition} for the clubs of one country. L: its top division, best first. A cup winner who has not got further up takes one of the places, the next clubs of the league the others
function euTake(L,places,won){
  const out=new Map();
  for(const[k,x]of places){let n=x;for(const[id,w]of k==='ucl'?[]:won||[])if(n&&!out.has(id)&&(w===k||w==='uel')){out.set(id,k);n--}for(const id of L)if(n&&!out.has(id)){out.set(id,k);n--}}
  return out;
}
// what each club has as the table stands, with the cups that are over
const euClaims=lg=>euTake(table(lg).map(c=>c.id),euNext(lg),cupPlaces(ST.cups,ST.season)[LGN[lg].country]);
/* big: {country: its clubs, best first, from last season's table}, won: cupPlaces() of last season. A country takes its real number of places, the best clubs in the Champions League.
   What is left belonged to countries that are not in the game, and goes to the best clubs of the added countries that have not got in. */
function euroField(big,won={}){
  const P=euPlaces(ST.season),g=R(ST.seed+'|L|euplaces|'+ST.season),X=xClubs().map(c=>({id:c.id,lg:c.lg,s:c.base+g.norm(0,1.2)})).sort((a,b)=>b.s-a.s),line={},out={};
  for(const n in big)line[n]=big[n].slice();for(const n of XCO)line[n]=X.filter(x=>x.lg===n).map(x=>x.id);
  const K=['ucl','uel','uecl'].filter(k=>P[k]);   // the best clubs first
  for(const k of K)out[k]=[];for(const n of CO.concat(XCO))for(const[id,k]of euTake(line[n]||[],K.map(k=>[k,P[k][n]||0]),won[n]))out[k].push(id);
  // whoever won the Conference League plays in the Europa League, wherever he finished in his own league
  const cl=ST.eu&&ST.eu.uecl&&ST.eu.uecl.win;if(cl!=null&&club(cl)&&!out.ucl.includes(cl)&&!out.uel.includes(cl)){out.uel.push(cl);if(out.uecl)out.uecl=out.uecl.filter(id=>id!==cl)}
  // up to six of a country in one competition, the most there has been, and more only when no other club is left: the draw has to keep them apart
  const used=new Set(Object.values(out).flat()),rest=X.filter(x=>!used.has(x.id)),fill=new Set(),nat=id=>club(id).lg,many=(k,n)=>out[k].filter(id=>nat(id)===n).length;
  for(const k of K)for(let most=6;out[k].length<P[k].size&&rest.length;){const i=rest.findIndex(x=>many(k,x.lg)<most);if(i<0)most++;else{const{id}=rest.splice(i,1)[0];out[k].push(id);fill.add(id)}}
  // groups keep a country apart, so none may have more clubs in a competition than it has groups. A club that only filled a gap changes competition with one of another country
  const max=k=>euFormat(k,ST.season).grp?P[k].size/4:Infinity;
  for(const k of K)for(const a of out[k].filter(id=>fill.has(id)).reverse()){
    if(many(k,nat(a))<=max(k))continue;
    for(const j of K){
      const i=out[j].findLastIndex(b=>fill.has(b)&&nat(b)!==nat(a)&&many(j,nat(a))<max(j)&&many(k,nat(b))<max(k));
      if(j!==k&&i>=0){out[k][out[k].indexOf(a)]=out[j][i];out[j][i]=a;break}
    }
  }
  return out;
}
