// The U18 team: his league, the lasting squads, the matches he is not picked for, and a season that started before all of this.
// Loads the engine files with no DOM, like bridge.js. Usage: node test/u18.js
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['logos','logos'],['hist','historical'],['euro','euro'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
const js='const REAL='+JSON.stringify(REAL)+';\n'+fs.readdirSync(path.join(root,'src')).filter(f=>/^([0-4]\d-.*|54-pack|55-migrate|56-bridge)\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
// clubs are shown by their everyday names (src/56-bridge.js)
const EVERYDAY=new Function('return '+/const EVERYDAY=(\{[^}]*\})/.exec(rd('src/56-bridge.js'))[1])(),shown=t=>Object.entries(EVERYDAY).reduce((x,[k,v])=>x.split(k).join(v),t);
const engine=()=>new Function(js+'\nreturn{G:GAME,st:()=>ST,LGN,SLOTS,club,u18Rounds,u18Squad,u18Side,u18Table,u18Clubs,pickXI,R,unpackSave}')();

// a boy at the academy of the club `at` picks, who stays in the U18s until he is 20
function boy(seed,at,o){
  const E=engine(),{G}=E;G.start(Object.assign({name:'Test Boy',nat:'England',pos:'ST',tier:2,seed},o));
  while(G.view('season').phase==='youth'){const me=E.st().me;me.brk={d:20,r:22,s:24};if(G.view('pending'))G.act('sign');else{if(me.age===14&&at)me.cl=at(E);G.act('yr')}}
  G.act('cont');return E;
}
const top=(country,i)=>E=>E.st().W.clubs.filter(c=>E.LGN[c.lg].country===country&&E.LGN[c.lg].tier===1)[i].id;
const rows=E=>E.G.view('season').recent.filter(r=>r.comp.startsWith('U18 '));
const stay=E=>{const p=E.G.view('pending');E.G.act('acc',{v:(p.options.find(o=>['stay','keep','return'].includes(o.kind))||p.options.find(o=>o.canAccept)).index})};

// these two follow a boy who stays in the U18s, so his club is made far too strong for him to be promoted on merit
const keepYouth=E=>{E.club(E.st().me.cl).base=99};
const T={
  'every division has a U18 season in which each pair meets once, home and away in turn'(){
    const E=boy('fix');
    E.LGN.forEach((l,lg)=>{
      const n=E.u18Clubs(lg).length,rs=E.u18Rounds(lg),met=new Set(),home={};assert.equal(rs.length,n-1,l.n);
      for(const ms of rs){assert.equal(new Set(ms.flat()).size,n,l.n+': a club plays twice');for(const[h,a]of ms){met.add([h,a].sort().join('-'));home[h]=(home[h]||0)+1}}
      assert.equal(met.size,n*(n-1)/2,l.n);for(const c of E.u18Clubs(lg))assert.ok(Math.abs((home[c.id]||0)-(n-1)/2)<=2,l.n+': '+c.name+' '+home[c.id]+' home games of '+(n-1));
    });
  },
  'his season is the league\'s: its clubs, its length, and his real results in the table'(){
    let missed=0;
    for(const[seed,at,games]of[['a',top('England',0),19],['b',top('Germany',3),17],['c',top('France',5),17],['d',top('Spain',9),19],['e',E=>E.st().W.clubs.find(c=>E.LGN[c.lg].n==='Championship').id,23]]){
      const E=boy(seed,at),{G}=E,me=E.st().me,mine=E.club(me.cl),seen=[],t={w:0,d:0,l:0,gf:0,ga:0,p:0};
      const plan=G.view('team').fixtures;assert.equal(plan.length,games);assert.ok(plan.some(f=>f.home)&&plan.some(f=>!f.home));
      while(!G.view('pending')){
        const next=G.view('season').next;G.act('next');const s=G.view('season'),l=s.last;if(!l||seen.includes(l.report))continue;seen.push(l.report);if(!/ U18$/.test(l.home))continue;
        assert.deepEqual([next.home?l.home:l.away,next.home?l.away:l.home],[shown(mine.name)+' U18',next.opp]);
        const[gf,ga]=next.home?[l.hg,l.ag]:[l.ag,l.hg];t.gf+=gf;t.ga+=ga;if(gf>ga){t.w++;t.p+=3}else if(gf<ga)t.l++;else{t.d++;t.p++}
        if(!l.minutes&&!l.you.startsWith('You missed it')){missed++;assert.equal(l.you,'You were not in the squad');assert.equal(s.recent[0].note,'U18 League · not in the squad')}
        const row=G.view('league').table.find(x=>x.me);assert.deepEqual([row.w,row.d,row.l,row.gd,row.pts],[t.w,t.d,t.l,t.gf-t.ga,t.p],seed);assert.deepEqual(E.u18Table(mine.lg).find(x=>x.id===mine.id).t,t);
        const team=new Set(E.u18Clubs(mine.lg).map(c=>shown(c.name)+' U18'));assert.ok(team.has(l.home)&&team.has(l.away));
      }
      assert.equal(t.w+t.d+t.l,games,seed+' plays '+(t.w+t.d+t.l));for(const x of G.view('league').table)assert.equal(x.p,games,x.club);
    }
    console.log('     not in the squad '+missed+' times in 5 seasons');assert.ok(missed>0);
  },
  'the squad lasts, and its numbers are those of the matches'(){
    const E=boy('sq',top('England',2)),{G}=E,who=v=>v.squad.filter(p=>!p.me).map(p=>[p.name,p.pos,p.age,p.ovr].join()).sort(),first=who(G.view('team')),me=E.st().me;assert.equal(first.length,20);
    const goals={},apps={};let n=0,last=null;
    while(!G.view('pending')){
      G.act(n++%5?'next':'blk');const save=G.save();if(n===3){const H=engine().G;assert.equal(H.load(save),true);const a=G.view('team'),b=H.view('team');for(const v of[a,b])for(const p of v.squad.concat(v.spot.men))p.avg=null;assert.deepEqual(b,a);H.act('next');G.act('next');assert.deepEqual(H.view('season').last,G.view('season').last)}
      assert.deepEqual(who(G.view('team')),first,'the squad changed');
    }
    const v=G.view('team'),sum=k=>v.squad.reduce((s,p)=>s+p[k],0),stat=l=>+v.stats.find(x=>x.label===l).value;
    assert.equal(sum('goals'),stat('Goals scored'));assert.ok(sum('assists')>stat('Goals scored')*.5&&sum('assists')<=stat('Goals scored'));
    assert.ok(sum('apps')>=19*11&&v.squad.every(p=>p.apps<=19));assert.ok(v.squad.filter(p=>p.apps).every(p=>p.avg>4&&p.avg<9));assert.ok(v.squad.some(p=>!p.me&&p.did));
    assert.equal(stat('Won')+stat('Drawn')+stat('Lost'),19);assert.equal(v.fixtures.filter(f=>f.gf!==null).length,19);
    // a year on, the boys who were 16 or 17 are still there, a year older, and the rest have left
    const old=new Map(v.squad.filter(p=>!p.me).map(p=>[p.name+p.pos,p]));keepYouth(E);stay(E);G.act('cont');assert.equal(G.view('season').player.role,'Youth team');assert.equal(E.st().me.cl,me.cl);
    const now=G.view('team').squad.filter(p=>!p.me),still=now.filter(p=>old.has(p.name+p.pos));for(const p of still)assert.equal(p.age,old.get(p.name+p.pos).age+1);
    assert.equal(still.length,[...old.values()].filter(p=>p.age<18).length);assert.ok(now.filter(p=>!old.has(p.name+p.pos)).every(p=>p.age===16&&!p.apps));
  },
  'the leaders of the league are players of its teams, and he is one of them'(){
    const E=boy('lead',top('England',4),{tier:3}),{G}=E;G.act('ssn');const l=G.view('league'),me=E.st().me,names=new Map();
    assert.equal(l.name,'U18 Premier League');assert.equal(l.id,1000+E.club(me.cl).lg);
    for(const c of E.u18Clubs(E.club(me.cl).lg))names.set(c.name,E.u18Squad(c.id).map(p=>p.n));
    for(const k of['goals','assists']){assert.ok(l.leaders[k].length>10&&l.leaders[k].length<=30);for(const x of l.leaders[k])if(!x.me)assert.ok(names.get(x.club).includes(x.name),x.name+' of '+x.club)}
    const mine=l.leaders.goals.find(x=>x.me);if(mine)assert.equal(mine.value,me.ss.yth.g);assert.ok(me.ss.yth.g<l.leaders.goals.at(-1).value||mine,'he is missing from the list');
    console.log('     top scorers '+l.leaders.goals.slice(0,3).map(x=>x.name+' '+x.value).join(', '));assert.ok(l.leaders.goals[0].value<45&&l.leaders.goals[0].value>9);
    // the men he plays against are in it too: their names come from the same squads
    for(const h of E.st().hist)if(/ U18$/.test(h.h))for(const sd of[0,1])for(const x of h.lu[sd])if(!x.me)assert.ok(names.get((sd?h.a:h.h).replace(/ U18$/,'')).includes(x.n),x.n);
  },
  'hardly anybody in a league shares a name, and nobody has a real player\'s'(){
    const E=boy('names'),real=new Set(REAL.clubs.flatMap(c=>c.players.map(p=>p[0])));let twice=0;
    E.LGN.forEach((l,lg)=>{const all=E.u18Clubs(lg).flatMap(c=>{const n=E.u18Squad(c.id).map(p=>p.n);if(new Set(n).size<20)twice++;return n});assert.ok(all.every(n=>!real.has(n)&&/^\S+ \S+$/.test(n)));assert.ok(all.length-new Set(all).size<=all.length*.02,l.n+' '+(all.length-new Set(all).size)+' of '+all.length)});
    assert.ok(twice<=3,twice+' of '+E.st().W.clubs.length+' squads have two of the same name');
  },
  'an U18 side is as good as its club makes it'(){
    const E=boy('lvl'),d=[];for(const c of E.st().W.clubs){const xi=E.pickXI(E.u18Side(c.id),E.R('x'+c.id));d.push(xi.reduce((s,x)=>s+x.p.ovr,0)/11-(c.base-11))}
    const m=d.reduce((a,b)=>a+b,0)/d.length;console.log('     line-ups against the club\'s level: '+m.toFixed(2));assert.ok(Math.abs(m)<.5);assert.ok(d.every(x=>Math.abs(x)<5));
  },
  'Team and League open on the U18s while he is there, and on the first team after that'(){
    const E=boy('tabs',top('England',6)),{G}=E;G.act('blk');
    const a=G.view('team'),b=G.view('team',{side:'first'}),c=E.club(E.st().me.cl);assert.deepEqual([a.youth,a.inYouth,b.youth,b.inYouth],[true,true,false,true]);
    assert.ok(a.squad.some(p=>p.me)&&!b.squad.some(p=>p.me));assert.equal(a.xi.length,11);assert.ok(a.xi.some(p=>p.me));assert.ok(!b.xi.some(p=>p.me));assert.match(a.summary,/^U18 Premier League · /);assert.match(b.summary,/^Premier League · /);
    assert.ok(a.fixtures.every(f=>/^U18/.test(f.comp)&&/ U18$/.test(f.opp)));assert.ok(b.fixtures.every(f=>!/^U18/.test(f.comp)&&!/ U18$/.test(f.opp)));assert.ok(b.fixtures.length>=38);
    const l=G.view('league');assert.equal(l.name,'U18 Premier League');assert.equal(l.leagues.filter(x=>x.id>=1000).length,5);assert.ok(l.matches.length&&l.cups.length===0);assert.equal(G.view('league',{lg:c.lg}).name,'Premier League');
    assert.equal(G.view('season').league,'U18 Premier League');assert.equal(G.view('season').table.find(x=>x.me).pts,l.table.find(x=>x.me).pts);
    E.st().me.role='starter';assert.equal(G.view('league').name,'Premier League');const t=G.view('team',{side:'u18'});assert.deepEqual([t.youth,t.inYouth],[false,false]);
    G.act('blk');assert.equal(G.view('league',{lg:1000+c.lg}).table.length,20);
  },
  'a season that started before the U18 league ends the old way, and the next one has it'(){
    const E=boy('old',top('Germany',1)),{G}=E,S=E.st(),opps=S.W.clubs.filter(c=>E.LGN[c.lg].country==='Germany'&&c.id!==S.me.cl).map(c=>c.id);
    S.u18=undefined;S.slots=S.slots.filter(s=>s.t!=='yth'||s.w<=38);S.yopp={};S.slots.filter(s=>s.t==='yth').forEach((s,i)=>S.yopp[s.w]=opps[i]);
    const F=engine();assert.equal(F.G.load(G.save()),true);keepYouth(F);let n=0;
    for(const v of['season','team','league'])F.G.view(v);assert.equal(F.G.view('team').youth,false);
    while(!F.G.view('pending')){const next=F.G.view('season').next;F.G.act('next');const l=F.G.view('season').last;if(next&&/ U18$/.test(next.opp)&&l.away===next.opp){n++;assert.equal(F.club(F.st().hist[0].aid),undefined)}F.G.view('league')}
    assert.ok(n>=14&&n<=19,n+' matches');stay(F);F.G.act('cont');assert.ok(F.st().u18&&!F.st().yopp);assert.equal(F.G.view('team').youth,F.st().me.role==='youth');assert.equal(F.G.view('team').fixtures.length,17);
  }
};
let bad=0;for(const[n,f]of Object.entries(T)){if(process.argv[2]&&!n.includes(process.argv[2]))continue;try{f();console.log('ok   '+n)}catch(e){bad++;console.log('FAIL '+n+'\n     '+String(e.stack).split('\n').slice(0,6).join('\n     '))}}
console.log(bad?bad+' FAILED':'U18 OK');process.exit(bad?1:0);
