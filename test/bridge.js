// Plays careers through GAME only (src/56-bridge.js), the way the iPhone app does, and checks every view on the way.
// Loads just the engine files, with no DOM, so any browser code that slips in fails here.
// Usage: node test/bridge.js [engine.html]    With a path it tests the file scripts/build_engine.py wrote instead of src/.
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'..'),rd=f=>fs.readFileSync(path.join(root,f),'utf8');
let js;
if(process.argv[2]){const h=fs.readFileSync(process.argv[2],'utf8');js=h.slice(h.indexOf('<script>')+8,h.lastIndexOf('</script>'))}
else{
  const REAL=JSON.parse(rd('data/world.json'));for(const[k,f]of[['rating','rating'],['wages','wages'],['logos','logos'],['hist','historical'],['euro','euro'],['comps','comps'],['winners','winners'],['managers','managers']])REAL[k]=JSON.parse(rd('data/'+f+'.json'));
  js='const REAL='+JSON.stringify(REAL)+';\n'+fs.readdirSync(path.join(root,'src')).filter(f=>/^([0-4]\d-.*|54-pack|55-migrate|56-bridge)\.js$/.test(f)).sort().map(f=>rd('src/'+f)).join('\n');
}
const engine=()=>new Function(js+'\nreturn GAME')(),unpack=t=>new Function(js+'\nreturn unpackSave')()(t);

