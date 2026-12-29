// The clubs from other countries in the European competitions: real places and squads by season, on their own after the last real one, and apart from
// leagues, transfers and offers. Loads the engine files with no DOM, like bridge.js. Usage: node test/euro.js
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['logos','logos'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const js='const REAL='+JSON.stringify(REAL)+';\n'+fs.readdirSync(path.join(root,'src')).filter(f=>/^([0-4]\d-.*|54-pack|55-migrate|56-bridge)\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
const engine=()=>new Function(js+'\nreturn{G:GAME,st:()=>ST,ev:s=>eval(s)}')();
const mean=a=>a.reduce((x,y)=>x+y,0)/a.length;
// a world with nobody in it but the clubs: summer after summer, no matches
function world(seed,startYear){const E=engine();E.ev(`newCareer({name:'A',pos:'ST',nat:'England',seed:'${seed}',startYear:${startYear}});ST.me.cl=0;setupSeason()`);return E}
const summer=E=>E.ev('ST.prev=LGN.map((_,i)=>table(i).map(c=>c.id));promoRel();ST.season++;rollWorld();setupSeason()');
const field=E=>E.ev('euroField(Object.fromEntries(LGN.filter(l=>l.tier===1).map(l=>[l.country,table(LGN.indexOf(l)).map(c=>c.id)])))');

const T={
  'every country has its real number of places, and the rest go to clubs we added'(){
    const E=world('places',2013),CO=E.ev('CO');
    for(let y=2013;y<=2028;y++){
      if(y>2013)summer(E);
      const F=field(E),P=E.ev(`euPlaces(${y})`),all=Object.values(F).flat();assert.equal(new Set(all).size,all.length,y+': a club is in two competitions');
      assert.deepEqual(Object.keys(F).sort(),y<2021?['ucl','uel']:['ucl','uecl','uel'],'the Conference League starts in 2021');
      assert.equal(all.length,y<2021?80:y<2024?96:108);
      for(const k in F){
        assert.equal(F[k].length,P[k].size);
        const n={};for(const id of F[k]){const c=E.ev(`LGN[club(${id}).lg].country`);n[c]=(n[c]||0)+1}
        for(const c of CO)assert.equal(n[c]||0,P[k][c]||0,`${y} ${k}: ${c}`);
        for(const c in P[k])if(c!=='size')assert.ok(n[c]>=P[k][c],`${y} ${k}: ${c} has ${n[c]} of ${P[k][c]}`);
      }
      const eng=E.ev('table(0).map(c=>c.id)');assert.deepEqual(['ucl','uel','uecl'].flatMap(k=>F[k]?F[k].filter(id=>id<1000&&E.ev(`club(${id}).lg`)===0):[]),eng.slice(0,['ucl','uel','uecl'].reduce((t,k)=>t+(P[k]&&P[k].England||0),0)),y+': the best clubs are in the best competition');
      if(y>=2022)assert.ok(!all.some(id=>E.ev(`club(${id}).lg`)==='Russia'),y+': Russian clubs are banned');
    }
    assert.equal(E.ev('euPlaces(2030).ucl.England'),5);
  },
  'real squads and managers until 2025/26, each man at one club, then the clubs carry on at their level'(){
    const E=world('squads',2013);let was;
    for(let y=2013;y<=2036;y++){
      if(y>2013)summer(E);
      const X=E.ev('xClubs()'),pl=E.st().W.pl,D=REAL.euro.seasons[y];
      for(const c of X){assert.ok(c.sq.length>=18&&c.sq.length<=32,`${y} ${c.name}: ${c.sq.length}`);const n={};for(const id of c.sq){assert.equal(pl[id].cl,c.id);n[pl[id].pos]=1}assert.equal(Object.keys(n).length,8,`${y} ${c.name} lacks a position`)}
      if(D){
        assert.equal(X.length,Object.keys(D).length);for(const c of X)assert.equal(c.mgr,D[c.id-1000][1]);
        const at={};for(const c of E.st().W.clubs.concat(X))for(const id of c.sq)if(!pl[id].fk)(at[pl[id].n]=at[pl[id].n]||new Set()).add(c.id);
        for(const c of X)for(const id of c.sq)if(!pl[id].fk)assert.equal(at[pl[id].n].size,1,`${y}: ${pl[id].n} is at ${[...at[pl[id].n]].map(i=>E.ev(`club(${i}).name`))}`);
      }
      const l=mean(E.ev('xClubs().map(xLevel)'));if(y===2025)was=l;if(y>2025)assert.ok(Math.abs(l-was)<3,`${y}: the level went from ${was} to ${l}`);
    }
  },
  'the 2026 start has them too, without anyone who is at a club of ours'(){
    const E=world('now',2026),pl=E.st().W.pl,ours=new Set(E.st().W.clubs.flatMap(c=>c.sq.map(id=>pl[id]).filter(p=>!p.fk).map(p=>p.n)));
    const X=E.ev('xClubs()');assert.ok(X.length>=70);const real=X.flatMap(c=>c.sq.map(id=>pl[id])).filter(p=>!p.fk);assert.ok(real.length>1200);
    for(const p of real)assert.ok(!ours.has(p.n),p.n+' is at two clubs');
  },
  'they never make an offer, sell or buy, and have a page of their own'(){
    const{G,st,ev}=engine();G.start({name:'Test',nat:'Portugal',pos:'ST',tier:3,seed:'offer',startYear:2013});let offers=0;
    while(offers<8){
      const p=G.view('pending');
      if(p&&p.type==='offers'){offers++;for(const o of st().pend.opts)if(o.c!=null)assert.ok(o.c<1000);G.act('acc',{v:p.options.find(o=>o.canAccept).index})}
      else if(p)G.act(p.type==='academy'?'sign':'cont');else if(G.view('season').promotion)G.act('promo');else G.act(G.view('season').phase==='youth'?'yr':'ssn');
      if(offers===3){for(const c of ev('xClubs()').slice(0,12)){const v=G.view('club',{id:c.id});assert.ok(v.squad.length>17&&v.facts[0].value);const m=G.view('player',{id:v.squad[0].id});assert.equal(m.club.id,c.id)}assert.ok(G.view('search',{q:'benfica'}).clubs[0].id>=1000)}
    }
    for(const c of st().W.clubs)for(const id of c.sq)assert.equal(st().W.pl[id].cl,c.id);
  },
  'a save from before them loads, and gets them with its next season'(){
    const{G,st,ev}=engine();G.start({name:'Test',nat:'England',pos:'ST',tier:3,seed:'old',startYear:2026});
    while(G.view('season').phase==='youth'){if(G.view('pending'))G.act('sign');else G.act('yr')}G.act('cont');
    const s=st();const gone=new Set(ev('xClubs()').flatMap(c=>c.sq));for(const id of gone){s.W.pl[id].cl=-1}delete s.X;s.season=2031;   // as such a save would be, five years on
    ev('readyX()');assert.equal(ev('xClubs()').length,76);assert.ok(ev('xClubs().every(c=>c.sq.every(id=>ST.W.pl[id].fk))'));assert.ok(mean(ev('xClubs().map(xLevel)'))>57);
  },
};
for(const n in T){T[n]();console.log('ok  '+n)}console.log('EURO OK');
