// Realism check. Simulates careers with a passive player and compares the world with real football.
// Usage: node test/realism.js [careers=4] [seasons=12] [seedPrefix=real]    Exits 1 if any check fails. About 1.5 s per season.
const fs=require('fs'),path=require('path'),dir=path.join(__dirname,'../src'),data=f=>path.join(__dirname,'../data',f);
const code=fs.readdirSync(dir).filter(f=>/^[0-4]\d-.*\.js$/.test(f)).sort().map(f=>fs.readFileSync(path.join(dir,f),'utf8')).join('\n');
const REAL=JSON.parse(fs.readFileSync(data('world.json'),'utf8'));
for(const k of['rating','wages','euro'])if(fs.existsSync(data(k+'.json')))REAL[k]=JSON.parse(fs.readFileSync(data(k+'.json'),'utf8'));
const E=new Function('REAL',code+'\nconst _o=t=>{try{return eval(t)}catch(e){return null}};return{newCareer,youthYear,pickAcademy,step,closePend,applyOffer,ARCH,race,table,club,LGN,strength,byPos,SLOTS,odds:_o("bdoOdds"),pair:_o("flankPair"),rival:_o("isRival"),getST:()=>ST}')(REAL);
const N=+process.argv[2]||4,Y=+process.argv[3]||12,PRE=process.argv[4]||'real';
const mean=a=>a.length?a.reduce((x,y)=>x+y,0)/a.length:0,S={};
const add=(k,v)=>(S[k]=S[k]||[]).push(v);
const quality=c=>{const bp=E.byPos(c),u={},xi=[];for(const pos of E.SLOTS){const k=u[pos]=u[pos]||0;u[pos]++;const p=(bp[pos]||[])[k];if(p)xi.push({p,pos})}const s=E.strength(xi);return(s.o+s.d)/2+((c.ea||0)+(c.ed||0))/2/.034};
const t0=Date.now();
for(let i=0;i<N;i++){
  E.newCareer({seed:PRE+i,name:'Test Keeper',nat:'England',pos:'GK',arch:Object.keys(E.ARCH.GK)[0],tier:0});
  const ST=E.getST();let y=0,q=null,lead=null,last=new Map();
  while(y<Y&&ST.phase!=='retired'){
    if(ST.phase==='youth'){if(ST.pend)E.pickAcademy(0);else E.youthYear();continue}
    if(!q){q={};for(const c of ST.W.clubs)if(c.lg<5)q[c.id]=quality(c)}
    if(!ST.pend){E.step();continue}
    if(ST.pend.t!=='season'){
      if(ST.pend.t==='block'){const r=E.race();if(ST.pend.n===1){lead=r[0].n;add('earlyGK',r.slice(0,5).filter(x=>x.pos==='GK').length)}
        if(ST.pend.n===1&&E.odds)add('earlyShare',E.odds(r,10)[0]*100)}
      E.closePend();continue}
    y++;const late=y>=5;
    for(let lg=0;lg<5;lg++){const t=E.table(lg),s=E.LGN[lg].s,rk=t.map(c=>c.id).sort((a,b)=>q[b]-q[a]),ids=new Set(rk),ps=ST.W.pl.filter(p=>p&&p.cl>=0&&ids.has(p.cl));
      add('champ '+s,t[0].t.p);if(late)add('champ late '+s,t[0].t.p);add('last '+s,t[t.length-1].t.p);
      add('surprise '+s,t.slice(0,4).filter(c=>rk.indexOf(c.id)>=12).length);
      add('scorer '+s,Math.max(...ps.map(p=>p.g)));add('assists '+s,Math.max(...ps.map(p=>p.a)));add('goals '+s,t.reduce((a,c)=>a+c.t.gf,0)/(t.length*(t.length-1)))}
    const b=ST.pend.bdo;add('bdoClub',Math.max(...b.map(x=>b.filter(y=>y.c===x.c).length)));add('bdoAttack',['ST','W','AM'].includes(b[0].pos)?100:0);if(lead)add('earlyInTop10',b.some(x=>x.n===lead)?100:0);
    const from=new Map();for(const p of ST.W.pl)if(p&&p.cl>=0)from.set(p,[p.cl,p.n]);
    E.applyOffer(Math.max(0,ST.pend.opts.findIndex(o=>['keep','stay','return'].includes(o.k))));q=null;
    let mv=0,vet=0,home=0,top=0,riv=0,again=0;
    for(const p of ST.W.pl){const f=from.get(p);if(!f||p.n!==f[1]||p.cl<0||p.cl===f[0])continue;const a=E.club(f[0]),c=E.club(p.cl);
      if(a.lg>=5&&c.lg>=5)continue;mv++;if(p.age>=30)vet++;if(E.rival&&E.rival(a,c))riv++;
      if(a.lg<5&&c.lg<5){top++;if(E.LGN[a.lg].country===E.LGN[c.lg].country)home++}
      const l=last.get(p);if(l&&l[1]===p.n&&ST.season-l[0]<2)again++;last.set(p,[ST.season,p.n])}
    add('moves',mv);add('vet',100*vet/mv);add('home',100*home/Math.max(1,top));add('rival',riv);add('again',again);
    if(late){const a=ST.W.pl.filter(p=>p&&p.cl>=0&&E.club(p.cl).lg<5);add('young',100*a.filter(p=>p.age<25).length/a.length)}
    let same=0;for(const c of ST.W.clubs)if(c.lg<5)for(const k of['FB','W']){const L=E.byPos(c)[k],z=E.pair?E.pair(L):L;if(z[0]&&z[1]&&z[0].sd===z[1].sd)same++}add('sameSide',100*same/192);
  }
}
// [key, what it is, low, high]
const C=[['champ PL','PL champions, points',80,92],['champ late PL','PL champions from season 5 on',79,92],['champ LL','La Liga champions',86,96],['champ BL','Bundesliga champions',79,90],['champ SA','Serie A champions',79,90],['champ F1','Ligue 1 champions',71,84],
['last PL','PL bottom club, points',20,31],['surprise PL','PL top-four sides outside the 12 strongest, per season',0,.2],['surprise LL','La Liga, same',0,.12],
['goals PL','PL goals a game',2.65,3],['goals LL','La Liga goals a game',2.5,2.9],['goals BL','Bundesliga goals a game',3,3.35],['goals SA','Serie A goals a game',2.4,2.8],['goals F1','Ligue 1 goals a game',2.65,3],
['scorer PL','PL top scorer',21,30],['assists PL','PL top assists',10,16],
['bdoClub','Most players from one club in the Ballon d\'Or top ten',2,4.5],
['earlyGK','Goalkeepers in the early Ballon d\'Or top five',0,.3],['earlyShare','Early leader, % chance',0,30],['earlyInTop10','Early leader still in the final top ten, %',45,100],['bdoAttack','Winners who are forwards or attacking midfielders, %',80,100],
['vet','Moves by players 30 and over, %',0,42],['home','Moves between top-five clubs inside one country, %',38,65],['young','Top-five players under 25, from season 5 on, %',40,62],['rival','Moves between direct rivals, per summer',0,1],['again','Players moving twice inside two summers, per summer',0,1],['sameSide','Line-ups with two left or two right wingers/full-backs, %',0,10]];
let bad=0;console.log(`${N} careers x ${Y} seasons, ${((Date.now()-t0)/N/Y/1000).toFixed(1)} s a season`);
for(const[k,l,lo,hi]of C){const v=S[k]?mean(S[k]):null,ok=v!=null&&v>=lo&&v<=hi;if(!ok)bad++;console.log((ok?'PASS ':'FAIL ')+l.padEnd(62)+(v==null?'n/a':v.toFixed(2)).padStart(7)+`   want ${lo} to ${hi}`)}
console.log(bad?bad+' checks failed':'All checks passed');process.exit(bad?1:0);