/* ---------- what every view must look like ---------- */
// field types: n number, s string, b boolean, ? may be null, [] list of
const FIX={opp:'s',oppId:'n?',home:'b',neutral:'b',comp:'s',date:'s'};
const SCORE={result:'s',home:'s',homeId:'n?',away:'s',awayId:'n?',comp:'s',hg:'n',ag:'n',rating:'n?',goals:'n',assists:'n',minutes:'n',title:'s',status:'s',scorers:[{home:'b',text:'s'}],you:'s',goalsAt:'s?',assistsAt:'s?',report:'s'};
const SPOT={x:'n',y:'n'},SHOTS={groups:[{key:'s',label:'s',shots:'n',goals:'n',xg:'s',rate:'s?'}],shots:[Object.assign({kind:'s',xg:'n',goal:'b',last:'b'},SPOT)],missing:'n',heat:['n'],across:'n'};
const MAIL={id:'n',kind:'s',from:'s',title:'s',text:'s',when:'s',unread:'b'};
const LINE={name:'s',apps:'n',goals:'n',assists:'n',cleanSheets:'n?',minutes:'n?',avg:'n?',won:'n?',drawn:'n?',lost:'n?'};
const SHAPE={
  stats:{keeper:'b',since:'s?',total:LINE,sections:[{key:'s',title:'s',rows:[LINE],before:['?',LINE]}],records:[{label:'s',value:'s',text:'s?'}]},
  inbox:{unread:'n',messages:[MAIL],decisions:[{text:'s',when:'s'}]},message:MAIL,
  match:{touches:['?',{side:'s?',touches:[SPOT],goals:[Object.assign({minute:'s'},SPOT)],assists:[Object.assign({minute:'s'},SPOT)],shots:[SPOT],facts:'K'}],score:SCORE,my:'n',ticks:[{at:'n',label:'s'}],on:['?',{from:'n',to:'n'}],events:[{at:'n',minute:'s',kind:'s',home:'b?',title:'s',text:'s?',score:'s?',me:'b',assisted:'b'}],best:['?',{name:'s',rating:'n',me:'b'}],verdict:['?',{name:'s',text:'s'}],warnings:['s'],
    mine:['?',{top:'K',rest:'K'}],breakdown:['?',{rows:[{label:'s',score:'n',shown:'s',sum:'s',points:'s'}],extra:'s?',kept:'b',rating:'n'}],teams:[{name:'s',clubNo:'n?',clubId:'n?',home:'b',men:[{id:'n?',name:'s',pos:'s',job:'s',sub:'b',rating:'n',text:'s',did:'s?',me:'b'}]}],stats:[{label:'s',home:'s',away:'s',share:'n'}]},
  season:{shots:['?',SHOTS],compare:['?',{games:'n',minutes:'n',avg:'n?',rival:['?',{name:'s',full:'s',minutes:'n'}],rows:[{label:'s',total:'s',per:'s',his:'s?',best:'n?'}]}],mail:[{id:'n',title:'s',from:'s'}],phase:'s',pending:'s?',when:'s',seasonLabel:'s',league:'s?',fitness:'s',focuses:[{name:'s?',options:[{key:'s',label:'s'}]}],player:{name:'s',club:'s',clubId:'n?',pos:'s',age:'n',ovr:'n',gain:'n?',role:'s'},check:['?',{text:'s'}],ask:['?',{title:'s',text:'s',options:[{index:'n',title:'s',text:'s'}]}],promotion:['?',{club:'s',clubId:'n?',age:'n',role:'s',ahead:[{name:'s',ovr:'n'}],first:['?',FIX],u18:{apps:'n',goals:'n',assists:'n'}}],legacy:['?',{next:'s?',tier:'s',score:'n',stats:'K',facts:'K',trophies:[{key:'s',name:'s',kind:'s',count:'n',won:[{league:'s?',seasons:['s']}]}]}],
    last:['?',SCORE],stats:{apps:'n',goals:'n',assists:'n',avg:'n?'},focus:['?',{key:'s',label:'s'}],
    recent:[{opp:'s',oppId:'n?',comp:'s',home:'b',neutral:'b',gf:'n',ga:'n',result:'s',rating:'n?',goals:'n',assists:'n',note:'s',report:'s?'}],table:[{pos:'n',club:'s',clubId:'n?',p:'n',gd:'n',pts:'n',me:'b'}],next:['?',Object.assign({intl:['?',{nat:'s',natId:'n?',opp:'s',oppId:'n?',comp:'s'}],kind:'s',name:'s',round:'s',badge:'n?'},FIX)],feats:[{id:'s',kind:'s',title:'s',detail:'s'}],night:['?',{id:'s',year:'n',ballonDor:'s?',list:[{rank:'n',name:'s',club:'s',clubId:'n?',me:'b'}],mine:'s?',prizes:[{name:'s',winner:'s',club:'s',clubId:'n?',me:'b',mine:'s?',young:'b'}]}],injury:['?',{id:'s',kind:'s',title:'s',detail:'s'}],callUp:'s?',ahead:['n'],unread:'n',news:[{kind:'s',text:'s',when:'s'}],buzz:[{text:'s',when:'s',posts:[{from:'s',text:'s'}]}]},
  team:{youth:'b',inYouth:'b',club:'s',clubNo:'n?',clubId:'n?',summary:'s?',manager:'s?',board:'s?',ground:'s?',spot:['?',{verb:'s',men:[{id:'n?',name:'s',full:'s',me:'b'}],rows:[{label:'s',values:['s'],best:'n?'}]}],empty:'s?',idle:'s?',start:['?',{reason:'s?',pct:'n',opp:'s',oppId:'n?',oppNo:'n?',place:'s',comp:'s?',status:'s'}],trust:['?',{value:'n',word:'s'}],target:['?',{goal:'s',ok:'b?',now:'s'}],
    formation:'s?',xi:[{id:'n?',name:'s',short:'s',pos:'s',job:'s',side:'s?',line:'n',ovr:'n',me:'b'}],
    squad:[{id:'n?',name:'s',pos:'s',job:'s',age:'n',ovr:'n',apps:'n',goals:'n',assists:'n',avg:'n?',did:'s?',me:'b'}],stats:[{label:'s',value:'s'}],scorers:[{id:'n?',name:'s',value:'n',me:'b'}],assists:[{id:'n?',name:'s',value:'n',me:'b'}],
    fixtures:[Object.assign({gf:'n?',ga:'n?',result:'s?',rating:'n?',note:'s',oppNo:'n?'},FIX)]},
  league:{id:'n',name:'s',when:'s',leagues:[{id:'n',name:'s',country:'s',tier:'n'}],table:[{pos:'n',club:'s',clubId:'n?',p:'n',w:'n',d:'n',l:'n',gd:'n',pts:'n',me:'b',group:'s?',zone:'s?',form:'s?',clubNo:'n'}],tableNote:'s?',mine:['?',{pos:'n',place:'s',of:'n',pts:'n',top:'s?',next:'s?',where:'s?',after:'s?',near:[{club:'s',clubId:'n?',pos:'n',pts:'n',me:'b'}]}],you:['?',{goals:'n',assists:'n'}],
    rounds:[{round:'n',name:'s'}],matches:[{round:'n',name:'s',date:'s',home:'s',homeId:'n?',homeNo:'n',away:'s',awayId:'n?',awayNo:'n',hg:'n?',ag:'n?',pens:'b',note:'s?',played:'b',me:'b'}],matchNote:'s?',
    leaders:{goals:'L',assists:'L',rating:'L',mine:['?',{goals:['?',{id:'n?',name:'s',club:'s',clubId:'n?',value:'n',me:'b',rank:'n'}],assists:['?',{id:'n?',name:'s',club:'s',clubId:'n?',value:'n',me:'b',rank:'n'}]}]},
    cups:[{name:'s',rows:[{title:'s',text:'s?',value:'s',club:['?',{id:'n',name:'s'}]}],draw:['?',{name:'s',round:'s?',ties:[{home:'s',homeId:'n?',homeNo:'n',away:'s',awayId:'n?',awayNo:'n',hg:'n?',ag:'n?',pens:'b',note:'s?',played:'b',winner:'s?',me:'b'}]}]}],race:'M',young:'M',cupNames:[{country:'s',names:['s']}]},
  career:{when:'s',name:'s',about:'s',position:'s',injured:'s?',moves:[{season:'s',from:'s',to:'s',kind:'s',fee:'s?'}],values:[{season:'s',amount:'n',text:'s'}],rivals:[{id:'n',name:'s',club:'s',clubId:'n?',age:'n',ovr:'n',apps:'n',goals:'n',assists:'n'}],ovr:'n',peak:'n',style:'s?',value:'s',peaks:[{key:'s',label:'s',from:'n',to:'n'}],attributes:[{key:'s',label:'s',value:'n',parts:[{key:'s',label:'s',value:'n'}]}],curve:[{age:'n',ability:'n'}],chase:[{title:'s',broken:'b',detail:'s',mine:'n',target:'n'}],contract:{until:'n?',wage:'n?',free:'b'},
    trophies:[{key:'s',name:'s',kind:'s',count:'n',won:[{league:'s?',seasons:['s']}]}],feats:'n',keeper:'b',club:Object.assign({since:'s?'},LINE),country:{name:'s',badge:'n?',caps:'n',goals:'n',assists:'n',cleanSheets:'n?',avg:'n?',since:'s?',status:'s?'},
    seasons:[{trophies:[{key:'s',name:'s',kind:'s',league:'s?'}],stats:['?',[{label:'s',value:'s'}]],season:'s',age:'n',club:'s',clubId:'n?',apps:'n',goals:'n',assists:'n',cleanSheets:'n?',avg:'n?',ovr:'n?',youth:'b',loan:'b',groups:['?',[{name:'s?',rows:[LINE]}]]}]},
  winners:{names:['s'],rows:[{season:'s',winner:'s',club:'s?',me:'b',clubId:'n?',title:'s?'}],cup:['?',{name:'s',rows:[{title:'s',text:'s?',value:'s',club:['?',{id:'n',name:'s'}]}],draw:['?',{name:'s',round:'s?',ties:[{home:'s',homeId:'n?',homeNo:'n',away:'s',awayId:'n?',awayNo:'n',hg:'n?',ag:'n?',pens:'b',note:'s?',played:'b',winner:'s?',me:'b'}]}]}]},
  search:{players:[{id:'n?',name:'s',pos:'s',job:'s',age:'n',club:'s',clubId:'n?',ovr:'n',text:'s',me:'b'}],clubs:[{id:'n',name:'s',clubId:'n?',league:'s',pts:'n',text:'s'}]},
  browse:{summary:'s',countries:[{key:'s',name:'s',text:'s'}],europe:[{key:'s',name:'s',text:'s'}]},
  place:{name:'s',groups:[{name:'s?',clubs:[{id:'n',name:'s',clubId:'n?',text:'s',me:'b'}]}]},
  player:{id:'n?',name:'s',me:'b',summary:'s',club:{id:'n',name:'s',clubId:'n?',text:'s'},stats:'K',more:'K',facts:'K',attributes:'K'},
  club:{id:'n',name:'s',clubId:'n?',summary:'s',me:'b',stats:'K',facts:'K',next:[{id:'n',name:'s',clubId:'n?',home:'b',text:'s'}],
    results:[{id:'n',name:'s',clubId:'n?',home:'b',gf:'n',ga:'n',result:'s',text:'s'}],squad:[{id:'n?',name:'s',pos:'s',job:'s',ovr:'n',text:'s',me:'b'}]}
};
const RUNNER=[{rank:'n',id:'n?',name:'s',club:'s',clubId:'n?',goals:'n',assists:'n',pct:'n?',me:'b'}],LEAD=[{id:'n?',name:'s',club:'s',clubId:'n?',value:'n',me:'b'}],KV=[{label:'s',value:'s'}],TY={n:'number',s:'string',b:'boolean'};
function shape(v,t,at){
  if(t==='L')t=LEAD;if(t==='K')t=KV;if(t==='M')t=RUNNER;
  if(typeof t==='string'){if(v===null&&t[1]==='?')return;assert.equal(typeof v,TY[t[0]],at+' is '+v);return}
  if(Array.isArray(t)){if(t[0]==='?'){if(v!==null)shape(v,t[1],at);return}assert.ok(Array.isArray(v),at+' is not a list');v.forEach((x,i)=>shape(x,t[0],at+'['+i+']'));return}
  assert.ok(v&&typeof v==='object',at+' is '+v);assert.deepEqual(Object.keys(v).sort(),Object.keys(t).sort(),at+' fields');for(const k in t)shape(v[k],t[k],at+'.'+k);
}
let views=0;
// clubs are shown by their everyday names (src/56-bridge.js)
const EVERYDAY=new Function('return '+/const EVERYDAY=(\{[^}]*\})/.exec(fs.readFileSync(path.join(__dirname,'../src/56-bridge.js'),'utf8'))[1])();
const shown=t=>Object.entries(EVERYDAY).reduce((x,[k,v])=>x.split(k).join(v),t);
function plain(v,at){
  assert.deepEqual(JSON.parse(JSON.stringify(v)),v,at+' does not survive JSON');   // strict: also catches undefined and NaN values
  const s=JSON.stringify(v),m=s.match(/.{0,40}(undefined|NaN|<|\[object).{0,20}/);assert.ok(!m,at+': '+(m&&m[0]));views++;return v;
}
const PEND=['academy','training','offers'];
function checkPending(G,at){
  const p=plain(G.view('pending'),at+' pending'),s=G.view('season');
  assert.equal(p?p.type:null,s.pending,at+' pending type');if(!p)return null;
  assert.ok(PEND.includes(p.type),p.type);assert.ok(p.title&&p.text&&p.options.length,at+' pending is empty');
  for(const o of p.options)assert.ok(o.title&&typeof o.text==='string',at+' option without text');
  const place=/finished (\d+)/.exec(p.text);assert.ok(!place||+place[1]<=30,p.text);   // the published Ballon d'Or list has 30 names
  return p;
}
// Search, the lists behind it, and the page of everyone and everything it finds
function checkPages(G,at){
  const see=(n,o)=>{const v=plain(G.view(n,o),at+' '+n+' '+JSON.stringify(o));shape(v,SHAPE[n],n);return v},b=see('browse');
  for(const{key,name}of b.countries.concat(b.europe)){const v=see('place',{key});assert.equal(v.name,name);assert.ok(v.groups.length&&v.groups.every(g=>g.clubs.length),name+' is empty')}
  const f=G.view('search',{q:'ars'}),me=G.view('search',{q:G.view('season').player.name}).players.find(x=>x.me);
  for(const x of f.players.slice(0,5).concat(me||[])){const v=see('player',{id:x.id,name:x.name});assert.deepEqual([v.name,v.club.name,v.me],[x.name,x.club,x.me]);assert.ok(v.summary.includes('Age '+x.age))}
  for(const x of f.clubs){const v=see('club',{id:x.id});assert.equal(v.name,x.name);assert.ok(v.squad.length>10)}
}
// every player and club named on Team and League opens the page of that name
function checkLinks(G,at,t,l){
  const kids=t.youth||l.id>=1000,man=(id,name,me)=>{if(kids&&id===null&&!me)return;assert.equal(id===null,!!me,at+' '+name);const v=G.view('player',Object.assign({name},id===null?{}:{id}));assert.ok(v&&v.name===name,at+' no page for '+name)},team=(id,name)=>{const v=G.view('club',{id});assert.ok(v&&v.name===name,at+' no page for '+name)};
  if(t.clubNo!==null)team(t.clubNo,t.club);
  for(const x of t.xi.concat(t.squad,t.scorers,t.assists))man(x.id,x.name,x.me);
  for(const x of t.spot?t.spot.men:[])if(!x.me||t.squad.some(y=>y.me))man(x.id,x.full,x.me);
  for(const x of t.fixtures)if(x.opp!=='Opponent TBC')team(x.oppNo,x.opp.replace(/ U(18|21)$/,''));
  for(const x of l.table)team(x.clubNo,x.club);
  for(const x of l.matches.concat(l.cups.flatMap(c=>c.draw?c.draw.ties:[])))for(const[id,name]of[[x.homeNo,x.home],[x.awayNo,x.away]])team(id,name.replace(/ U21$/,''));
  for(const x of [].concat(...Object.values(l.leaders).filter(Array.isArray),Object.values(l.leaders.mine||{}).filter(Boolean),l.race))man(x.id,x.name,x.me);
  for(const c of l.cups)for(const x of c.rows){if(x.club){team(x.club.id,x.club.name);assert.ok([x.title,x.value.replace(/ U21$/,'')].includes(x.club.name))}else assert.ok(!G.view('search',{q:x.value}).clubs.some(y=>y.name===x.value)&&!G.view('search',{q:x.title}).clubs.some(y=>y.name===x.title),at+' '+x.title+' has no link')}
}
const all={};
function check(G,at,deep){
  const s=plain(G.view('season'),at+' season');shape(s,SHAPE.season,'season');
  for(const n of['team','career','inbox'])shape(plain(G.view(n),at+' '+n),SHAPE[n],n);
  const l=plain(G.view('league'),at+' league');shape(l,SHAPE.league,'league');
  for(const of of['club','country'])shape(plain(G.view('stats',{of}),at+' stats '+of),SHAPE.stats,'stats');
  if(deep){
    for(const{id}of l.leagues)for(const tab of['table','matches','leaders','cups'])shape(plain(G.view('league',{lg:id,tab}),at+' league '+id+' '+tab),SHAPE.league,'league '+id+' '+tab);
    for(const lg of[0,3,100,101])for(const round of[1,7,13,999])shape(plain(G.view('league',{lg,tab:'matches',round}),at+' round '+round),SHAPE.league,'league round');
    const t=G.view('team');for(const lg of[null,3,100,101])checkLinks(G,at,t,G.view('league',lg===null?{}:{lg}));if(t.inYouth)checkLinks(G,at,G.view('team',{side:'first'}),G.view('league',{lg:0}));
    for(const q of['','a','ars','müll','zzzzz',s.player.name]){const r=plain(G.view('search',{q}),at+' search '+q);shape(r,SHAPE.search,'search');assert.ok(r.players.length<=20&&r.clubs.length<=20)}
    checkPages(G,at);
  }
  if(s.table.length&&s.table.some(x=>x.me)){const me=s.table.find(x=>x.me);assert.equal(me.club,s.player.club)}
  all[s.phase]=(all[s.phase]||0)+1;
  return checkPending(G,at);
}
// answers whatever is waiting
function answer(G,p,pick){
  if(p.type==='academy'){G.act('acad',{v:1});assert.equal(G.view('pending').selected,1);G.act('sign')}
  else if(p.type==='offers')G.act('acc',{v:pick(p)});
  else{const f=p.options[2].key;G.act('focus',{v:f});assert.equal(G.view('season').focus.key,f);G.act('cont')}
}
const stay=p=>(p.options.find(o=>['keep','stay','return'].includes(o.kind))||p.options.find(o=>o.canAccept)).index;
function toPro(G){for(let i=0;i<12&&G.view('season').phase==='youth';i++){const p=check(G,'youth '+i,i%4===0);if(p)answer(G,p);else G.act('yr')}assert.equal(G.view('season').phase,'play')}

// saves keep 3 decimals, so an average may move by 0.01 after loading. Nothing else may differ
function sameButAverages(a,b){
  const split=v=>{const avgs=[],rest=JSON.parse(JSON.stringify(v,(k,x)=>k==='avg'&&x!==null?(avgs.push(x),'avg'):x));return{avgs,rest}},x=split(a),y=split(b);
  assert.deepEqual(x.rest,y.rest);x.avgs.forEach((n,i)=>assert.ok(Math.abs(n-y.avgs[i])<.011,'average '+n+', was '+y.avgs[i]));
}
// the engine with every league's fixtures: all()[league][round] is a list of [home id, away id]
const schedule=()=>new Function(js+'\nreturn{G:GAME,st:()=>ST,all:()=>LGN.map((_,lg)=>fixtures(lg))}')();
function balanced(all){
  all.forEach((L,lg)=>{
    const run={},met=new Set(),ids=new Set(L[0].flat());assert.ok(ids.size>=18,'league '+lg+' has '+ids.size+' clubs');
    L.forEach((ms,r)=>{assert.equal(new Set(ms.flat()).size,ids.size,'league '+lg+' round '+(r+1)+': a club plays twice');
      for(const[h,a]of ms){met.add(h+'-'+a);for(const[id,at]of[[h,'home'],[a,'away']]){const x=run[id];run[id]=x&&x.at===at?{at,n:x.n+1}:{at,n:1};assert.ok(run[id].n<=3,'league '+lg+' round '+(r+1)+': '+run[id].n+' '+at+' games in a row')}}});
    assert.equal(L.flat().length,ids.size*(ids.size-1));assert.equal(met.size,ids.size*(ids.size-1),'league '+lg+': a pair does not meet once at each ground');
  });
}

/* ---------- career stats ---------- */
const SUMS=['apps','goals','assists','cleanSheets','minutes','won','drawn','lost'];
const sumOf=L=>L.reduce((t,x)=>{for(const k of SUMS)t[k]+=x[k]||0;return t},Object.fromEntries(SUMS.map(k=>[k,0])));
const onlySums=x=>Object.fromEntries(SUMS.map(k=>[k,x[k]||0]));
// every breakdown adds up to the total, and the total to the seasons. Where detail is missing, the line before it fills the gap
function addsUp(G,at){
  const c=G.view('career'),club=G.view('stats',{of:'club'}),nat=G.view('stats',{of:'country'});
  for(const v of[club,nat])for(const s of v.sections){
    const L=s.rows.concat(s.before||[]);assert.deepEqual(sumOf(L),onlySums(v.total),at+' '+v.total.name+' '+s.key);
    for(const x of s.rows){assert.ok(x.apps>0,at+' '+x.name+' without a match');if(!v.since)assert.equal(x.won+x.drawn+x.lost,x.apps,at+' '+x.name+' W/D/L')}
    assert.equal(s.before!==null,v.since!==null&&s.key!=='club',at+' '+s.key+' before');
  }
  const {since,...line}=c.club;assert.deepEqual([line,since],[club.total,club.since],at+' the card is not the sheet');
  assert.deepEqual([c.country.caps,c.country.goals,c.country.assists,c.country.since],[nat.total.apps,nat.total.goals,nat.total.assists,nat.since],at+' country card');
  const senior=c.seasons.filter(r=>!r.youth);for(const k of['apps','goals','assists'])assert.equal(senior.reduce((t,r)=>t+r[k],0),club.total[k],at+' seasons '+k);
  for(const r of c.seasons)if(r.groups){
    const own=r.groups.filter(g=>g.name===null).flatMap(g=>g.rows),t=sumOf(own);
    assert.deepEqual([t.apps,t.goals,t.assists],[r.apps,r.goals,r.assists],at+' '+r.season+' competitions');
  }
  return{c,club,nat};
}
// plays n seasons one match at a time and counts everything itself from the match reports, to compare with what the game kept
function counted(G,n,pick){
  const T={comp:{},opp:{},mgr:{},venue:{},club:{},natComp:{},season:{}},rec={hat:0,most:0,run:0,best:0,potm:0,debut:null,goal:null};
  const put=(k,name,x)=>{const o=T[k][name]=T[k][name]||{apps:0,goals:0,assists:0,cleanSheets:0,minutes:0,won:0,drawn:0,lost:0};for(const j in o)o[j]+=x[j]};
  const NATC={Qualifier:'Qualifiers','World Cup qualifier':'Qualifiers','Euro qualifier':'Qualifiers',Friendly:'Friendlies','International friendly':'Friendlies'};let done=0,key=null,guard=0;
  while(done<n){
    assert.ok(guard++<3000,'stuck');const p=G.view('pending');if(p){if(p.type==='offers')done++;if(done<n)answer(G,p,pick);continue}
    if(G.view('season').phase!=='play')break;
    const boss=G.view('team').manager,own=G.view('season').player.club;G.act('next');
    const s=G.view('season'),l=s.last;if(!l||l.report===key||l.rating===null)continue;key=l.report;
    const m=G.view('match'),r=s.recent[0],i=r.home?[l.hg,l.ag]:[l.ag,l.hg],gk=s.player.pos==='GK';
    const x={apps:1,goals:l.goals,assists:l.assists,cleanSheets:gk&&!i[1]&&l.minutes>=60?1:0,minutes:l.minutes,won:+(i[0]>i[1]),drawn:+(i[0]===i[1]),lost:+(i[0]<i[1])},[c,part]=l.comp.split(' · ');
    if(/^U18/.test(l.comp))continue;
    if(l.homeId===null&&l.awayId===null){const nc=c===G.view('career').country.name?NATC[part]||part:c;put('natComp',nc,x);continue}
    put('comp',c.replace(/ G\d$/,''),x);put('opp',r.opp,x);put('mgr',boss,x);put('club',own,x);put('season',s.when.slice(0,7)+'|'+c.replace(/ G\d$/,''),x);put('venue',r.neutral?'Neutral ground':r.home?'Home':'Away',x);
    const say=l.home+' '+l.hg+'–'+l.ag+' '+l.away+' · '+c.replace(/ G\d$/,'');
    if(!rec.debut)rec.debut=say;if(l.goals&&!rec.goal)rec.goal=say;if(l.goals>2)rec.hat++;rec.most=Math.max(rec.most,l.goals);rec.run=l.goals?rec.run+1:0;rec.best=Math.max(rec.best,rec.run);if(m.best&&m.best.me)rec.potm++;
  }
  return{T,rec};
}
const byName=L=>Object.fromEntries(L.map(x=>[x.name,onlySums(x)])),section=(v,k)=>v.sections.find(s=>s.key===k);
const recordOf=v=>Object.fromEntries(v.records.map(r=>[r.label,r]));
const forget=text=>{const s=JSON.parse(text);delete s.me.cst;for(const r of s.me.rows)delete r.by;if(s.me.ss)delete s.me.ss.by;return s};   // what a save from before the career stats looks like

const tests={
  'injury: what it is, how long, how many matches and when he is back, and the return date holds while he is out':()=>{
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Hurt',nat:'England',pos:'ST',tier:3,seed:'chase'});toPro(G);
    let n=0;while(n++<80&&st().si<3){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('next')}
    st().me.inj=6;st().me.hurt='Torn hamstring';const a=G.view('season').injury;
    assert.match(a.detail,/^About \d+ weeks? · \d+ match(es)? · back around \w{3} \d+ \w{3}$/);assert.equal(a.title,'Torn hamstring');
    let p=G.view('pending');if(p)answer(G,p,stay);G.act('next');const b=G.view('season').injury;if(b)assert.equal(b.id,a.id);
    st().me.inj=0;assert.equal(G.view('season').injury,null);
  },
  'matches: every one is kept over the seasons, the records add up, and an old save starts from the season it is on':()=>{
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Log',nat:'England',pos:'ST',tier:3,seed:'chase'});toPro(G);
    let n=0;while(n++<300&&(G.view('matches').seasons.length<2)){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('next')}
    const m=G.view('matches');assert.ok(m.seasons.length>=2,'two seasons');assert.equal(m.from,null);
    const all=m.seasons.flatMap(s=>s.matches).filter(x=>x.club);assert.equal(m.against.reduce((a,x)=>a+x.played,0),all.length);
    for(const x of m.against)assert.equal(x.won+x.drawn+x.lost,x.played);
    assert.ok(m.seasons[0].matches.some(x=>x.report),'the latest have their report');
    delete st().me.log;assert.equal(G.load(G.save()),true);const o=G.view('matches');
    assert.ok(o.from);assert.ok(o.seasons.length<=1,'only this season');
  },
  'rivals: real players of my position, age and level, never far above me, and looking changes nothing':()=>{
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Rival',nat:'England',pos:'ST',tier:3,seed:'chase',startYear:'2013'});toPro(G);
    let n=0,seen=0;while(n++<600&&st().me.role==='youth'){const p=G.view('pending');if(p)answer(G,p,stay);else if(G.view('season').promotion)G.act('promo');else G.act('next')}
    for(let y=0;y<4;y++){
      const me=st().me,before=G.save(),r=G.view('career').rivals;assert.equal(G.save(),before);
      for(const x of r){const p=st().W.pl[x.id];assert.ok(!p.fk&&p.pos===me.pos&&Math.abs(x.age-me.age)<=3&&x.ovr<=me.ovr+6,x.name+' '+x.ovr+' v '+me.ovr)}
      seen+=r.length;const s=st().season;let k=0;while(k++<400&&st().season===s){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('ssn')}
    }
    assert.ok(seen>0,'no rival in four seasons');
  },
  'feats: the debut and the trophies each have an id that stays':()=>{
    const G=engine();G.start({name:'Feat',nat:'England',pos:'ST',tier:3,seed:'chase'});assert.deepEqual(G.view('season').feats,[]);
    toPro(G);for(let i=0;i<400&&!G.view('season').feats.some(f=>f.id==='debut');i++){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('next')}
    const a=G.view('season').feats;assert.ok(a.some(f=>f.id==='debut'),'no debut');assert.equal(new Set(a.map(f=>f.id)).size,a.length);
  },
  'chase: a record is the one that stood in the season being played, and a round number is the next one up':()=>{
    for(const[year,who]of[[2013,'Alan Shearer, 260'],[2024,'Alan Shearer, 260']]){
      const G=engine();G.start({name:'Chase',nat:'England',pos:'ST',tier:3,seed:'chase',startYear:String(year)});toPro(G);
      const c=G.view('career').chase,pl=c.find(x=>x.title==='Premier League all-time goals');
      if(pl)assert.equal(pl.detail,who);assert.ok(c.length,'nothing to chase');for(const x of c.filter(x=>/to go$/.test(x.detail)))assert.equal(x.target-x.mine,parseInt(x.detail,10));
    }
  },
  'career stats: what the game keeps is what a count of every match gives, and every breakdown adds up'(){
    const G=engine();G.start({name:'Stats',nat:'England',pos:'ST',tier:3,seed:'bridge'});addsUp(G,'child');toPro(G);
    const move=p=>(p.options.find(o=>['loan','transfer'].includes(o.kind)&&o.canAccept)||p.options.find(o=>o.canAccept&&o.kind!=='retire')||p.options[0]).index;
    const{T,rec}=counted(G,14,move),{c,club,nat}=addsUp(G,'fourteen seasons');
    assert.equal(club.total.name,'Club career');assert.equal(nat.total.name,'England');assert.equal(club.since,null);assert.equal(nat.since,null);
    assert.deepEqual(club.sections.map(s=>s.key),['club','competition','manager','opponent','venue']);assert.deepEqual(nat.sections.map(s=>s.key),['competition','year']);
    for(const[k,t]of[['club','club'],['competition','comp'],['manager','mgr'],['opponent','opp'],['venue','venue']])assert.deepEqual(byName(section(club,k).rows),T[t],k);
    assert.deepEqual(byName(section(nat,'competition').rows),T.natComp);
    assert.ok(Object.keys(T.club).length>1&&Object.keys(T.mgr).length>1&&Object.keys(T.comp).length>2&&T.venue['Neutral ground']&&nat.total.apps>10,JSON.stringify([Object.keys(T.club),Object.keys(T.mgr),Object.keys(T.comp),nat.total.apps]));
    const opp=section(club,'opponent').rows.map(x=>x.goals+x.assists);assert.deepEqual(opp,opp.slice().sort((a,b)=>b-a),'opponents by goals plus assists');
    const years=section(nat,'year').rows.map(x=>x.name);assert.deepEqual(years,years.slice().sort().reverse());for(const y of years)assert.match(y,/^20\d\d$/);
    for(const r of c.seasons)for(const g of r.groups||[])if(!r.youth&&g.name===null)for(const x of g.rows)assert.deepEqual(onlySums(x),T.season[r.season+'|'+x.name],r.season+' '+x.name);
    const R=recordOf(club);assert.deepEqual(Object.keys(R),['Debut','First goal','Hat-tricks','Most goals in a match','Player of the match']);
    assert.deepEqual([R.Debut.text,R['First goal'].text],[rec.debut,rec.goal]);assert.equal(R['Hat-tricks'].value,String(rec.hat));assert.equal(R['Most goals in a match'].value,String(rec.most));
    assert.equal(R['Player of the match'].value,String(rec.potm));assert.ok(rec.hat&&rec.potm&&rec.best>2,JSON.stringify(rec));
    assert.deepEqual(nat.records,[]);
    const H=engine();assert.equal(H.load(G.save()),true);sameButAverages([H.view('career'),H.view('stats',{of:'club'}),H.view('stats',{of:'country'})],[c,club,nat]);
  },
  'career stats: country matches carry the calendar year they were played in'(){
    const E=new Function(js+'\nreturn{matchYear,matchDate,setSeason:y=>{ST={season:y}}}')();E.setSeason(2027);
    assert.deepEqual([1,9,17,19,21,26,34,47,53].map(E.matchYear),[2027,2027,2027,2027,2028,2028,2028,2028,2028]);
  },
  'career stats: a youth season shows its U18 games, and they stay out of the club totals'(){
    const G=engine();G.start({name:'Kid',nat:'England',pos:'CM',tier:1,seed:'kid'});toPro(G);let n=0;
    while(n++<60){const p=G.view('pending');if(p&&p.type==='offers')break;if(p)answer(G,p,stay);else G.act('next')}
    const{c,club}=addsUp(G,'youth'),r=c.seasons[0];assert.equal(r.youth,true);assert.deepEqual(r.groups.map(g=>[g.name,g.rows.map(x=>x.name)]),[[null,['U18 League']]]);
    const u=r.groups[0].rows[0];assert.ok(u.apps>5&&u.minutes>300&&u.won+u.drawn+u.lost===u.apps);assert.equal(club.total.apps,0);assert.deepEqual([club.sections,club.records],[[],[]]);
  },
  'season review: my season against the last one, the vote with my place in it, and the offers after'(){
    const G=engine();G.start({name:'Test Kid',nat:'England',pos:'ST',tier:1,seed:'recap'});toPro(G);let n=0,seen=0,u18=0;
    while(seen<3&&n++<900){const p=G.view('pending');
      if(p&&p.type==='offers'&&p.recap.tiles.length===4){const t=p.recap.tiles[3];assert.ok(t.label==='Average rating'&&t.rating>0,'no rating after a U18 season: '+JSON.stringify(t));u18++;answer(G,p,stay);continue}
      if(p&&p.type==='offers'){const r=plain(p,'recap').recap;seen++;
        const c=G.view('career');assert.equal(c.values[c.values.length-1].text,c.value,'the graph and the contract screen differ');
        assert.ok(r.headline&&r.vote,JSON.stringify(r));assert.deepEqual(r.tiles.map(t=>t.label),['Apps','Starts','Minutes','Goals','Assists','Average rating']);
        assert.match(r.vote,/^You: /);for(const y of r.young)assert.match(y.mine||'You: ',/^You: /);for(const x of r.scorers)assert.match(x.mine||'You: 1 goal',/^You: \d+ goals?$/);
        if(seen>1)assert.ok(r.tiles.some(t=>t.change),'nothing compares with last season');
        assert.ok(r.standing.some(x=>/Overall/.test(x.label))&&r.standing.some(x=>/value/i.test(x.label)),JSON.stringify(r.standing))}
      if(p)answer(G,p,stay);else G.act('next')}
    assert.equal(seen,3);assert.ok(u18>0,'no U18 season was recapped');
  },
  'offers: the club never refuses to sell a player it has no plans for, and academy pay is academy pay'(){
    let moves=0,senior=0;
    for(const seed of['o1','o2','o3','o4']){const G=engine();G.start({name:'Kid',nat:'England',pos:'CM',tier:1,seed});toPro(G);let n=0,seen=0;
      while(seen<6&&n++<1800){const p=G.view('pending');
        if(p&&p.type==='offers'){seen++;const age=G.view('season').player.age;
          for(const o of p.options){if(o.kind==='transfer'){moves++;assert.ok(!(/reluctant|not for sale/.test(o.text)&&/not in their plans/.test(o.text)),o.text);assert.equal(!!o.blocked,!o.canAccept,o.text)}
            if(o.role==='Youth team')assert.ok(o.wage<=10||o.kind==='keep'||o.kind==='return',age+': '+o.text);
            if(o.kind!=='retire')assert.ok(o.wage>0&&o.text.includes(o.stance||''),o.text)}
          const last=G.view('career').seasons[0];if(last&&!last.youth&&last.apps>=10){senior++;assert.ok(!p.options.some(o=>o.kind==='stay'&&o.role==='Youth team'),'youth terms after '+last.apps+' senior games')}}
        if(p)answer(G,p,stay);else G.act('next')}}
    assert.ok(moves>0&&senior>0,moves+' '+senior);
  },
  'club names on screen are the everyday ones, and the saved game keeps the full ones'(){
    const G=engine();G.start({name:'Kid',nat:'Germany',pos:'CM',tier:1,seed:'names'});toPro(G);
    const all=JSON.stringify(G.view('browse',{}))+JSON.stringify(G.view('league',{}))+JSON.stringify(G.view('winners',{name:'Bundesliga'}));
    assert.ok(/Bayern Munich|Hoffenheim|Mainz|Freiburg/.test(all),all.slice(0,300));assert.ok(!/1899 |1\. FC |FSV Mainz|Bayern München/.test(all));
  },
  'choices: asked now and then, never more than twice a season, and every answer says what it changed'(){
    const seen={},per={};
    for(const seed of['c1','c2','c3','c4','c5','c6']){const G=engine();G.start({name:'Kid',nat:'England',pos:'CM',tier:2,seed});toPro(G);let n=0,done=0;
      while(n++<900&&done<12){const p=G.view('pending');if(p){answer(G,p,stay);continue}
        G.act('blk');const v=plain(G.view('season'),'ask'),a=v.ask;
        if(a){done++;const k=seed+v.seasonLabel;per[k]=(per[k]||0)+1;seen[a.title]=1;assert.ok(a.text&&a.options.length===2);
          const out=G.act('say',{v:done%2});assert.ok(out.note&&out.note.length>10,a.title);assert.equal(G.view('season').ask,null)}}}
    assert.ok(Object.keys(seen).length>=3,Object.keys(seen).join());assert.ok(Math.max(...Object.values(per))<=2);
  },
  'career stats: a goalkeeper has clean sheets and no scoring records'(){
    const G=engine();G.start({name:'Test Keeper',nat:'Spain',pos:'GK',tier:3,seed:'gk'});toPro(G);
    const{T,rec}=counted(G,7,stay),{c,club}=addsUp(G,'keeper');assert.ok(club.keeper&&c.keeper);assert.ok(club.total.apps>30&&club.total.cleanSheets>3,JSON.stringify(club.total));
    assert.deepEqual(byName(section(club,'opponent').rows),T.opp);const cs=section(club,'opponent').rows.map(x=>x.cleanSheets);assert.deepEqual(cs,cs.slice().sort((a,b)=>b-a));
    assert.deepEqual(club.records.map(r=>r.label),['Debut','Player of the match']);assert.equal(club.records[1].value,String(rec.potm));
  },
  'career stats: an old save keeps its totals, gets the current season from its match log, and says where the detail starts'(){
    let G;   // the first of these careers that starts with a whole season in the first team: nothing of it is missing then
    const upTo=(seasons,matches)=>{let k=0,m=0,guard=0;while(guard++<2000){const p=G.view('pending');if(p){if(p.type==='offers')k++;answer(G,p,stay);continue}if(k>=seasons&&G.view('season').stats.apps>=matches&&G.view('season').player.role!=='Youth team')return;G.act('next')}throw new Error('stuck')};
    const reload=()=>{const H=engine();assert.equal(H.load(JSON.stringify(forget(JSON.stringify(st(G))))),true);return H},st=g=>JSON.parse(new Function(js+'\nreturn unpackSave')()(g.save()));
    // in his first season of club football nothing of it is missing, so the log gives back everything. Caps he won before that, in the youth team, are a total and no more
    for(let i=0;i<20;i++){G=engine();G.start({name:'Old',nat:'England',pos:'ST',tier:3,seed:'old'+i});toPro(G);upTo(0,8);if(!st(G).me.rows.some(r=>!r.youth&&r.ap))break}
    const all=addsUp(G,'first season'),H=reload(),same=addsUp(H,'first season, old save');
    assert.ok(all.club.total.apps>=8);sameButAverages([same.club,same.c.club,same.c.seasons[0]],[all.club,all.c.club,all.c.seasons[0]]);const first=all.c.seasons[0].season,early=st(G).me.rows.some(r=>r.by&&Object.keys(r.by.n).length);assert.equal(same.nat.since,early?first:null);assert.equal(same.nat.total.apps,all.nat.total.apps);
    // later there are seasons with nothing but totals
    const before=all.c.seasons[0].season;upTo(2,12);const full=addsUp(G,'later'),I=reload(),old=addsUp(I,'later, old save'),now=full.c.seasons[0].season;
    assert.equal(old.club.since,now);assert.notEqual(now,before);
    for(const k of['apps','goals','assists'])assert.equal(old.club.total[k],full.club.total[k],k);assert.ok(Math.abs(old.club.total.avg-full.club.total.avg)<.02);
    assert.deepEqual([old.nat.total.apps,old.nat.total.goals,old.nat.total.assists],[full.nat.total.apps,full.nat.total.goals,full.nat.total.assists]);
    const [a,b]=[old.c.seasons,full.c.seasons];assert.deepEqual(a[0].groups.map(g=>g.rows.map(onlySums)),b[0].groups.map(g=>g.rows.map(onlySums)));assert.equal(a[1].groups,null);assert.deepEqual([a[1].apps,a[1].goals],[b[1].apps,b[1].goals]);
    const cur=sumOf(b[0].groups.filter(g=>g.name===null).flatMap(g=>g.rows));assert.equal(old.club.total.minutes,cur.minutes);assert.equal(old.club.total.won,cur.won);
    for(const k of['competition','manager','opponent','venue']){const s=section(old.club,k);assert.equal(s.before.name,'Before '+now);assert.equal(s.before.apps,full.club.total.apps-cur.apps);assert.deepEqual([s.before.minutes,s.before.won,s.before.cleanSheets],[null,null,null])}
    assert.equal(section(old.club,'club').before,null);
    const R=recordOf(old.club),F=recordOf(full.club);assert.equal(R.Debut.value,F.Debut.value);assert.match(R.Debut.text,/not saved/);for(const k of['Hat-tricks','Most goals in a match','Player of the match'])assert.ok(R[k].text.includes('Counted since '+now),R[k].text);
    // it goes on counting from there, and a second load changes nothing
    I.act('next');for(let i=0;i<30;i++){const p=I.view('pending');if(p)answer(I,p,stay);else I.act('next')}addsUp(I,'old save played on');
    const J=engine();assert.equal(J.load(I.save()),true);sameButAverages(J.view('stats',{of:'club'}),I.view('stats',{of:'club'}));
  },
  'career stats: an old save opened between seasons or after retiring gets its last season too'(){
    const G=engine();G.start({name:'Late',nat:'England',pos:'ST',tier:3,seed:'bridge'});toPro(G);let k=0,n=0;
    while(n++<300){const p=G.view('pending');if(p&&p.type==='offers'&&++k===5)break;if(p)answer(G,p,stay);else G.act('ssn')}
    const raw=new Function(js+'\nreturn unpackSave')()(G.save()),H=engine();assert.equal(H.load(JSON.stringify(forget(raw))),true);
    const full=addsUp(G,'summer'),old=addsUp(H,'summer, old save');assert.equal(old.club.since,full.c.seasons[0].season);assert.deepEqual(old.c.seasons[0].groups.map(g=>g.rows.map(onlySums)),full.c.seasons[0].groups.map(g=>g.rows.map(onlySums)));
  },
  'career stats: a match log that disagrees with the season is not used, and the detail starts next season'(){
    const G=engine();G.start({name:'Gap',nat:'England',pos:'ST',tier:3,seed:'bridge'});toPro(G);let n=0;while(n++<400&&!(G.view('season').stats.apps>5&&G.view('season').player.role!=='Youth team')){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('next')}
    const s=forget(new Function(js+'\nreturn unpackSave')()(G.save()));s.mineLog.splice(s.mineLog.findIndex(l=>l.rt&&!/^U18|^England/.test(l.c)),1);
    const H=engine();assert.equal(H.load(JSON.stringify(s)),true);const{c,club}=addsUp(H,'gap'),y=+c.seasons[0].season.slice(0,4);
    assert.equal(c.seasons[0].groups,null);assert.equal(club.since,(y+1)+'/'+String(y+2).slice(2));assert.equal(club.total.minutes,null);
    let k=0;n=0;while(n++<200){const p=H.view('pending');if(p&&p.type==='offers'&&++k===2)break;if(p)answer(H,p,stay);else H.act('ssn')}
    const later=addsUp(H,'gap, a season on');assert.equal(later.club.since,club.since);assert.ok(later.club.total.minutes>0);assert.equal(later.c.seasons[1].groups,null);
  },
  'career stats: matches of an old save go to the manager who was in charge at the time'(){
    const E=new Function(js+'\nreturn{GAME,sack,mgr,R,club,getST:()=>ST}')(),G=E.GAME;G.start({name:'Boss',nat:'England',pos:'ST',tier:2,seed:'bridge'});toPro(G);
    const go=k=>{let n=0;const from=G.view('career').club.apps;const weekend=()=>/· Matchday/.test(E.getST().mineLog.at(-1).c);   // the game only sacks after a league match, and an old save knows the week but not the day
      while(n++<300&&(G.view('career').club.apps-from<k||G.view('pending')||!weekend())){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('next')}};
    go(5);const ST=E.getST(),c=E.club(ST.me.cl),season=ST.season;E.sack(c,E.R('a'),'');go(4);E.sack(c,E.R('b'),'');go(3);assert.equal(ST.season,season,'the test needs all its games in one season');
    const want=byName(section(G.view('stats',{of:'club'}),'manager').rows);assert.ok(Object.keys(want).length>=3,Object.keys(want).join());
    const H=engine();assert.equal(H.load(JSON.stringify(forget(new Function(js+'\nreturn unpackSave')()(G.save())))),true);assert.deepEqual(byName(section(H.view('stats',{of:'club'}),'manager').rows),want);
  },
  'three seasons, with a save and load in the middle'(){
    const G=engine();assert.equal(G.view('season'),null);assert.equal(G.view('pending'),null);assert.equal(G.save(),null);
    plain(G.start({name:'Test Kid',nat:'England',pos:'ST',side:'R',arch:'Poacher',foot:'Right',ht:182,frame:'Athletic',tier:3,seed:'bridge'}),'start');
    toPro(G);
    let seasons=0,n=0,saved=0,sawLast=0,sawXi=0;
    while(seasons<3){
      const p=check(G,'season '+seasons+' step '+n,n%9===0||(G.view('season').pending==='offers'));n++;assert.ok(n<2000,'stuck');
      const s=G.view('season');if(s.last){sawLast++;assert.ok(s.recent.length)}
      if(G.view('team').xi.some(x=>x.me))sawXi++;
      if(p){if(p.type==='offers')seasons++;answer(G,p,stay);continue}
      if(!saved&&seasons===1&&s.stats.apps>3){
        saved=1;const text=G.save(),names=['season','team','career','league','pending'],before=names.map(x=>G.view(x)),H=engine();
        assert.equal(typeof text,'string');assert.equal(H.load(text),true);sameButAverages(names.map(x=>H.view(x)),before);
        const b=before[0],games=x=>x.recent.length&&JSON.stringify([x.last,x.stats,x.table]);H.act('next');const a=check(H,'after load')===null&&H.view('season');
        assert.ok(a,'a match, not a decision');assert.notEqual(games(a),games(b),'no match was played after loading');
      }
      G.act(n%5===0?'blk':n%7===0?'ssn':'next');
    }
    assert.ok(saved&&sawLast&&sawXi,'saved '+saved+' last '+sawLast+' xi '+sawXi);
    const c=G.view('career');assert.equal(c.seasons.length>=10,true);
    for(const r of c.seasons)assert.equal(!!r.clubId,r.club!=='Local club',r.club+' badge');   // academy and U18 seasons keep the club's badge
    assert.ok(c.attributes.every(a=>a.parts.length));
    assert.ok(G.view('league',{lg:0}).race.reduce((t,r)=>t+r.pct,0)<=105);
  },
  'a winger from academy to retirement, moving clubs'(){
    const G=engine();G.start({name:'Wide Man',nat:'Brazil',pos:'W',side:'L',arch:'random',foot:'Left',ht:174,frame:'Lean Wire',tier:2,seed:'wing'});toPro(G);
    let n=0,moves=0,talks=0;
    while(G.view('season').phase==='play'){
      const p=check(G,'winger '+n,n%25===0);assert.ok(++n<400,'stuck');
      if(!p){G.act('ssn');continue}
      if(p.type==='offers'){
        if(p.reinvention){assert.ok(p.reinvention.options.length);G.act(n%2?'rein':'reinx',{v:0});assert.equal(G.view('pending').reinvention,null);continue}
        for(const[k,a]of[['canPush','push'],['canAsk','ask'],['canCounter','ctr']]){const o=G.view('pending').options.find(x=>x[k]);if(o){G.act(a,{v:o.index});talks++;checkPending(G,'after '+a)}}
        G.act('cons');
        const q=G.view('pending'),no=q.options.find(o=>o.canReject);
        if(no&&q.options.length>2){G.act('rej',{v:no.index});assert.ok(!G.view('pending').options.some(o=>o.index===no.index),'rejected offer still listed');
          const age=G.view('season').player.age;G.act('acc',{v:no.index});assert.equal(G.view('season').pending,'offers','a rejected offer was accepted');assert.equal(G.view('season').player.age,age)}
        const o=G.view('pending').options,go=o.find(x=>x.kind==='retire')||o.find(x=>x.kind==='transfer'&&x.canAccept)||o.find(x=>x.canAccept);if(['transfer','loan'].includes(go.kind))moves++;
        G.act('acc',{v:go.index});continue}
      answer(G,p,stay);
    }
    assert.equal(G.view('season').phase,'retired');check(G,'retired',true);assert.ok(moves&&talks,'moves '+moves+' talks '+talks);
    const H=engine();assert.equal(H.load(G.save()),true);assert.equal(H.view('season').phase,'retired');
  },
  'a goalkeeper has no sub-attributes and trains the six groups'(){
    const G=engine();G.start({name:'Test Keeper',nat:'Spain',pos:'GK',ht:192,tier:1,seed:'gk'});toPro(G);
    const p=check(G,'keeper',true);assert.deepEqual(p.options.map(o=>o.key),['div','han','kic','ref','pos','phy']);assert.ok(p.options.every(o=>o.text));assert.deepEqual(G.view('season').focuses.map(x=>[x.name,x.options.length]),[[null,6]]);answer(G,p);G.act('blk');check(G,'keeper block');
  },
  'a clubless child can be saved and loaded'(){
    const G=engine();G.start({name:'Child',pos:'CM',seed:'c'});const H=engine();assert.equal(H.load(G.save()),true);check(H,'child',true);assert.equal(H.view('season').player.clubId,null);
  },
  'only the listed actions exist, and one that does not fit the moment changes nothing'(){
    const G=engine();for(const a of['reset','sdel','toString','constructor',''])assert.throws(()=>G.act(a),/Unknown action/);
    for(const a of['yr','next','acc'])G.act(a,{v:0});   // no career yet
    G.start({name:'A',pos:'CB',seed:'x'});
    const names=['yr','next','blk','ssn','cont','acad','sign','focus','acc','rej','ctr','push','ask','cons','rein','reinx','read','promo','sim'],same=(ok,why)=>{const s=G.save();for(const a of names)if(!ok.includes(a))for(const d of[undefined,{},{v:0},{v:99},{v:'fin'},{v:'junk'}])plain(G.act(a,d),a);assert.equal(G.save(),s,why)};
    same(['yr'],'childhood');while(!G.view('pending'))G.act('yr');
    same(['acad','sign'],'academy');const s=G.save();G.act('acad',{v:99});assert.equal(G.save(),s);G.act('sign');while(!G.view('pending'))G.act('yr');
    G.act('promo');same(['cont','focus'],'training');const t=G.save();G.act('focus',{v:'junk'});assert.equal(G.save(),t);G.act('cont');G.act('blk');assert.equal(G.view('pending'),null);same(['next','blk','ssn','sim','focus','read'],'after a review');
  },
  'the last match and recent matches carry badges and full competition names'(){
    const G=engine();G.start({name:'Badge',nat:'England',pos:'ST',tier:3,seed:'bridge'});toPro(G);
    const ids=Object.values(JSON.parse(rd('data/logos.json'))).concat(JSON.parse(rd('data/euro.json')).clubs.map(c=>c[2])),comps=new Set();let n=0,club=0,nation=0,u18=0;
    while((!club||!nation||!u18||comps.size<4)&&n++<400){
      const p=G.view('pending');if(p){answer(G,p,stay);continue}
      G.act('next');const s=G.view('season'),l=s.last;if(!l||!s.recent.length)continue;
      const r=s.recent[0],opp=r.home?[l.away,l.awayId]:[l.home,l.homeId];
      assert.deepEqual([r.opp,r.oppId],opp);assert.equal(r.comp,l.comp);comps.add(l.comp.split(' · ')[0]);
      assert.ok(!/^(PL|CH|LL|BL|SA|F1|L1E|L2E) · /.test(l.comp),'short league name: '+l.comp);
      if(/ U18$/.test(l.home)){u18++;assert.ok(ids.includes(l.homeId)&&ids.includes(l.awayId),l.home+' badge')}
      else if(/^England · /.test(l.comp)){nation++;assert.deepEqual([l.homeId,l.awayId],[null,null])}
      else{club++;assert.ok(ids.includes(l.homeId)&&ids.includes(l.awayId),l.home+' v '+l.away+' badges')}
    }
    assert.ok(club&&nation&&u18,'club '+club+' nation '+nation+' u18 '+u18);
  },
  'the season screen has its texts ready'(){
    const G=engine();G.start({name:'Words',nat:'England',pos:'ST',tier:3,seed:'bridge'});assert.equal(G.view('season').when,'Age 7');toPro(G);
    const saw=new Set(),notes=new Set(),yous=new Set();let n=0;
    while(n++<260){
      const p=G.view('pending');if(p){answer(G,p,stay);continue}
      G.act('next');const s=G.view('season'),l=s.last,me=s.table.find(x=>x.me);if(!l)continue;
      if(s.player.role!=='Youth team'&&me.p)assert.match(s.when,new RegExp('^20\\d\\d/\\d\\d · Matchday '+me.p+' of (38|34|46)$'));
      assert.match(s.fitness,/^(\d\d%|Injured, \d+ matchdays? out|Suspended)$/);assert.ok(s.league);
      const goals=h=>l.scorers.filter(x=>x.home===h).reduce((t,x)=>t+x.text.match(/\d+(\+\d+)?'/g).length,0);   // minutes, because O'Neill has an apostrophe too
      if(!/ U18$/.test(l.home))assert.deepEqual([goals(true),goals(false)],[l.hg,l.ag],l.comp+' '+JSON.stringify(l.scorers));
      for(const x of l.scorers)assert.match(x.text,/^\S.* \d+(\+\d+)?'(, \d+(\+\d+)?')*$/);
      assert.ok(!/Matchday|^PL/.test(l.title),l.title);assert.match(l.status,/^(Full time|After extra time|.+ won on penalties)$/);
      assert.equal(l.rating===null,/bench|missed|did not|not in the squad/.test(l.you),l.you);
      saw.add(l.title.split(' · ')[0]);notes.add(s.recent[0].note);yous.add(l.you.replace(/\d+/,'n'));
    }
    for(const t of['Premier League','FA Cup'])assert.ok([...saw].includes(t),[...saw].join(', '));
    assert.ok([...saw].some(t=>/^England (World Cup|Euro) qualifier$/.test(t)),[...saw].join(', '));
    for(const t of['U18 League · not in the squad','Premier League · sub','Premier League · started'])assert.ok(notes.has(t),[...notes].join(', '));
    assert.ok([...notes].some(t=>/^England (World Cup|Euro) qualifier · started$/.test(t)),[...notes].join(', '));
    for(const t of['You were not in the squad','You came on for n minutes','You played n minutes','You played the whole match'])assert.ok(yous.has(t),[...yous].join(', '));
    const f=G.view('season').focuses;assert.deepEqual(f.map(x=>x.name),['Pace','Shooting','Passing','Dribbling','Defending','Physical']);
    assert.ok(f.flatMap(x=>x.options).some(o=>o.label==='Finishing'));
  },
  'the match report: every goal, line-up, stat and rating adds up'(){
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Report',nat:'England',pos:'W',side:'L',tier:3,seed:'report'});
    assert.equal(G.view('match'),null,'a child has no matches');toPro(G);
    const saw=new Set(),clock=m=>{const[a,b]=m.replace("'",'').split('+').map(Number);return a+(b||0)/100};let n=0,played=0;
    while(n++<900&&(played<330||!saw.has('off You go off injured'))){
      const p=G.view('pending');if(p){answer(G,p,stay);continue}
      if(G.view('season').phase!=='play')break;
      G.act('next');const s=G.view('season'),l=s.last;if(!l||!s.recent.length)continue;played++;
      const m=plain(G.view('match',{key:l.report}),'match '+l.comp),at=l.comp+' '+l.home+' v '+l.away;shape(m,SHAPE.match,'match');
      assert.deepEqual(m.score,Object.assign({},l,{title:l.comp}),at);assert.deepEqual(G.view('match'),m,'without a key it is the last match');
      assert.equal(s.recent[0].report,l.report);assert.ok(s.recent.length<=14);assert.equal(new Set(s.recent.map(x=>x.report)).size,s.recent.length);
      // the timeline
      const goals=m.events.filter(e=>e.kind==='goal'),end=goals[goals.length-1];
      assert.deepEqual([goals.filter(e=>e.home).length,goals.filter(e=>!e.home).length],[l.hg,l.ag],at);if(end)assert.equal(end.score,l.hg+'–'+l.ag);
      assert.equal(goals.filter(e=>e.me&&e.title==='Report (you)').length,l.goals,at);assert.equal(goals.filter(e=>e.text==='Assist: Report (you)').length,l.assists,at);
      for(const e of m.events)assert.equal(e.assisted,e.text==='Assist: Report (you)',at);
      // my goals and assists, the same in the list and in the line-up
      assert.deepEqual([s.recent[0].goals,s.recent[0].assists],[l.goals,l.assists],at);if(l.goals||l.assists)saw.add(l.goals&&l.assists?'both':l.goals?'only goals':'only assists');
      const own=st().hist[0].sd?[l.ag,l.hg]:[l.hg,l.ag];assert.equal(l.result,/ won on penalties$/.test(l.status)?l.status.startsWith((st().hist[0].sd?l.away:l.home)+' won')?'W':'L':own[0]>own[1]?'W':own[0]<own[1]?'L':'D',at);
      const did=[l.goals&&l.goals+(l.goals>1?' goals':' goal'),l.assists&&l.assists+(l.assists>1?' assists':' assist')].filter(Boolean).join(' · ')||null;
      for(const x of m.teams.flatMap(t=>t.men)){assert.equal(x.did,x.me?did:null,at);if(x.did)assert.ok(x.text.startsWith(x.did+' · '),x.text)}
      for(let i=0;i<m.events.length;i++){const e=m.events[i];assert.match(e.minute,/^\d+(\+\d+)?'$/);assert.ok(e.at>=0&&e.at<=1);if(i){assert.ok(e.at>=m.events[i-1].at,'out of order');assert.ok(clock(e.minute)>=clock(m.events[i-1].minute),at+' '+e.minute)}saw.add(e.kind+(e.kind==='off'?' '+e.title:''))}
      assert.deepEqual(m.ticks.map(t=>t.label),/pen|extra/.test(l.status)&&m.ticks.length===4?["0'",'HT','FT','AET']:["0'",'HT','FT']);if(l.status==='After extra time')assert.equal(m.ticks.length,4);
      assert.equal(m.on===null,l.rating===null);if(m.on)assert.ok(m.on.from>=0&&m.on.to<=1&&m.on.from<m.on.to);
      assert.equal(m.events.some(e=>e.kind==='on'),/came on/.test(l.you),l.you);
      // the line-ups
      assert.deepEqual(m.teams.map(t=>[t.name,t.home,t.clubId]),[[l.home,true,l.homeId],[l.away,false,l.awayId]]);
      for(const[i,t]of m.teams.entries()){
        assert.equal(t.men.filter(x=>!x.sub).length,11,at);const total=re=>t.men.reduce((a,x)=>a+Number((re.exec(x.text)||[0,0])[1]),0);
        assert.equal(total(/(\d+) goals?\b/),i?l.ag:l.hg,at);
        for(const x of t.men){assert.match(x.text,/^(\d+ goals? · )?(\d+ assists? · )?Overall \d+ · \d+ minutes?( · (On|Off) \d+(\+\d+)?')*$/);if(x.sub)assert.match(x.text,/ On /);if(x.id!==null){const v=G.view('player',{id:x.id,name:x.name});assert.ok(v&&v.name===x.name,x.name)}}
        if(t.clubNo!==null)assert.equal(G.view('club',{id:t.clubNo}).name,t.name.replace(/ U18$/,''));
      }
      const me=m.teams.flatMap(t=>t.men).filter(x=>x.me);assert.equal(me.length,l.rating===null?0:1);if(me.length){assert.equal(me[0].rating,l.rating);assert.equal(me[0].pos,'LW');assert.equal(me[0].id,null)}
      // my own numbers
      assert.equal(m.mine===null,l.rating===null,at);
      if(m.mine){const v=Object.fromEntries(m.mine.top.concat(m.mine.rest).map(x=>[x.label,x.value]));assert.deepEqual(Object.keys(v),['Shots','On target','xG','xA','Key passes','Passes completed','Dribbles completed']);
        assert.ok(+v.Shots>=+v['On target']&&+v['On target']>=l.goals&&+v['Key passes']>=l.assists,at);assert.match(v.xG,/^\d\.\d\d$/);for(const k of['Passes completed','Dribbles completed']){const[a,b]=v[k].split(' of ').map(Number);assert.ok(a<=b,k+' '+v[k])}}
      // the team stats
      const stat=k=>m.stats.find(x=>x.label===k);assert.deepEqual(m.stats.map(x=>x.label),['Possession','Shots','Shots on target','Expected goals','Corners','Fouls','Yellow cards']);
      assert.equal(parseInt(stat('Possession').home)+parseInt(stat('Possession').away),100);assert.match(stat('Expected goals').home,/^\d\.\d\d$/);assert.ok(+stat('Shots on target').home>=l.hg&&+stat('Shots on target').away>=l.ag);
      for(const x of m.stats)assert.ok(x.share>=0&&x.share<=100);
      // the rating
      assert.equal(m.breakdown===null,l.rating===null);assert.equal(m.verdict===null,l.rating===null);
      if(m.breakdown){
        const b=m.breakdown,num=t=>Number(t.replace('−','-'));assert.deepEqual(b.rows.map(x=>x.label),['Impact','Shooting','Passing','Dribbling','Defending']);assert.equal(b.rating,l.rating);
        const sum=6.5+b.rows.reduce((t,x)=>t+num(x.points),0)+(b.extra?num(b.extra):0);assert.ok(Math.abs(Math.min(10,Math.max(3,sum))-l.rating)<.13,at+' '+sum+' is not '+l.rating);
        for(const x of b.rows){assert.ok(Math.abs(num(x.shown)-x.score)<.006);assert.match(x.sum,/^[+−]\d\.\d\d × \d+% × [34]$/)}
        saw.add(b.extra?'standout':'usual');assert.ok(m.verdict.name&&m.verdict.text.endsWith('.'));
      }
      assert.ok(m.best.rating>=(l.rating||0));if(m.best.me)saw.add('best');
      for(const w of m.warnings)saw.add(w.replace(/: .+, about \d+ weeks?/,''));
      saw.add(l.comp.split(' · ')[0]);if(m.ticks.length===4)saw.add('extra time');
    }
    for(const t of['goal','only goals','only assists','both','on','off You are taken off','off You go off injured','Injury.','standout','usual','best','extra time','U18 League','Premier League','FA Cup'])assert.ok(saw.has(t),t+' never seen: '+[...saw].join(', '));
    // an older report stays the same match while new ones are played, and goes once it is no longer kept
    const key=G.view('season').last.report,old=G.view('match',{key});let i=0;
    while(i<3){const p=G.view('pending');if(p){answer(G,p,stay);continue}G.act('next');i++}
    assert.deepEqual(G.view('match',{key}).score,old.score);assert.equal(G.view('match',{key:'gone'}),null);
    // a save from before the line-ups and stats were kept
    Object.assign(st().hist[0],{lu:null,ts:null,len:null,iv:null,motm:null});const bare=plain(G.view('match'),'bare');shape(bare,SHAPE.match,'match');assert.deepEqual([bare.teams.map(t=>t.men.length),bare.stats,bare.best],[[0,0],[],null]);
    const H=engine();assert.equal(H.load(G.save()),true);assert.deepEqual(H.view('match',{key}).score,old.score);
  },
  'my numbers in a match are those of my position, and add up to the season'(){
    for(const[pos,want]of[['GK',['Saves','Goals conceded','Passes completed']],['CB',['Tackles','Interceptions','Passes completed','Dribbles completed']],['DM',['Tackles','Interceptions','Passes completed','Dribbles completed']],['CM',['Shots','On target','xG','xA','Key passes','Passes completed','Dribbles completed']]]){
      const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Mine',nat:'England',pos,tier:3,seed:'mine'});toPro(G);let n=0,seen=0,was=null;const sum={},key={Saves:'sv',Tackles:'tk',Interceptions:'ic',Shots:'sh','On target':'sot','Key passes':'kp'};
      while(n++<200&&!(G.view('pending')&&G.view('pending').type==='offers')){
        const p=G.view('pending');if(p){answer(G,p,stay);continue}
        G.act('next');const m=G.view('match');if(!m||!m.mine||m.score.report===was)continue;was=m.score.report;const all=m.mine.top.concat(m.mine.rest);assert.deepEqual(all.map(x=>x.label),want,pos);seen++;
        for(const x of all)if(key[x.label])sum[key[x.label]]=(sum[key[x.label]]||0)+ +x.value;
        if(pos==='GK'&&m.on.from===0&&m.on.to===1){const home=m.teams[0].men.some(x=>x.me);assert.equal(+all[1].value,home?m.score.ag:m.score.hg,'goals conceded')}
      }
      const ss=st().me.ss,total=k=>Object.values(ss).reduce((t,x)=>t+(x&&x[k]||0),0);assert.ok(seen>5,pos+' '+seen);for(const k in sum)assert.equal(sum[k],total(k),pos+' '+k);
    }
  },
  'an offer says how it compares with now, and a career that is over keeps its page'(){
    const G=engine();assert.match(G.view('about').text,/Wikipedia, CC BY-SA/);G.start({name:'Offers',nat:'Brazil',pos:'W',side:'L',tier:2,seed:'wing'});toPro(G);const saw=new Set();let n=0;
    while(G.view('season').phase!=='retired'){
      assert.ok(++n<400,'stuck');const p=G.view('pending');assert.equal(G.view('season').legacy,null);if(!p){G.act('ssn');continue}if(p.type!=='offers'){answer(G,p,stay);continue}
      const wage=G.view('career').contract.wage,look=()=>{for(const o of G.view('pending').options){
        const v=Object.fromEntries(o.more.map(x=>[x.label,x.value]));if(o.kind==='retire'){assert.deepEqual(o.more,[]);continue}
        const[a,b]=v['Rank among their earners'].match(/^(\d+)\w\w of (\d+)$/).slice(1).map(Number);assert.ok(a>=1&&a<=b);
        const w=v['Change in wage'];assert.equal(w!==undefined,!!wage&&o.kind!=='keep'&&!(o.kind==='return'&&o.wage===wage&&w===undefined),o.kind);if(w&&w!=='None'){assert.match(w,/^[+−]€[\d.]+k a week \([+−]\d+%\)$/);assert.equal(w[0],o.wage>wage?'+':'−');assert.ok(Math.abs(+w.match(/€([\d.]+)/)[1]-Math.abs(o.wage-wage))<.06);saw.add(w[0])}
        assert.equal('They can spend'in v,o.kind==='transfer');if(v['Bids so far']){const L=v['Bids so far'].replace(' (their limit)','').split(', ');assert.equal(L[L.length-1],o.fee);assert.equal(v['Bids so far'].includes('limit')&&o.canPush,false);saw.add(L.length>1?'bids':'bid')}
      }};
      look();const push=G.view('pending').options.find(o=>o.canPush);if(push){G.act('push',{v:push.index});look()}
      const o=G.view('pending').options;G.act('acc',{v:(o.find(x=>x.kind==='retire')||{index:stay(G.view('pending'))}).index});
    }
    for(const x of['+','−','bid','bids'])assert.ok(saw.has(x),x+' never seen');
    const x=G.view('season').legacy,c=G.view('career'),f=Object.fromEntries(x.stats.concat(x.facts).map(y=>[y.label,+y.value]));shape(x,SHAPE.season.legacy[1],'legacy');
    assert.deepEqual([f.Games,f.Goals,f.Assists,f.Caps,f.Trophies],[c.club.apps,c.club.goals,c.club.assists,c.country.caps,c.trophies.filter(t=>t.kind==='trophy').reduce((t,y)=>t+y.count,0)]);assert.ok(f['Peak overall']>=c.ovr&&f.Seasons>10&&x.tier);
    const H=engine();assert.equal(H.load(G.save()),true);assert.deepEqual(H.view('season').legacy,x,'gone after closing the app');
  },
  'the touch map: my goals and assists are on it, and a wide player is on his own flank'(){
    let missed=0;
    for(const[pos,side]of[['W','L'],['FB','R'],['GK'],['CM']]){
      const G=engine(),mid=[];G.start({name:'Map',nat:'England',pos,side,tier:pos==='CM'?1:3,seed:'map2'});toPro(G);let n=0,seen=0,goals=0;
      while(n++<400&&(seen<50||pos==='CM'&&!missed)){
        const p=G.view('pending');if(p){answer(G,p,stay);continue}
        G.act('next');const l=G.view('season').last,m=G.view('match'),t=m.touches,at=pos+' '+l.home+' v '+l.away;assert.equal(t===null,l.rating===null,at);if(!t){missed++;continue}seen++;
        const mine=m.events.filter(e=>e.kind==='goal'&&e.me);assert.deepEqual(t.goals.map(x=>x.minute),mine.filter(e=>!e.assisted).map(e=>e.minute),at);assert.deepEqual(t.assists.map(x=>x.minute),mine.filter(e=>e.assisted).map(e=>e.minute),at);goals+=t.goals.length;
        for(const x of t.touches.concat(t.goals,t.assists,t.shots))assert.ok(x.x>=0&&x.x<=100&&x.y>=0&&x.y<=64,at+' '+JSON.stringify(x));
        assert.ok(t.touches.length>=8&&t.touches.length<=100);assert.equal(t.side,side||null);
        assert.deepEqual(t.facts.map(x=>x.label),pos==='GK'?[]:['Touches in the final third','Touches in the box']);
        mid.push(t.touches.reduce((a,x)=>a+x.y,0)/t.touches.length);assert.deepEqual(G.view('match').touches,t,'the map changes when it is opened again');
      }
      assert.ok(seen>=20,pos+' '+seen+' played');if(pos==='W')assert.ok(goals);
      // attacking to the right, his left is the top
      if(side)assert.ok(mid.every(y=>side==='L'?y<32:y>32),pos+' '+side+' on the wrong flank');
    }
    assert.ok(missed,'never saw a match he missed');
  },
  'the shot map: every club shot of the season, with my goals, and those of the last match'(){
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Shot',nat:'England',pos:'ST',tier:3,seed:'report'});assert.equal(G.view('season').shots,null,'a child has none');toPro(G);
    const sum=k=>['lg','cup','eu'].reduce((a,x)=>a+st().me.ss[x][k],0),saw=new Set();let n=0;
    while(n++<220){
      const p=G.view('pending');if(p){answer(G,p,stay);continue}
      if(G.view('season').phase!=='play')break;
      G.act('next');const s=G.view('season'),m=s.shots,l=st().last;if(st().me.role==='youth'){assert.equal(m,null,'U18 shots are not kept');saw.add('youth');continue}
      const all=m.groups[0],rest=m.groups.slice(1);assert.deepEqual(m.groups.map(g=>g.key),['all','box','out','head']);
      assert.deepEqual([all.shots,all.goals],[m.shots.length,m.shots.filter(x=>x.goal).length]);assert.equal(all.shots,sum('sh'));assert.equal(all.goals,sum('g'));assert.equal(m.missing,0);
      for(const g of rest){const L=m.shots.filter(x=>x.kind===g.key);assert.deepEqual([g.shots,g.goals],[L.length,L.filter(x=>x.goal).length]);assert.equal(g.rate,g.shots?(g.goals/g.shots*100).toFixed(1)+'%':null)}
      assert.equal(rest.reduce((a,g)=>a+g.shots,0),all.shots);
      for(const x of m.shots){assert.ok(x.x>=0&&x.x<=100&&x.y>=0&&x.y<=62);const box=x.y<=17&&x.x>=22&&x.x<=78;assert.equal(box,x.kind!=='out')}
      const last=m.shots.filter(x=>x.last),club=l.st&&!/^U18 |^England · |^World Cup|^European Champ/.test(l.c);
      assert.equal(last.length,club?l.st.sh:0,l.c);assert.equal(last.filter(x=>x.goal).length,club?l.st.g:0,l.c);
      saw.add(club?(l.st.g?'scored':l.st.sh?'missed':'no shot'):l.st?'country':'not played');
    }
    for(const t of['youth','scored','missed','country','not played'])assert.ok(saw.has(t),t+' never seen: '+[...saw].join(', '));
    const K=engine();K.start({name:'Keeper',nat:'Spain',pos:'GK',tier:3,seed:'gk'});toPro(K);assert.equal(K.view('season').shots,null,'a goalkeeper has none');
  },
  "the Ballon d'Or race: goals and assists, and my own place when I am further down"(){
    const saw=new Set();
    for(const[tier,seed]of[[3,'report'],[1,'bridge'],[0,'race']]){
      const{G,race}=new Function(js+'\nreturn{G:GAME,race}')();G.start({name:'Racer',nat:'England',pos:'ST',tier,seed});toPro(G);
      for(let n=0;n<900&&saw.size<3;n++){
        const p=G.view('pending');if(p){answer(G,p,stay);continue}
        if(G.view('season').phase!=='play')break;
        G.act('next');if(n%7)continue;
        const R=G.view('league',{tab:'leaders'}).race,all=race(),mine=all.findIndex(x=>x.me)+1;if(!R.length)continue;
        assert.deepEqual(R.slice(0,30).map(x=>x.rank),R.slice(0,30).map((_,i)=>i+1));assert.equal(R.length,Math.min(30,all.length)+(mine>30?1:0));
        for(const x of R){const y=x.rank?all[x.rank-1]:all[mine-1];assert.deepEqual([x.name,x.goals,x.assists,x.me],[y.n,y.g,y.a,!!y.me]);assert.equal(x.pct===null,x.rank===0)}
        assert.deepEqual(R.filter(x=>x.me).map(x=>x.rank),mine?[mine>30?0:mine]:[]);saw.add(!mine?'not in it':mine>30?'further down':'top ten');
      }
    }
    for(const t of['not in it','further down','top ten'])assert.ok(saw.has(t),t+' never seen: '+[...saw].join(', '));
  },
  'the Young Player race: under 21 in the top divisions, the shortlist share the chances, and my own place'(){
    const saw=new Set();
    for(const[tier,seed]of[[3,'report'],[1,'bridge'],[0,'race'],[3,'race'],[3,'race2'],[3,'race3']]){
      if(saw.size===4)break;
      const{G,st,club,top}=new Function(js+'\nreturn{G:GAME,st:()=>ST,club,top:NTOP}')();G.start({name:'Racer',nat:'England',pos:'ST',tier,seed});toPro(G);
      for(let n=0;n<900&&saw.size<4;n++){
        const p=G.view('pending');if(p){answer(G,p,stay);continue}
        if(G.view('season').phase!=='play')break;
        G.act('next');if(n%7)continue;
        const R=G.view('league',{lg:0,tab:'leaders'}).young,me=st().me,men=st().W.pl.filter(p=>p.cl>=0&&p.age<=20&&p.ap>=3&&club(p.cl).lg<top),mine=me.age<=20&&me.ss.lg.ap>=3&&club(me.cl).lg<top;
        const others=R.filter(x=>!x.me);assert.equal(R.length,Math.min(25,men.length+mine)+(R.some(x=>x.me&&x.rank===0)?1:0));
        assert.deepEqual(R.slice(0,25).map(x=>x.rank),R.slice(0,25).map((_,i)=>i+1));
        for(const x of others){const y=men.find(p=>p.id===x.id);assert.ok(y,x.name+' is too old, or not in a top division');assert.deepEqual([x.name,x.club,x.goals,x.assists],[y.n,shown(club(y.cl).name),y.g,y.a])}
        for(const x of R)assert.equal(x.pct===null,x.rank===0);
        if(R.length){const c=R.filter(x=>x.pct!==null).map(x=>x.pct);assert.ok(Math.abs(c.reduce((a,b)=>a+b)-100)<=Math.max(4,c.length/2),c.join());assert.deepEqual(c,c.slice().sort((a,b)=>b-a))}
        assert.equal(R.filter(x=>x.me).length,mine?1:0);const i=R.find(x=>x.me);if(i)assert.deepEqual([i.id,i.name,i.goals,i.assists],[null,'Racer',me.ss.lg.g,me.ss.lg.a]);
        if(me.age>20&&R.length)saw.add('too old');else if(R.length)saw.add(!mine?'not in it':i.rank===0?'further down':'top eight');
      }
    }
    for(const t of['not in it','further down','top eight','too old'])assert.ok(saw.has(t),t+' never seen: '+[...saw].join(', '));
  },
  'the trophy grid: one tile for each trophy, awards of a kind together, the biggest first'(){
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Winner',nat:'England',pos:'ST',tier:3,seed:'bridge'});toPro(G);assert.deepEqual(G.view('career').trophies,[]);
    const me=st().me,hon=(t,...L)=>me.hon.push(...L.map(s=>({t,s,c:'Arsenal'}))),aw=(t,...L)=>me.aw.push(...L.map(s=>({t,s})));
    hon('League One','2026/27');hon('Championship','2027/28');hon('Coupe de France','2033/34');hon('FA Cup','2028/29','2030/31');hon('Europa League','2028/29');hon('Bundesliga','2034/35');hon('Premier League','2029/30','2030/31');
    hon('European Championship','2027/28');hon('World Cup','2029/30');hon('Champions League','2030/31','2031/32','2034/35');hon('A cup nobody knows','2025/26');
    aw('PL Golden Boot','2029/30','2031/32');aw('BL Golden Boot','2034/35');aw('PL Player of the Season','2030/31');aw('Golden Boy','2027/28');aw('Kopa Trophy','2027/28');aw("Ballon d'Or: #4",'2028/29');aw("Ballon d'Or",'2030/31','2031/32');
    const T=plain(G.view('career'),'trophies').trophies,of=k=>T.filter(t=>t.kind===k);shape(G.view('career'),SHAPE.career,'career');
    assert.deepEqual(of('trophy').map(t=>t.name),['Champions League','World Cup','European Championship','Premier League','Bundesliga','Europa League','FA Cup','Coupe de France','Championship','League One','A cup nobody knows']);
    assert.deepEqual(of('award').map(t=>t.name),["Ballon d'Or",'Kopa Trophy','Golden Boy','Golden Boot','Player of the Season'],'fourth place is not a prize');
    assert.equal(new Set(T.map(t=>t.name)).size,T.length,'the same trophy twice');assert.equal(of('trophy').reduce((n,t)=>n+t.count,0),me.hon.length);assert.equal(of('award').reduce((n,t)=>n+t.count,0),me.aw.length-1);
    for(const t of T)assert.equal(t.won.reduce((n,x)=>n+x.seasons.length,0),t.count,t.name);
    const one=n=>T.find(t=>t.name===n).won;assert.deepEqual(one('Champions League'),[{league:null,seasons:['2030/31','2031/32','2034/35']}]);
    assert.deepEqual(one('Golden Boot'),[{league:'Premier League',seasons:['2029/30','2031/32']},{league:'Bundesliga',seasons:['2034/35']}]);assert.deepEqual(one('Player of the Season'),[{league:'Premier League',seasons:['2030/31']}]);
  },
  'his season next to the player he competes with: totals, both per 90, nothing without a number'(){
    const{G,st,xv}=new Function(js+'\nreturn{G:GAME,st:()=>ST,xv}')(),of={ST:['Goals','Assists','Shots','Key passes','Dribbles'],CB:['Tackles','Interceptions','Duels won','Passes','Goals'],GK:['Saves','Clean sheets','Passes']},K={Goals:'g',Assists:'a',Shots:'sh','Key passes':'kp',Dribbles:'dr',Tackles:'tk',Interceptions:'ic','Duels won':'duw',Passes:'pc',Saves:'sv','Clean sheets':'cs'};
    for(const pos in of){
      G.start({name:'Same',nat:'England',pos,tier:3,seed:'bridge'});assert.equal(G.view('season').compare,null,'a child');toPro(G);let n=0,saw=new Set();
      while(n++<60){
        const p=G.view('pending');if(p){answer(G,p,stay);continue}
        const s=G.view('season'),c=s.compare,me=st().me,y=me.role==='youth',my=k=>y?me.ss.yth[k]||0:['lg','cup','eu'].reduce((t,x)=>t+(me.ss[x][k]||0),0),per=(v,m)=>{const x=v/m*90;return x.toFixed(x<9.995?2:1)};
        assert.deepEqual([c.games,c.minutes],[my('ap'),my('mn')]);if(!c.minutes){assert.deepEqual(c.rows,[]);saw.add('none')}
        const man=c.rival&&(y?st().u18.sq:st().W.clubs[me.cl].sq.map(i=>st().W.pl[i])).find(x=>x.n===c.rival.full);if(c.rival){assert.equal(man.mn,c.rival.minutes);assert.equal(man.pos,pos);saw.add('rival')}
        assert.deepEqual(c.rows.map(r=>r.label),of[pos].filter(l=>c.rows.some(r=>r.label===l)));
        for(const r of c.rows){const k=K[r.label];assert.equal(r.total,String(my(k)));assert.equal(r.per,per(my(k),c.minutes));if(r.his!=null)assert.equal(r.his,per(['g','a','cs'].includes(k)?man[k]:xv(man,k),man.mn));
          assert.equal(r.best,r.his==null||r.his===r.per?null:+r.per>+r.his?0:1);assert.ok(+r.total||+r.his,'a row with nothing in it: '+r.label);saw.add(r.best)}
        G.act('next');
      }
      for(const k of['none','rival',0,1])assert.ok(saw.has(k),pos+' never: '+k);
    }
  },
  'the inbox and the headlines: what the game wrote, how much of it is unread, and reading it'(){
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();assert.equal(G.view('inbox'),null);G.act('read',{v:'all'});   // no career yet
    G.start({name:'Mail',nat:'England',pos:'W',side:'L',arch:'random',tier:3,seed:'b8'});assert.deepEqual(G.view('inbox'),{unread:0,messages:[],decisions:[]});assert.deepEqual([G.view('season').unread,G.view('season').news],[0,[]]);toPro(G);   // the seed: a career in which everything looked for below happens, a new manager included
    const FROM={club:'Club',national:'National team',medical:'Medical staff',agent:'Your agent'},when=/^20\d\d\/\d\d( · Week [1-9]\d*)?$/,kinds=new Set(),news=new Set(),said=new Set(),counted=new Set(),MATTERS=['Your agent: transfer interest','Your agent: you are a free agent','Contract not renewed','Injury: ','Lasting damage: ','Senior call-up: ',': squad named',"You're in the first team",'New manager: ',' winners',' winners!'];let seasons=0,n=0,last=0;
    while(seasons<4){
      assert.ok(++n<900,'stuck');const s=G.view('season'),v=plain(G.view('inbox'),'inbox '+n);shape(v,SHAPE.inbox,'inbox');shape(s,SHAPE.season,'season');
      const cup=t=>shown(t).replace(/League Cup/g,'Carabao Cup').replace(/EFL Trophy/g,"Jersey Mike's Trophy");   // shown by the season's name
      assert.deepEqual(v.messages.map(m=>[m.id,m.title,m.text]),st().inbox.map(m=>[m.id,cup(m.title),cup(m.body)]));assert.equal(v.unread,v.messages.filter(m=>m.unread).length);const matter=v.messages.filter(m=>m.unread&&MATTERS.some(t=>m.title.startsWith(t)||m.title.endsWith(t)));assert.equal(s.unread,matter.length,'the badge');assert.deepEqual(s.mail.map(m=>m.id),matter.slice(0,3).map(m=>m.id));
      for(const m of v.messages){const t=MATTERS.find(t=>m.title.startsWith(t)||m.title.endsWith(t));counted.add(t||'not counted')}
      for(const m of v.messages){assert.equal(m.from,FROM[m.kind],m.kind);assert.match(m.when,when);assert.ok(!/potential|ceiling|wonderkid/i.test(m.title+m.text),m.text);kinds.add(m.kind);if(m.id>last)assert.ok(m.unread,'a new message is already read')}
      last=Math.max(last,...v.messages.map(m=>m.id));
      assert.deepEqual(s.news.map(x=>x.text),(st().news||[]).map(x=>cup(x.t)));for(const x of s.news){assert.match(x.when,when);news.add(x.kind)}
      for(const d of v.decisions){assert.match(d.when,when);assert.ok(!d.text.includes('/wk'),d.text);said.add(d.text.split(' ')[0])}
      const p=G.view('pending');if(p){if(p.type==='offers'){seasons++;G.act('cons')}answer(G,p,stay)}else G.act(n%3?'next':'blk');
    }
    assert.deepEqual([...kinds].sort(),Object.keys(FROM).sort());for(const k of['hat','big','tr','mg'])assert.ok(news.has(k),k+' never seen: '+[...news]);assert.ok(said.has('Met')&&said.size>1,[...said].join(', '));
    for(const k of['Your agent: transfer interest','Injury: ',"You're in the first team",'New manager: ','not counted'])assert.ok(counted.has(k),k+' never seen: '+[...counted].join(', '));
    // one by one, then all together; anything that is not a message changes nothing
    const v=G.view('inbox'),one=v.messages[2];assert.ok(v.unread>5);assert.deepEqual(plain(G.view('message',{id:String(one.id)}),'message'),one);
    assert.deepEqual(G.act('read',{v:one.id}),{phase:'play',pending:G.view('season').pending,note:null});
    const w=G.view('inbox');assert.deepEqual(w.messages.filter((m,i)=>m.unread!==v.messages[i].unread).map(m=>m.id),[one.id]);assert.equal(w.unread,v.unread-1);
    const same=G.save();for(const x of[undefined,null,one.id,0,-1,1e6,'x','toString'])G.act('read',{v:x});assert.equal(G.save(),same);for(const o of[{},{id:1e6},{id:'x'}])assert.equal(G.view('message',o),null);
    const H=engine();assert.equal(H.load(same),true);assert.deepEqual(H.view('inbox'),w,'what was read is unread again after loading');
    G.act('read',{v:'all'});assert.equal(G.view('season').unread,0);assert.ok(G.view('inbox').messages.every(m=>!m.unread));
  },
  'past winners: every competition and prize on the list, with badges, and the cup of this season'(){
    const G=engine();G.start({name:'Past',nat:'England',pos:'ST',tier:3,seed:'bridge'});toPro(G);
    const{names}=G.view('winners'),seen={cup:0,title:0};
    for(const name of names){const v=plain(G.view('winners',{name}),name);shape(v,SHAPE.winners,'winners');if(v.cup)seen.cup++;if(v.rows.some(r=>r.title==="FIFA Ballon d'Or"))seen.title++}
    assert.ok(seen.cup>10&&seen.title===1,JSON.stringify(seen));
    assert.ok(G.view('league').cupNames.some(c=>c.country==='England'&&c.names.includes('Carabao Cup')));
  },
  'the career screen has its texts ready'(){
    const G=engine();G.start({name:'Words',nat:'England',pos:'W',side:'L',arch:'random',tier:3,seed:'career1'});
    let c=G.view('career');assert.deepEqual([c.when,c.name,c.about,c.country],['Age 7','Words','Left winger · Age 7',{name:'England',badge:null,caps:0,goals:0,assists:0,cleanSheets:null,avg:null,since:null,status:null}]);toPro(G);
    let n=0,capped=0;const awards=new Set();
    while(G.view('season').phase==='play'){
      assert.ok(++n<400,'stuck');c=G.view('career');const s=G.view('season'),played=c.seasons.filter(x=>x.ovr!==null).length;
      assert.equal(c.when,c.seasons[0].season+' · Season '+played);assert.equal(c.about,'Left winger · '+c.style+' · Age '+s.player.age);
      assert.equal(c.country.avg===null,c.country.caps===0);if(c.country.caps){capped++;assert.ok(c.country.avg>=3&&c.country.avg<=10,c.country.avg)}
      for(const t of c.trophies)if(t.kind==='award')for(const w of t.won)awards.add((w.league||'')+' '+t.name);
      const p=G.view('pending');if(!p)G.act('ssn');else if(p.type==='offers'){const r=p.options.find(o=>o.kind==='retire');G.act('acc',{v:r?r.index:stay(p)})}else answer(G,p,stay);
    }
    c=G.view('career');assert.match(c.when,/^Retired at \d+$/);assert.ok(capped&&c.country.assists>0,JSON.stringify(c.country));
    assert.ok([...awards].some(x=>/^Premier League (Golden Boot|Player of the Season)$/.test(x)),[...awards].join(', '));
  },
  'career page: every season has its age, overall and trophies, and only the current one has its own stats'(){
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Line',nat:'England',pos:'ST',tier:3,seed:'demo'});
    const child=G.view('career');assert.deepEqual([child.position,child.injured,child.moves,child.seasons,child.contract],['Striker',null,[],[],{until:null,wage:null,free:false}]);
    G.act('yr');assert.equal(G.view('career').seasons[0].ovr,null,'a child has an overall');toPro(G);
    const status=new Set(),num=x=>+x.replace('–','0');let n=0,won=0,free=0;
    const look=()=>{
      const c=G.view('career'),me=st().me,L=c.seasons.filter(r=>r.ovr!==null),rows=me.rows.filter(r=>!r.youth);shape(plain(c,'career'),SHAPE.career,'career');
      assert.equal(L[0].ovr,me.ovr,'the newest point is not his overall');assert.deepEqual(L.slice(1).map(r=>[r.season,r.age,r.ovr]),rows.slice(0,rows.length-(L.length===rows.length?1:0)).reverse().map(r=>[r.s,r.age,r.ovr]));
      assert.ok(L.every((r,i)=>!i||L[i-1].age===r.age+1),'ages');assert.ok(c.peak>=Math.max(...L.map(r=>r.ovr)));
      const flat=c.seasons.flatMap(r=>r.trophies.map(t=>[t.kind,t.name,t.league,r.season].join())).sort();assert.deepEqual(flat,c.trophies.flatMap(t=>t.won.flatMap(w=>w.seasons.map(s=>[t.kind,t.name,w.league,s].join()))).sort());won=flat.length;
      assert.deepEqual(L.map(r=>r.stats!==null),L.map((_,i)=>i===0&&G.view('season').phase==='play'),'stats of a season that is not the current one');
      if(L[0].stats){
        const s=Object.fromEntries(L[0].stats.map(x=>[x.label,x.value]));assert.deepEqual(Object.keys(s),['Starts','Minutes','Goals per 90','Assists per 90','Expected goals (xG)','Expected assists (xA)','Key passes','Pass accuracy']);
        const own=(L[0].groups||[]).filter(g=>g.name===null).flatMap(g=>g.rows),mins=own.reduce((t,x)=>t+x.minutes,0);assert.equal(num(s.Minutes.replace(',','')),mins);assert.ok(num(s.Starts)<=L[0].apps);
        assert.equal(s['Goals per 90'],mins?(L[0].goals*90/mins).toFixed(2):'–');assert.equal(s['Pass accuracy']==='–',!mins);
      }
      status.add(c.country.status);assert.equal(c.country.status===null,G.view('season').phase!=='play');if(c.contract.free)free++;
      return c;
    };
    while(G.view('season').phase==='play'){
      assert.ok(++n<400,'stuck');look();const p=G.view('pending');
      if(!p)G.act('ssn');else if(p.type==='offers'){const r=p.options.find(o=>o.kind==='retire');G.act('acc',{v:r?r.index:stay(p)})}else answer(G,p,stay);
    }
    const c=look();assert.ok(won&&c.seasons.filter(r=>r.ovr!==null).length>=19);for(const x of['Not eligible yet','Not selected','In the squad','First choice'])assert.ok(status.has(x),x+' never seen: '+[...status]);assert.ok(free,'never out of contract');
    st().phase='play';st().pend=null;st().me.inj=1;assert.equal(G.view('career').injured,'Injured, 1 matchday out');
  },
  'career page: a save from before all this fills the line straight away, and looking changes nothing'(){
    const G=engine();G.start({name:'Old',nat:'England',pos:'ST',tier:3,seed:'demo'});toPro(G);for(let i=0;i<20;i++){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('ssn')}
    const H=engine();assert.equal(H.load(JSON.stringify(forget(unpack(G.save())))),true);const pick=c=>c.seasons.map(r=>[r.season,r.age,r.ovr,r.club,r.trophies]);
    const before=H.save();assert.deepEqual(pick(H.view('career')),pick(G.view('career')));assert.ok(pick(H.view('career')).filter(r=>r[2]!==null).length>5);assert.equal(H.save(),before);
  },
  'career page: a goalkeeper gets saves and goals let in'(){
    const G=engine();G.start({name:'Keeper',nat:'Spain',pos:'GK',ht:192,tier:3,seed:'gk'});toPro(G);
    const now=()=>G.view('career').seasons[0],say=r=>Object.fromEntries(r.stats.map(x=>[x.label,x.value]));assert.equal(say(now())['Save percentage'],'–');let full=0;
    for(let i=0,seen=0;i<60&&seen<4;i++){
      const p=G.view('pending');if(p){if(p.type==='offers'){seen++;const r=now(),s=say(r);assert.deepEqual(Object.keys(s),['Starts','Minutes','Saves','Saves per 90','Goals conceded','Save percentage','Pass accuracy']);
        if(r.apps>10){full++;const sv=+s.Saves,ga=+s['Goals conceded'];assert.ok(sv>0&&ga>0);assert.equal(s['Save percentage'],Math.round(sv/(sv+ga)*100)+'%')}}answer(G,p,stay)}else G.act('ssn');
    }
    assert.ok(full);
  },
  'career page: the moves, with the club that owned him, and none that did not happen'(){
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Mover',nat:'England',pos:'ST',tier:3,seed:'bridge'});toPro(G);assert.deepEqual(G.view('career').moves,[]);
    const mv=(s,k,from,to,fee)=>({s,k,from,to,fee});
    // lent out twice in a row to the same club, then to another, back, lent again and bought by that club; then sold, and free
    st().me.moves=[mv('2027/28','loan','Arsenal','Leeds United',0),mv('2028/29','loan','Leeds United','Leeds United',0),mv('2029/30','loan','Leeds United','Everton',0),mv('2030/31','return','Everton','Arsenal',0),mv('2031/32','loan','Arsenal','Everton',0),
      mv('2032/33','transfer','Everton','Everton',12.5),mv('2033/34','transfer','Everton','Chelsea',.4),mv('2036/37','transfer','Chelsea','Fulham',0)];
    const same=G.save();assert.deepEqual(plain(G.view('career'),'moves').moves.map(m=>[m.season,m.from,m.to,m.kind,m.fee]),[['2036/37','Chelsea','Fulham','transfer','Free'],['2033/34','Everton','Chelsea','transfer','€400k'],['2032/33','Arsenal','Everton','transfer','€13M'],
      ['2031/32','Arsenal','Everton','loan',null],['2030/31','Everton','Arsenal','return',null],['2029/30','Arsenal','Everton','loan',null],['2027/28','Arsenal','Leeds United','loan',null]]);
    assert.equal(G.save(),same);
    // and a real career that says yes to everybody
    const H=engine();H.start({name:'Mover',nat:'Brazil',pos:'W',side:'L',tier:2,seed:'wing'});toPro(H);const went=[];let n=0;
    while(H.view('season').phase==='play'&&++n<400){
      const p=H.view('pending');if(!p){H.act('ssn');continue}if(p.type!=='offers'){answer(H,p,stay);continue}
      const go=p.options.find(x=>x.kind==='retire')||p.options.find(x=>x.kind==='transfer'&&x.canAccept)||p.options.find(x=>x.kind==='loan'&&x.canAccept)||p.options[stay(p)];
      const was=H.view('season').player.club;H.act('acc',{v:go.index});if(go.kind==='transfer'||go.kind==='loan'&&go.club!==was)went.unshift([go.club,go.kind,go.kind==='loan'?null:go.fee||'Free']);
    }
    const all=H.view('career').moves;assert.ok(went.length>2,went.length+' moves');assert.deepEqual(all.filter(m=>m.kind!=='return').map(m=>[m.to,m.kind,m.fee]),went);assert.ok(all.every(m=>m.from!==m.to));
  },
  'market value: a point for each senior season and one for now, at the prices of the year, and none made up for an old save'(){
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Worth',nat:'England',pos:'ST',tier:3,seed:'chase',startYear:'2013'});toPro(G);
    let n=0;while(n++<200&&st().me.rows.filter(r=>!r.youth).length<2){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('ssn')}
    const v=G.view('career').values;assert.ok(v.length>=2);assert.equal(new Set(v.map(x=>x.season)).size,v.length);
    for(const r of st().me.rows)delete r.v;assert.ok(G.view('career').values.length<=1,'old seasons have no value');
  },
  'style, market value and peak ages, with the hidden potential kept hidden'(){
    const{G,pot}=new Function(js+'\nreturn{G:GAME,pot:v=>{const o=ST.me.pa;ST.me.pa=v;return o}}')();G.start({name:'Secret',nat:'England',pos:'W',side:'L',arch:'random',tier:2,seed:'pot'});
    assert.equal(G.view('career').style,null,'a random style is not known before the coaches report');toPro(G);
    const c=G.view('career');assert.ok(c.style);assert.match(c.value,/^€\d+(\.\d)?[Mk]$/);
    assert.deepEqual(c.peaks.map(x=>x.label),['Physical','Output','Technical','Football IQ']);
    for(const p of c.peaks)assert.ok(p.from>=16&&p.from<=p.to&&p.to<=43,p.label+' '+p.from+'-'+p.to);
    // change only the potential, in place: no screen may show a difference. Under 23 is when the engine's own value moves with it
    const seen=pa=>{const old=pot(pa),v=['season','team','league','career','pending','match','inbox'].map(x=>G.view(x));pot(old);return v};
    for(let i=0;i<7;i++){
      const age=G.view('season').player.age;assert.deepEqual(seen(98),seen(70),'potential shows at '+age);
      while(G.view('season').player.age===age){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('ssn')}
    }
  },
  'every club can be reached by browsing, and every player from his club'(){
    const G=engine();assert.equal(G.view('browse'),null);G.start({name:'Browser',nat:'England',pos:'W',side:'L',tier:3,seed:'bridge'});toPro(G);G.act('cont');for(let i=0;i<9;i++)if(G.view('pending'))answer(G,G.view('pending'),stay);else G.act('next');
    const b=G.view('browse');assert.equal(b.summary,'324 clubs across 16 divisions');
    assert.deepEqual(b.countries.map(x=>[x.key,x.text]),[['England','Premier League down to League Two'],['Spain','La Liga, La Liga 2, Primera Federación'],['Germany','Bundesliga, 2. Bundesliga, 3. Liga'],['Italy','Serie A, Serie B'],['France','Ligue 1, Ligue 2, Ligue 3']]);
    assert.deepEqual(b.europe.map(x=>[x.name,x.text]),[['Champions League','League phase'],['Europa League','League phase'],['Conference League','League phase']]);
    const seen=new Set(),men=new Set();
    for(const{key}of b.countries)for(const g of G.view('place',{key}).groups)for(const c of g.clubs){
      const v=G.view('club',{id:c.id});seen.add(c.id);assert.equal(v.name,c.name);assert.ok(v.summary.startsWith(g.name),v.summary);
      assert.match(c.text,/^\d+(st|nd|rd|th) · \d+ points?$/);assert.ok(v.summary.endsWith(c.text),v.summary+' / '+c.text);
      for(const m of v.squad)if(!m.me)men.add(m.id);
      for(const m of v.squad.slice(0,2)){const p=G.view('player',{id:m.id,name:m.name});assert.equal(p.club.id,c.id);assert.equal(p.facts.find(x=>x.label==='Overall').value,String(m.ovr))}
      assert.ok(v.results.length&&v.next.length===3);
      const r=v.results[0],o=G.view('club',{id:r.id}).results[0];assert.deepEqual([o.id,o.gf,o.ga,o.home],[c.id,r.ga,r.gf,!r.home],'both clubs tell the same story');
    }
    assert.equal(seen.size,324);assert.ok(men.size>7000,men.size+' players');
    for(const x of['ucl','uel','uecl'])for(const c of G.view('place',{key:x}).groups[0].clubs)assert.ok(c.id>=1000||seen.has(c.id));
    // my own row leads to my own page, and only my club has me
    const me=G.view('search',{q:'browser'}).players.find(x=>x.me);assert.equal(me.id,null);assert.equal(me.job,'Left winger');
    const mine=G.view('player',{name:'Browser'});assert.equal(mine.me,true);const c=G.view('club',{id:mine.club.id});assert.equal(c.me,true);
    assert.equal(c.squad.filter(x=>x.me).length,G.view('season').player.role==='Youth team'?0:1);
    // somebody who is not there
    for(const o of[{id:1e6},{id:-1},{id:'x'},{id:3,name:'Nobody'},{name:'Nobody'}])assert.equal(G.view('player',o),null,JSON.stringify(o));
    for(const o of[{},{id:1e6},{id:'x'}])assert.equal(G.view('club',o),null);for(const o of[{},{key:'Mars'},{key:'toString'}])assert.equal(G.view('place',o),null);
  },
  "nobody's page, and nothing else on Search, gives away a hidden potential"(){
    const{G,pots,kids}=new Function(js+'\nreturn{G:GAME,pots:f=>{const L=ST.W.pl.filter(p=>p&&p.cl>=0).concat(ST.me),o=L.map(p=>p.pa);L.forEach(p=>p.pa=f);return()=>L.forEach((p,i)=>p.pa=o[i])},kids:()=>ST.W.pl.filter(p=>p&&p.cl>=0&&p.age<22).slice(0,400).map(p=>p.id)}')();
    G.start({name:'Secret',nat:'England',pos:'W',side:'L',arch:'random',tier:2,seed:'pot'});toPro(G);G.act('cont');G.act('blk');
    const ids=kids();assert.ok(ids.length>300);
    const seen=pa=>{const back=pots(pa),v=ids.map(id=>G.view('player',{id})).concat([G.view('player',{}),G.view('search',{q:'a'}),G.view('browse'),G.view('place',{key:'England'})],[0,50,200].map(id=>G.view('club',{id})));back();return v};
    assert.deepEqual(seen(98),seen(60));assert.ok(!/potential|ceiling|wonderkid|prospect/i.test(JSON.stringify(seen(98))));
  },
  "a page left open does not turn into somebody else's when its player stops"(){
    const{G,swap}=new Function(js+'\nreturn{G:GAME,swap:id=>{ST.W.pl[id].n="New Man"}}')();G.start({name:'Old',pos:'ST',tier:3,seed:'x'});toPro(G);
    const p=G.view('search',{q:'saka'}).players[0];assert.ok(G.view('player',{id:p.id,name:p.name}));swap(p.id);
    assert.equal(G.view('player',{id:p.id,name:p.name}),null);assert.equal(G.view('player',{id:p.id}).name,'New Man');
  },
  'the choices for a new player work before a career exists, and every one can be started'(){
    const G=engine(),c=plain(G.view('choices'),'choices'),O=[{key:'s',label:'s',text:'s?'}];
    shape(c,{nations:O,positions:[{key:'s',label:'s',sides:O,styles:O}],feet:O,builds:O,height:{from:'n',to:'n'},talents:O,eras:O,defaults:{name:'s',nat:'s',pos:'s',side:'s',arch:'s',foot:'s',ht:'n',frame:'s',tier:'s',startYear:'s'}},'choices');
    const d=c.defaults,has=(l,k)=>l.some(x=>x.key===k),pos=c.positions.find(p=>p.key===d.pos);
    assert.ok(has(c.nations,d.nat)&&has(c.feet,d.foot)&&has(c.builds,d.frame)&&has(c.talents,d.tier)&&has(c.eras,d.startYear)&&has(pos.styles,d.arch)&&d.ht>=c.height.from&&d.ht<=c.height.to,'a default is not on its own list');
    assert.deepEqual(c.positions.filter(p=>p.sides.length).map(p=>p.key),['FB','W']);assert.deepEqual(c.eras.map(e=>e.key),['2026','2013']);
    for(const p of c.positions){
      assert.deepEqual([p.styles[0].key,p.styles[0].label],['random','Surprise me']);
      for(const s of p.styles){assert.ok(s.text,s.label);const r=plain(G.start(Object.assign({},d,{pos:p.key,arch:s.key,seed:'c'})),'start');assert.deepEqual(r,{phase:'youth',pending:null,note:null});assert.equal(G.view('career').style,s.key==='random'?null:s.key)}
    }
    for(const t of c.talents)for(const f of c.feet)G.start(Object.assign({},d,{tier:t.key,foot:f.key,seed:'t'}));
    assert.deepEqual(G.view('choices'),c,'the choices change once a career exists');
  },
  'a left-footed winger and a goalkeeper turn professional as chosen'(){
    const G=engine(),d=G.view('choices').defaults;
    G.start(Object.assign({},d,{name:'Lefty',nat:'Netherlands',pos:'W',side:'L',arch:'Inside Forward',foot:'Left',ht:174,frame:'Lean Wire',tier:'2',seed:'lw'}));toPro(G);
    const s=JSON.parse(unpack(G.save())).me;assert.deepEqual([s.name,s.nat,s.foot,s.ht,s.frame,s.tier,s.sd],['Lefty','Netherlands','Left',174,'Lean Wire','Wonderkid','L']);
    assert.equal(G.view('season').player.pos,'LW');assert.equal(G.view('career').style,'Inside Forward');
    G.start(Object.assign({},d,{name:'Keeper',pos:'GK',arch:'Sweeper Keeper',ht:195,tier:'3',seed:'gk2'}));toPro(G);
    assert.equal(G.view('season').player.pos,'GK');assert.equal(G.view('career').style,'Sweeper Keeper');
  },
  'a 2013 start turns professional in 2013/14 among the real squads'(){
    const G=engine();G.start(Object.assign({},G.view('choices').defaults,{startYear:'2013',tier:'3',seed:'old'}));toPro(G);
    assert.match(G.view('season').when,/^2013\/14 · /);assert.match(G.view('pending').title,/^2013\/14/);
    assert.equal(G.view('search',{q:'Lionel Messi'}).players[0].club,'Barcelona');answer(G,G.view('pending'));G.act('ssn');assert.match(check(G,'2013').title,/^2013\/14/);
  },
  'every action says what came of it'(){
    const G=engine(),seen={},act=(a,v)=>{const b=G.view('pending'),r=plain(G.act(a,{v}),a);if(r.note)(seen[a]=seen[a]||[]).push(r.note);return[r.note,b,G.view('pending')]};
    for(const[seed,re]of[['n7','rein'],['n6','reinx']]){
    G.start({name:'Notes',nat:'England',pos:'W',side:'L',tier:2,arch:'random',seed});
    for(let n=0;n<600&&G.view('season').phase!=='retired';n++){
      const p=G.view('pending');if(!p){const role=G.view('season').player.role,note=act(G.view('season').phase==='youth'?'yr':'blk')[0],s=G.view('season');assert.equal(!!note,!!s.check&&s.player.role!==role&&!s.promotion,'role change');continue}
      if(p.type==='academy'){assert.match(act('sign')[0],/^You joined .+ Academy\.$/);continue}
      if(p.type!=='offers'){assert.equal(act('cont')[0],null);continue}
      if(p.reinvention){assert.ok(act(re,0)[0]);continue}
      const go=(flag,a)=>{const o=G.view('pending').options.find(x=>x[flag]);if(!o)return;const[note,b,q]=act(a,o.index);assert.ok(note,a);if(a!=='rej')assert.equal(q.decisionsLeft,b.decisionsLeft-1);if(a==='rej'||/walked away|withdrew/.test(note))assert.ok(!q.options.some(x=>x.index===o.index))};
      go(...[['canPush','push'],['canAsk','ask'],['canCounter','ctr']][n%3]);
      if(G.view('pending').canAdvise){assert.ok(act('cons')[0]);go('canPush','push')}
      const left=G.view('pending');assert.equal(left.canAdvise,left.decisionsLeft>0);if(!left.canAdvise){assert.ok(!left.options.some(o=>o.canPush||o.canAsk||o.canCounter));assert.equal(act('cons')[0],null)}
      go('canReject','rej');
      const o=G.view('pending').options,to=o.find(x=>x.kind==='retire')||o.find(x=>x.kind==='transfer'&&x.canAccept)||o.find(x=>x.canAccept);assert.match(act('acc',to.index)[0],to.kind==='retire'?/^You retired at \d+\. Your legacy: .+\. \d+ games?, /:/^You .+\. €[\d.]+k a week, \d+ years?/);
    }
    assert.equal(G.view('season').phase,'retired');
    }
    assert.deepEqual(Object.keys(seen).sort(),['acc','ask','blk','cons','ctr','push','rej','rein','reinx','sign'].sort());
  },
  'a review does not stop the game: it leaves a card until the next match, and the training goes on'(){
    const G=engine();G.start({name:'Check',nat:'England',pos:'ST',tier:3,seed:'bridge'});toPro(G);G.act('focus',{v:'fin'});G.act('cont');let n=0;
    while(G.view('season').phase==='play'&&n<4){
      G.act('blk');if(G.view('pending'))break;n++;
      const s=G.view('season');assert.match(s.check.text,s.stats.apps?new RegExp('^You have played '+s.stats.apps+' games?, with '+s.stats.goals+' goals? and '+s.stats.assists+' assists?\\. Your overall '):/^You have not played (for the first team )?yet this season\. Your overall /);assert.equal(s.focus.key,'fin');
      assert.match(s.check.text,s.player.gain>0?/up by \d+/:s.player.gain<0?/down by \d+/:/the same as/);
      const H=engine();assert.equal(H.load(G.save()),true);assert.deepEqual(H.view('season').check,s.check,'the card is saved');H.act('focus',{v:s.focuses[1].options[0].key});assert.equal(H.view('season').check,null,'a new focus answers it');
      G.act('next');assert.ok(!G.view('season').check,'ignored');assert.equal(G.view('season').focus.key,'fin');
    }
    assert.equal(n,4);
    // a career saved at a review, by the website or an older app, opens with the card
    const E=new Function(js+'\nreturn{GAME,simTo,closePend,getST:()=>ST}')();E.GAME.start({name:'Old',pos:'ST',tier:3,seed:'bridge'});toPro(E.GAME);E.closePend();E.simTo(false);assert.equal(E.getST().pend.t,'block');
    const H=engine();assert.equal(H.load(JSON.stringify(E.getST(),(k,v)=>k[0]==='_'?undefined:v)),true);assert.equal(H.view('pending'),null);assert.ok(H.view('season').check);
  },
  'the first place in the first team is announced once, with what he did for the U18s'(){
    let after=0,straight=0,back=0;
    for(let i=0;i<14&&!(after>2&&back);i++){
      const G=engine();G.start({name:'Up',nat:'England',pos:['ST','CM','CB','W'][i%4],tier:i%4,seed:'up'+i});toPro(G);
      let sum={apps:0,goals:0,assists:0},was='Youth team',up=0,n=0;
      while(n++<400&&G.view('season').phase==='play'&&G.view('season').player.age<22){
        const p=G.view('pending'),s=G.view('season'),now=s.player.role;
        if(s.promotion&&!up){
          up=1;const m=G.view('inbox').messages.find(m=>m.title==="You're in the first team"),x=s.promotion;assert.ok(m&&m.unread);assert.equal(x.role,now);assert.equal(x.club,s.player.club);
          assert.deepEqual(x.u18,{apps:sum.apps,goals:sum.goals,assists:sum.assists});if(sum.apps)after++;else straight++;
          assert.ok(m.text.includes(x.ahead.length?x.ahead[0].name:'Nobody is ahead'));if(x.first)assert.ok(x.first.comp);
          const H=engine();assert.equal(H.load(G.save()),true);assert.ok(H.view('season').promotion,'it waits until it has been seen');
          G.act('promo');assert.equal(G.view('season').promotion,null);
        }else assert.ok(!s.promotion,'a second time');
        assert.ok(up||now==='Youth team','a place in the first team without a word');
        if(p){answer(G,p,stay);const r=G.view('season').player.role;if(up&&now!=='Youth team'&&r==='Youth team')back++;continue}
        const old=now,note=G.act('next').note,t=G.view('season');
        if(old==='Youth team'){const l=t.last;if(l&&/U18/.test(l.home+l.away)&&l.report!==was){was=l.report;sum.apps+=l.minutes?1:0;sum.goals+=l.goals;sum.assists+=l.assists}}
        else if(t.player.role==='Youth team'){back++;assert.match(note,/^You are back in the U18s/)}
      }
      assert.ok(up||n>=400||G.view('season').player.age>=22);
    }
    // sent back later on: a word about it, and no second welcome
    const E=new Function(js+'\nreturn{GAME,getST:()=>ST}')(),G=E.GAME;G.start({name:'Down',nat:'England',pos:'ST',tier:3,seed:'bridge'});toPro(G);
    while(G.view('season').player.role==='Youth team'){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('next')}G.act('promo');if(G.view('pending'))answer(G,G.view('pending'),stay);
    E.getST().me.brk={d:27,r:29,s:31};E.getST().me.cl=E.getST().W.clubs.slice().sort((a,b)=>b.base-a.base)[0].id;let note=null;for(let i=0;!note&&i<40;i++)note=G.act('blk').note;   // only a player short of the squad's standard goes back, so to the strongest club
    assert.match(note,/^You are back in the U18s at .+ for now\./);assert.equal(G.view('season').player.role,'Youth team');
    E.getST().me.brk={d:15,r:15,s:15};note=null;for(let i=0;!note&&!G.view('pending')&&i<40;i++)note=G.act('blk').note;assert.match(note,/^Your squad role changed from Youth team to /);assert.equal(G.view('season').promotion,null);
    console.log('     first team after the U18s '+after+', straight away '+straight+', sent back '+back);assert.ok(after>2);
  },
  'the last offer a free agent can take cannot be turned down or lost'(){
    const{G,free}=new Function(js+'\nreturn{G:GAME,free:()=>{const c=ST.W.clubs.filter(x=>x.id!==ST.me.cl).slice(0,2);ST.pend.rein=null;ST.pend.opts=c.map(x=>({k:"transfer",free:1,c:x.id,role:"starter",y:2,w:5,fee:0,sell:"ok"}))}}')();
    G.start({name:'Free',nat:'England',pos:'ST',tier:1,seed:'free'});toPro(G);G.act('cont');G.act('ssn');assert.equal(G.view('pending').type,'offers');free();
    assert.deepEqual(G.view('pending').options.map(o=>[o.canReject,o.canCounter]),[[true,true],[true,true]]);G.act('rej',{v:0});
    const[o]=G.view('pending').options;assert.deepEqual([o.index,o.canAccept,o.canReject,o.canCounter,o.canPush,o.canAsk],[1,true,false,false,false,false]);
    const s=G.save();for(const a of['rej','ctr','push','ask'])assert.equal(G.act(a,{v:1}).note,null);assert.equal(G.save(),s);G.act('acc',{v:1});assert.equal(G.view('pending').type,'training');
  },
  'a bad save is refused and the career in progress is kept'(){
    const G=engine();G.start({name:'Keep Me',pos:'AM',seed:'k'});const good=G.save();
    for(const t of[null,undefined,'','hello','{}','null','[]','{"me":{},"W":{}}','Z1:','Z1:zz:abc',good.slice(0,good.length>>1),{}])assert.equal(G.load(t),false,String(t).slice(0,20));
    assert.equal(G.save(),good);
const H=engine();assert.equal(H.load(unpack(good)),true,'the plain JSON file the website exports');assert.equal(H.view('season').player.name,'Keep Me');
  },
  'looking at the views does not change the career'(){
    const G=engine();G.start({name:'Look',pos:'FB',side:'R',tier:3,seed:'l'});toPro(G);G.act('cont');G.act('blk');const s=G.save();check(G,'look',true);assert.equal(G.save(),s);
  },
  'the team screen agrees with itself, for a starter, a substitute, a youth player and a retired one'(){
    const G=engine(),order=['ST','LW','AM','RW','DM','CM','LB','CB','CB','RB','GK'],saw={},want=['ahead','behind','youth','retired','injured','first','on course','short','No matches left this season'];
    G.start({name:'Team Man',nat:'England',pos:'W',side:'L',tier:3,seed:'team'});
    const child=G.view('team');assert.ok(child.empty.includes('academy'));assert.deepEqual([child.summary,child.spot,child.formation,child.ground,child.board],[null,null,null,null,null]);toPro(G);
    for(let n=0;n<700&&!want.every(k=>saw[k]);n++){
      const p=G.view('pending'),s=G.view('season'),t=G.view('team'),at='step '+n+' ',me=s.table.find(x=>x.me),youth=s.player.role==='Youth team',on=s.phase==='play';if(!t.youth)assert.ok(t.squad.every(p=>p.did===null),at+'a season line in the first team');assert.deepEqual([t.youth,t.inYouth],[on&&youth,on&&youth]);
      if(s.phase==='play'){assert.match(t.summary,me.p?/^.+ · \d+(st|nd|rd|th) · \d+ points?$/:/^.+ · Pre-season$/);if(me.p)assert.ok(t.summary.includes(' · '+me.pos)&&t.summary.includes(' · '+me.pts+' point'),at+t.summary)}
      assert.ok(t.ground&&t.board&&t.formation==='4-2-3-1');
      assert.deepEqual(t.xi.map(x=>x.pos),order);assert.deepEqual(t.xi.map(x=>x.line),[0,1,1,1,2,2,3,3,3,3,4]);assert.equal(t.xi[1].job,'Left winger');
      const mine=t.xi.filter(x=>x.me);assert.equal(t.squad.filter(x=>x.me).length,on?1:0,at+'squad');assert.ok(on||!mine.length,at+'line-up');
      // his chance to start, or why there is none; what the manager and the board think
      assert.equal(t.start===null,t.idle!==null,at);assert.equal(t.empty,null);
      if(t.start){
        const out=/^Injured|^Suspended/.test(s.fitness);if(out){assert.deepEqual([t.start.pct,t.start.status],[0,s.fitness],at);saw[s.fitness[0]==='I'?'injured':'suspended']=1}
        else assert.ok(t.start.pct>0&&t.start.pct<100,at+t.start.pct);
        const nx=s.next;if(t.start.oppNo!==null)assert.deepEqual([t.start.opp,t.start.oppId,t.start.place],[nx.opp,nx.oppId,nx.neutral?'Neutral ground':nx.home?'Home':'Away'],at);else saw.country=1;
        const before=G.save();G.view('team');assert.equal(G.save(),before);
      }else saw[t.idle]=1;
      assert.equal(t.trust===null,!on);if(t.trust)assert.ok(t.trust.value>=0&&t.trust.value<=99&&(t.trust.value>=75&&t.trust.word==='Trusts you off the bench'||t.trust.word===[[90,'Full trust'],[75,'Key man'],[60,'Trusted'],[40,'Neutral'],[0,'Doubtful']].find(x=>t.trust.value>=x[0])[1]),at+JSON.stringify(t.trust));
      assert.equal(t.target===null,t.youth);
      if(t.target){assert.equal(t.target.goal,t.board);if(t.target.ok===null){assert.equal(t.target.now,'No league matches played yet');saw.first=1}else{assert.match(t.target.now,/^\d+(st|nd|rd|th), (\d+ points? (behind|clear of|inside|from) .+|level on points with .+)$/);if(!youth)assert.ok(t.target.now.startsWith(me.pos+''),at+t.target.now);saw[t.target.ok?'on course':'short']=1}}
      if(s.phase==='retired'){assert.equal(t.spot,null);assert.equal(t.idle,'You have retired');saw.retired=1;break}
      if(t.spot){
        const[a,b]=t.spot.men,you=a.me?a:b,him=a.me?b:a;assert.ok(a.me!==b.me);assert.equal(you.name,'You');assert.equal(t.spot.verb,a.me?'start ahead of':'starts ahead of');
        assert.equal(mine.length,a.me?1:0,at+'the comparison and the line-up disagree');const row=k=>t.spot.rows.find(x=>x.label===k).values,my=a.me?0:1;assert.deepEqual(t.spot.rows.map(x=>x.label),['Overall','Average rating','Goals a game','Assists a game']);assert.equal(row('Overall')[my],String(s.player.ovr));for(const x of t.spot.rows){const v=x.values.map(y=>y==='–'?-1:+y);assert.equal(x.best,v[0]===v[1]?null:v[0]>v[1]?0:1,at+x.label)}
        if(!a.me)assert.deepEqual([t.xi[1].short,String(t.xi[1].ovr)],[him.name,row('Overall')[0]],at+'the man in my spot is not the one on the pitch');
        if(/^Injured|^Suspended/.test(s.fitness))assert.ok(b.me,at+'out, but starting');
        if(on)assert.equal(row('Goals a game')[my],s.stats.apps?(s.stats.goals/s.stats.apps).toFixed(2):'–',at);
        saw[youth?'youth':a.me?'ahead':'behind']=1;
      }
      for(const[k,f]of[['scorers','goals'],['assists','assists']]){const v=t[k].map(x=>x.value);assert.ok(v.length<=3&&v.every(x=>x>0));assert.deepEqual(v,t.squad.map(x=>x[f]).filter(x=>x>0).sort((x,y)=>y-x).slice(0,3),at+k)}
      for(const f of t.fixtures){assert.ok(!/^England · |^World Cup|^European Champ/.test(f.comp),at+f.comp);assert.equal(f.note,f.gf===null?f.comp.replace('U18 League · ',''):(f.neutral?'Neutral ground · ':f.home?'Home · ':'Away · ')+f.comp.replace(/^.+ · (Match(day)? \d+)$/,'$1'));if(/ · Final$/.test(f.comp)&&!/^(DFL|Supercopa)/.test(f.comp))assert.ok(f.neutral,at+f.comp)}
      if(p){const r=p.type==='offers'&&p.options.find(x=>x.kind==='retire');answer(G,p,r?()=>r.index:stay)}else G.act(n%3||s.player.age>22?'ssn':'next');
    }
    assert.deepEqual(want.filter(k=>!saw[k]),[]);
  },
  'no club plays more than three league games in a row at home or away, and every pair meets once at each ground'(){
    const{G,all}=schedule();G.start({name:'Fair',nat:'England',pos:'ST',tier:3,seed:'fair'});toPro(G);
    for(let y=0;y<3;y++){balanced(all());const at=G.view('season').player.age;while(G.view('season').player.age===at){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('ssn')}}
  },
  'in the European competitions no club has more than two league-phase games in a row at home or away, and every club has half of them at home'(){
    const{G,st}=schedule();G.start({name:'Europe',nat:'England',pos:'ST',tier:3,seed:'europe'});toPro(G);
    for(let y=0;y<3;y++){
      for(const k of['ucl','uel','uecl']){
        const{teams,lp:{fx}}=st().eu[k],at={},met=new Set(),N=k==='uecl'?6:8;assert.equal(teams.length,36);assert.equal(fx.length,N);
        fx.forEach((ms,r)=>{assert.equal(new Set(ms.flat()).size,36,k+' game '+(r+1)+': a club plays twice');for(const[h,a]of ms){at[h]=(at[h]||'')+'H';at[a]=(at[a]||'')+'A';met.add(Math.min(h,a)+'-'+Math.max(h,a))}});
        assert.equal(met.size,18*N,k+': a pair meets twice');
        for(const id of teams){assert.ok(!/HHH|AAA/.test(at[id]),k+': '+at[id]);const n=at[id].split('H').length-1;assert.equal(n,N/2,k+': home games')}
      }
      const age=G.view('season').player.age;while(G.view('season').player.age===age){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('ssn')}
    }
  },
  'a season saved before the fixtures were balanced keeps its fixtures until it ends'(){
    const{G,all,st}=schedule();G.start({name:'Old Save',nat:'England',pos:'ST',tier:3,seed:'oldfix'});toPro(G);
    const now=all();delete st().fxv;st()._fxs=null;const old=all();   // from here on this is a career from before fxv
    assert.deepEqual(old,now.map(L=>L.map(m=>m.map(([h,a],i)=>i%2?[a,h]:[h,a]))),'the old rule changed');
    for(let i=0;Object.keys(st().res[0]||{}).length<10;i++){assert.ok(i<200,'stuck');const p=G.view('pending');if(p)answer(G,p,stay);else G.act('next')}
    const text=G.save();assert.ok(!('fxv' in JSON.parse(unpack(text))));
    const H=schedule();assert.equal(H.G.load(text),true);assert.deepEqual(H.all(),old);
    const played=Object.entries(H.st().res[0]);assert.equal(played.length,10);
    for(const[w,ms]of played)assert.deepEqual(ms.map(m=>[m[0],m[1]]),old[0][w-1],'round '+w);
    const y=H.st().season;while(H.st().season===y){const p=H.G.view('pending');if(p)answer(H.G,p,stay);else{assert.deepEqual(H.all(),old);H.G.act('ssn')}}
    const next=H.all();balanced(next);const K=schedule();assert.equal(K.G.load(H.G.save()),true);assert.deepEqual(K.all(),next,'the new fixtures changed after a save and load');
  },
  'only the next cup round is listed, because later ones are not drawn'(){
    const G=engine();G.start({name:'Cup',pos:'ST',tier:1,seed:'cup'});toPro(G);let n=0,seen=0;
    while(G.view('season').player.role==='Youth team'){const p=G.view('pending');assert.ok(++n<60,'never left the youth team');if(p)answer(G,p,stay);else G.act('ssn')}
    for(let i=0;i<40;i++){
      const p=G.view('pending');if(p){if(p.type==='offers')break;answer(G,p,stay);continue}
      const F=G.view('team').fixtures.filter(x=>x.gf===null);
      for(const{draw:cup}of G.view('league',{tab:'cups'}).cups)if(cup&&cup.name!=='Champions League'){   // both legs of the round that has been drawn, and nothing after it
        const f=F.filter(x=>x.comp.startsWith(cup.name+' · '));if(!f.length)continue;
        seen++;assert.ok(f.length<=2&&f.every(x=>x.comp.replace(/ · (1st|2nd) leg$| replay$/,'')===cup.name+' · '+cup.round),f.map(x=>x.comp).join(', '));if(f.length===2)assert.match(f[0].comp,/1st leg$/);
      }
      G.act('next');
    }
    assert.ok(seen,'no cup fixture ever listed');
  },
  'the league screen: a line under every group of places, and the clubs above and below it really go there'(){
    const{G,where}=new Function('shown',js+'\nreturn{G:GAME,where:n=>{const c=ST.W.clubs.find(x=>shown(x.name)===n);return{lg:LGN[c.lg].n,eu:["ucl","uel","uecl"].find(k=>ST.eu[k].teams.includes(c.id))||null}}}')(shown);
    G.start({name:'Lines',nat:'England',pos:'ST',tier:3,seed:'bridge'});toPro(G);
    const ids=G.view('league').leagues.filter(l=>l.id<100).map(l=>l.id);
    // how many clubs each kind of place has: Champions League, Europa League, up, down
    // champions league, europa league, straight up, straight down, into the promotion play-offs, into a relegation play-off
    const want={'Premier League':[5,2,0,3,0,0],'La Liga':[5,2,0,3,0,0],'Bundesliga':[4,2,0,2,0,1],'Serie A':[4,2,0,3,0,0],'Ligue 1':[3,3,0,2,0,1],'Championship':[0,0,2,3,6,0],'La Liga 2':[0,0,2,4,4,0],'2. Bundesliga':[0,0,2,2,1,1],'Serie B':[0,0,2,0,6,0],'Ligue 2':[0,0,2,2,3,1],
      'League One':[0,0,2,4,4,0],'Primera Federación G1':[0,0,1,0,4,0],'Primera Federación G2':[0,0,1,0,4,0],'3. Liga':[0,0,2,0,1,0],'Ligue 3':[0,0,2,0,1,0],'League Two':[0,0,3,0,4,0]};
    for(let season=0;season<2;season++){
      while(G.view('season').pending!=='offers'){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('ssn')}
      const end=ids.map(lg=>G.view('league',{lg,tab:'table'}));
      for(const l of end){
        const n=z=>l.table.filter(x=>x.zone===z).length;
        // a cup winner from outside the division holds its Europa League place, so there is one line fewer in the table
        const eu=n('Europa League place'),got=[n('Champions League place'),eu===want[l.name][1]-1?want[l.name][1]:eu,n('Promotion place'),n('Relegation place'),n('Play-off place'),n('Relegation play-off place')];
        assert.deepEqual(got,want[l.name],l.name);
        assert.match(l.when,/^20\d\d\/\d\d · Matchday (\d+) of \1$/);assert.match(l.tableNote,/^(Lines mark|The line marks) /);
      }
      answer(G,G.view('pending'),stay);
      for(const l of end)for(const x of l.table){
        const now=where(x.club),tier=n=>G.view('league',{lg:ids[0],tab:'table'}).leagues.find(y=>y.name===n).tier,step=tier(now.lg)-tier(l.name);
        assert.ok((x.zone==='Play-off place'?[-1,0]:x.zone==='Relegation play-off place'?[0,1]:[x.zone==='Promotion place'?-1:x.zone==='Relegation place'?1:0]).includes(step),x.club+' '+x.zone+' of '+l.name+' moved '+step);
        if(x.zone==='Champions League place')assert.equal(now.eu,'ucl',x.club);if(x.zone==='Europa League place')assert.ok(now.eu,x.club);
      }
    }
  },
  'the league screen: where his club stands, the clubs from the top to three below it, the last five results and his own total'(){
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')(),saw=new Set(),pts=x=>x.pts;G.start({name:'Stand',nat:'England',pos:'ST',tier:3,seed:'bridge'});let l=G.view('league');assert.deepEqual([l.mine,l.you],[null,null]);toPro(G);
    const look=(q,cl)=>{
      l=G.view('league',q);const T=l.table,i=T.findIndex(x=>x.me),m=l.mine,at=l.name+' '+l.when+' '+cl+' ',eu=l.id>=100&&l.id<1000;
      for(const x of T){if(eu){assert.equal(x.form,null);continue}assert.match(x.form,/^[WDL]*$/);assert.equal(x.form.length,Math.min(5,x.p),at+x.club);if(x.p<=5)assert.deepEqual(['W','D','L'].map(c=>x.form.split(c).length-1),[x.w,x.d,x.l],at+x.club)}
      if(i<0||!T.some(x=>x.p)){assert.equal(m,null,at);saw.add(i<0?'elsewhere':'not started');return}
      const L=T.filter(x=>x.group===T[i].group),j=L.indexOf(T[i]);assert.deepEqual([m.pos,m.of,m.pts],[T[i].pos,L.length,T[i].pts]);
      assert.match(m.top,/^(\d+ points? (behind|clear of|inside|from) .+|level on points with .+)$/,at);assert.equal(m.next,null);saw.add(/^level/.test(m.top)?'level':/inside|from|title|relegation/.test(m.top)?'race':'neighbour');
      assert.equal(m.near.length,Math.min(j+4,L.length),at);assert.deepEqual(m.near.map(x=>x.club),L.slice(0,m.near.length).map(x=>x.club));assert.ok(m.near.some(x=>x.me));assert.deepEqual(m.near.map(pts),m.near.map(pts).sort((a,b)=>b-a));
      const g=l.leaders.goals.find(x=>x.me);if(g&&cl===me)assert.equal(g.value,l.you.goals,at);
    };
    let me;
    for(let n=0;n<34;n++){
      const p=G.view('pending');if(p){answer(G,p,stay);continue}
      me=st().me.cl;const lg=G.view('league',{tab:'table'}).id;look({},me);if(lg<1000)assert.equal(l.you.goals,(st().me.ss.lg||{g:0}).g);
      if(n%4===1){
        // from the place of every club of his league, and of the European ones
        const seats=G.view('league',{lg:lg%1000,tab:'table'}).table.map(x=>x.clubNo),eu=l.leagues.filter(x=>x.country==='Europe').map(x=>x.id);
        for(const id of seats){st().me.cl=id;look({lg:lg%1000},id)}
        for(const e of eu)for(const id of G.view('league',{lg:e,tab:'table'}).table.map(x=>x.clubNo).slice(0,40)){st().me.cl=id;look({lg:e,tab:'table'},id)}
        st().me.cl=me;look({lg:(lg%1000+1)%5},me);
      }
      G.act(n%8===7?'blk':'next');
    }
    for(const x of['not started','elsewhere','neighbour','race'])assert.ok(saw.has(x),x+' never seen: '+[...saw]);
    st().phase='retired';l=G.view('league');assert.deepEqual([l.mine,l.you],[null,null]);
  },
  'the chance to start for his country names the break, not an opponent'(){
    const{G,st}=new Function(js+'\nreturn{G:GAME,st:()=>ST}')();G.start({name:'Cap',nat:'Scotland',pos:'ST',tier:3,seed:'bridge'});toPro(G);const seen=new Set();
    for(let n=0;n<120;n++){const p=G.view('pending');if(p){answer(G,p,stay);continue}st().me.nr='starter';const x=G.view('team').start;if(x&&x.oppNo===null){assert.deepEqual([x.place,x.comp],['Scotland',null]);seen.add(x.opp);assert.ok(['International break','World Cup','European Championship'].includes(x.opp),x.opp)}G.act('next')}
    assert.ok(seen.has('International break'),[...seen].join());
    st().me.cl=-1;const t=G.view('team');assert.deepEqual([t.empty,t.start,t.trust,t.target],['You have no club at the moment.',null,null,null]);
  },
  'a goalkeeper is compared on clean sheets'(){
    const G=engine();G.start({name:'Hands',nat:'Spain',pos:'GK',tier:3,seed:'gk'});toPro(G);for(let i=0;i<12;i++){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('next');const t=G.view('team');if(t.spot)assert.deepEqual(t.spot.rows.map(x=>x.label),['Overall','Average rating','Clean sheets a game'])}
  },
  'the league screen: competitions in menu order, rounds to pick from, and the race'(){
    const G=engine();G.start({name:'Rounds',nat:'England',pos:'ST',tier:3,seed:'bridge'});
    assert.equal(G.view('league').name,'Premier League','before there is a club');toPro(G);
    while(G.view('pending')||G.view('season').player.role==='Youth team'||!G.view('season').table[0].p){const p=G.view('pending');if(p)answer(G,p,stay);else G.act(G.view('season').player.role==='Youth team'?'ssn':'blk')}
    const l=G.view('league'),s=G.view('season'),mine=l.leagues.find(x=>x.name===s.league);
    assert.equal(l.name,s.league);assert.equal(l.when,s.when);assert.equal(l.leagues[0].country,mine.country,'his own country comes first');assert.deepEqual(l.leagues.slice(-3).map(x=>x.name),['Champions League','Europa League','Conference League']);
    assert.deepEqual([...new Set(l.leagues.map(x=>x.country))].length,6);assert.equal(l.leagues.map(x=>x.country).filter((c,i,a)=>c!==a[i-1]).length,6,'each country in one piece');
    assert.equal(l.leagues.filter(x=>x.id<1000).length,19);const kids=l.leagues.filter(x=>x.id>=1000);assert.ok(kids.length>=5&&kids.length<=6&&kids.every(x=>x.name.startsWith('U18 ')));
    const done=l.table[0].p;assert.deepEqual([...new Set(l.matches.map(m=>m.round))],[done+1,done]);assert.deepEqual([l.rounds.length,l.rounds[0]],[(l.table.length-1)*2,{round:1,name:'Matchday 1'}]);
    for(const m of l.matches)assert.equal(m.played,m.hg!==null);
    for(const{id}of l.leagues){const v=G.view('league',{lg:id});for(const r of v.rounds){const m=G.view('league',{lg:id,tab:'matches',round:r.round}).matches;assert.ok(m.length&&m.every(x=>x.round===r.round&&x.name===r.name),v.name+' '+r.name)}}
    assert.ok(l.race.length&&l.race.every(x=>x.clubId));
  },
  'sim 3 and 10: the same matches as playing one at a time, stops early with the reason, and sums them up'(){
    const start=seed=>{const G=engine();G.start({name:'Sim',nat:'England',pos:'ST',tier:3,seed});toPro(G);return G};
    for(const n of[3,10]){
      const A=start('sim'+n),B=start('sim'+n);let p;while((p=A.view('pending'))){answer(A,p,stay);answer(B,B.view('pending'),stay)}
      const s=A.act('sim',{v:n}).sim;assert.equal(s.asked,n);assert.ok(s.played<=n&&s.results.length===s.played);
      if(s.played<n)assert.ok(s.reason,'stopped early without saying why');
      for(let i=0,seen=A.save();i<600&&B.save()!==seen;i++)B.act('next');
      assert.ok(B.save()===A.save(),"sim "+n+" is not the same as playing one at a time");assert.equal(s.goals,s.results.reduce((t,r)=>t+r.goals,0));assert.equal(B.act('next').sim,undefined);
    }
    const G=start('simend');let reasons=new Set();
    for(let i=0;i<40&&G.view('season').phase==='play';i++){const p=G.view('pending');if(p){answer(G,p,stay);continue}const s=G.act('sim',{v:10}).sim;if(s.reason)reasons.add(s.reason.replace(/\d+/,'n'))}
    assert.ok(reasons.has('The season is over.'),[...reasons].join(' | '));
  },
  'longer leader lists: thirty names, ties in one order, and his own place pinned under them when he is further down'(){
    const G=engine();G.start({name:'Lead',nat:'England',pos:'CB',tier:2,seed:'lead'});toPro(G);let pinned=0,full=0;
    for(let i=0;i<60;i++){const p=G.view('pending');if(p){answer(G,p,stay);continue}G.act('next');
      const l=G.view('league',{tab:'leaders'}).leaders;
      for(const k of['goals','assists']){assert.ok(l[k].length<=30);if(l[k].length===30)full++;const m=l.mine[k];if(m){pinned++;assert.ok(m.me&&m.rank>30&&m.value>=1);assert.ok(!l[k].some(x=>x.me))}}
      assert.deepEqual(G.view('league',{tab:'leaders'}).leaders,l);
    }
    assert.ok(full>0,'no list reached thirty');
  },
  'training progress: the focus and what changed in the last month and since August, without potential, and an old save says it starts now'(){
    const G=engine();G.start({name:'Train',nat:'England',pos:'CM',tier:3,seed:'train'});toPro(G);let moved=0;
    for(let i=0;i<50;i++){const p=G.view('pending');if(p){answer(G,p,stay);continue}G.act('next');const t=G.view('progress');if(!t)break;
      assert.ok(!/potential|ceiling/i.test(JSON.stringify(t)));for(const r of[...t.month.rows,...t.season.rows]){assert.equal(r.change,r.to-r.from);assert.ok(r.change)}moved+=t.season.rows.length}
    assert.ok(moved>0,'nothing ever changed');
    const s=JSON.parse(unpack(G.save())),H=engine();delete s.me.trk;assert.equal(H.load(JSON.stringify(s)),true);assert.equal(H.view('progress').month.note,'Tracking starts now.');
  },
  'the league screen: cups say how his club is doing, in every round of a season'(){
    const G=engine();G.start({name:'Cups',nat:'England',pos:'ST',tier:3,seed:'b5'});toPro(G);const said=new Set(),notes=new Set(),cups=new Set();let n=0;
    while(G.view('season').player.role==='Youth team'){const p=G.view('pending');if(p)answer(G,p,stay);else G.act('ssn')}
    for(let seasons=0;seasons<3&&n<400;n++){
      const club=G.view('season').player.club,l=G.view('league',{tab:'cups'});
      assert.deepEqual(l.cups.map(c=>c.name).sort(),['Carabao Cup','Champions League','Community Shield','Conference League','Europa League','FA Cup',"Jersey Mike's Trophy",'UEFA Super Cup']);
      assert.ok(l.cups.every(c=>c.rows.length&&(!c.draw||c.draw.name===c.name&&c.draw.ties.length)));
      for(const name of['FA Cup','Carabao Cup',"Jersey Mike's Trophy",'Community Shield']){
        const c=l.cups.find(c=>c.name===name),row=c.rows.find(x=>x.title===club)||c.rows.find(x=>x.title==='Winners'&&x.value===club&&(x.value='Winners'));
        if(name!=='Community Shield')assert.match(c.rows[0].value,/^\d of \d$/);assert.ok(row||name!=='FA Cup','every club of the country is in the FA Cup');if(!row)continue;
        assert.ok(!/the round \d/.test(row.value),row.value);assert.notEqual(row.value,'Not involved');cups.add(name+' '+row.value);if(/^0/.test(c.rows[0].value))assert.match(row.value,/^((Enters|Starts) in (the preliminary )?round( \d)?|Group \d+)$/);
      }
      for(const c of l.cups)for(const x of c.rows)said.add(x.title===club?'mine '+(x.text||'').replace(/\d+/g,'n').replace(/(point|game)s/g,'$1'):x.text?x.value:x.title.replace(/^\S+ clubs/,'clubs'));
      const eu=l.cups[0];if(eu.rows[0].title===club&&/league phase/i.test(eu.rows[0].text))assert.match(eu.rows[0].value,/^(\d+(st|nd|rd|th) of 36 in the league phase|Still in|Out|Not started)$/);
      for(const lg of[100,101,102])for(const m of G.view('league',{lg,tab:'matches'}).matches){if(m.note)notes.add(m.note.replace(/^.+ won/,'n won'));if(m.played&&m.hg===null)assert.equal(m.note,null)}
      const p=G.view('pending');if(p){if(p.type==='offers')seasons++;answer(G,p,stay);continue}
      for(let i=0;i<4&&!G.view('pending');i++)G.act('next');
    }
    for(const t of['Home','Away','Winners','clubs in the top 8','clubs still in','mine n point after n game'])assert.ok(said.has(t),t+' never shown: '+[...said].join(', '));
    for(const t of['After the first leg','On aggregate'])assert.ok(notes.has(t),[...notes].join(', '));
    for(const t of[/^FA Cup Through to/,/^FA Cup Out in/,/^Carabao Cup (Out in|Through to)/])assert.ok([...cups].some(x=>t.test(x)),[...cups].join(', '));
    const es=G.view('league',{lg:1,tab:'cups'});assert.deepEqual(es.cups.map(c=>c.name),['Champions League','Copa del Rey','Supercopa de España','Europa League','Conference League','UEFA Super Cup']);assert.ok(es.cups[0].rows.some(x=>x.title.startsWith('Spanish clubs')));
    assert.deepEqual(G.view('league',{lg:101,tab:'cups'}).cups.map(c=>c.name),['Europa League','UEFA Super Cup']);
  },
  'managers: a club does not bring back a manager it sacked in the last 3 seasons, other clubs can'(){
    const E=new Function(js+'\nreturn{GAME,sack,mgr,R,getST:()=>ST}')();E.GAME.start({name:'Boss',nat:'England',pos:'ST',tier:3,seed:'bridge'});toPro(E.GAME);
    const ST=E.getST(),g=E.R('managers'),from=new Map(),back=[];let elsewhere=0,later=0;
    for(let y=0;y<8;y++,ST.season++)for(let half=0;half<2;half++)for(const c of ST.W.clubs){   // everybody is sacked twice a season
      const old=E.mgr(c),his=from.get(old)||from.set(old,new Map()).get(old);his.set(c.id,ST.season);
      E.sack(c,g,'');const now=from.get(c.mgr);if(!now)continue;
      const s=now.get(c.id);if(s==null)elsewhere++;else if(ST.season-s<=3)back.push(`${c.name}: ${c.mgr}, sacked ${ST.season-s} seasons ago`);else later++;
    }
    assert.equal(back.length,0,back.length+' came back, such as '+back.slice(0,3).join('; '));
    assert.ok(elsewhere,'no sacked manager found another club');assert.ok(later,'nobody came back after 3 seasons');
  }
};
let bad=0;const only=process.env.ONLY;
for(const[n,f]of Object.entries(tests)){if(only&&!n.includes(only))continue;const t=Date.now();try{f();console.log('PASS '+n+' ('+((Date.now()-t)/1000).toFixed(1)+' s)')}catch(e){bad++;console.log('FAIL '+n+'\n     '+(process.env.STACK?e.stack:String(e.message).split('\n').slice(0,6).join('\n     ')))}}
console.log(bad?bad+' bridge tests failed':views+' views checked\nBRIDGE OK');process.exit(bad?1:0);
