/* The domestic cups and the super cups: who enters, and the rules each season really had. The table they come from, with its sources, is in docs/plan/PLAN.md under "The rules (item 30)".
   Seasons go by the year they start in, and after the last known one its rules stay. The matches are played in 47-comps.js.
   There are no amateur, regional or non-league clubs in the game, so a club that would have met one goes through with a bye.
   ST.cups[k]={R: the rounds, ent: who joins in each, cur: who is still in, rounds: the ties played, byes, win}. A round is
     {n: name, w: its midweeks (two for legs or a replay), two: over two legs, rp: a draw is replayed, et: extra time, aw: away goals (1: before extra time, 2: after it),
      nt: neutral ground, rest: the managers rest players, g: a game of the groups, to: how many clubs it leaves} */
const CUPS={
  fa:{n:'FA Cup',c:'England'},cdr:{n:'Copa del Rey',c:'Spain'},dfb:{n:'DFB-Pokal',c:'Germany'},ci:{n:'Coppa Italia',c:'Italy'},cdf:{n:'Coupe de France',c:'France'},
  lc:{n:'League Cup',c:'England',t:2},cdl:{n:'Coupe de la Ligue',c:'France',t:2,last:2019},eflt:{n:'EFL Trophy',c:'England',t:3},
  usc:{n:'UEFA Super Cup',t:4},cs:{n:'Community Shield',c:'England',t:4},sde:{n:'Supercopa de España',c:'Spain',t:4},dsc:{n:'DFL-Supercup',c:'Germany',t:4},si:{n:'Supercoppa Italiana',c:'Italy',t:4},tdc:{n:'Trophée des Champions',c:'France',t:4}
};   // t: 2 a second cup, 3 for the lower divisions, 4 a super cup. The first cup of a country has none
const cupKeys=(c,all)=>Object.keys(CUPS).filter(k=>CUPS[k].c===c&&(all||ST.cups&&ST.cups[k]));
const mainCup=lg=>Object.keys(CUPS).find(k=>CUPS[k].c===LGN[lg].country&&!CUPS[k].t);
const cupByName=n=>Object.keys(CUPS).find(k=>CUPS[k].n===n);
// the super cups of the first season of a career: the champions first, then who they met
const SUP0={
  2013:{cs:['Manchester United','Wigan'],sde:['Barcelona','Atletico Madrid'],dsc:['Bayern München','Borussia Dortmund'],si:['Juventus','Lazio'],tdc:['Paris Saint Germain','Marseille'],usc:['Bayern München','Chelsea']},
  2026:{cs:['Arsenal','Manchester City'],sde:['Barcelona','Real Madrid','Real Sociedad','Atletico Madrid'],dsc:['Bayern München','Borussia Dortmund'],si:['Inter','Lazio'],tdc:['Paris Saint Germain','Lens'],usc:['Paris Saint Germain','Aston Villa']}
};
// the clubs with an under-21 team in the EFL Trophy
const U21IN=(()=>{
  const Y={2016:'Blackburn,Brighton,Chelsea,Derby,Everton,Leicester,Middlesbrough,Norwich,Reading,Southampton,Stoke City,Sunderland,Swansea,West Brom,West Ham,Wolves',
    2017:'Brighton,Chelsea,Everton,Fulham,Leicester,Manchester City,Middlesbrough,Newcastle,Reading,Southampton,Stoke City,Sunderland,Swansea,Tottenham,West Brom,West Ham',
    2021:'Arsenal,Aston Villa,Brighton,Chelsea,Crystal Palace,Everton,Leeds,Leicester,Liverpool,Manchester City,Manchester United,Newcastle,Southampton,Tottenham,West Ham,Wolves',
    2026:'Arsenal,Aston Villa,Brentford,Brighton,Chelsea,Crystal Palace,Everton,Fulham,Ipswich,Leeds,Liverpool,Manchester City,Newcastle,Nottingham Forest,Sunderland,Tottenham'};
  for(const y in Y)Y[y]=Y[y].split(',');
  const as=(y,out,...ins)=>Y[y].filter(n=>!out.includes(n)).concat(ins);
  Y[2018]=as(2017,['Reading','Sunderland'],'Arsenal','Wolves');Y[2019]=as(2021,['Crystal Palace','Leeds'],'Fulham','Norwich');Y[2020]=as(2019,['Everton','Tottenham'],'Leeds','West Brom');Y[2022]=Y[2021];
  Y[2023]=as(2022,['Leeds','Southampton'],'Fulham','Nottingham Forest');Y[2024]=Y[2023];Y[2025]=as(2024,['Leicester'],'Leeds');
  return y=>Y[Math.min(y,2026)];
})();
// the English clubs from south to north, for the two halves of the EFL Trophy
const SOUTHN='Plymouth,Exeter City,Bournemouth,Portsmouth,Brighton,Southampton,Crawley Town,Gillingham,Bromley,Crystal Palace,Reading,AFC Wimbledon,Bristol City,Cardiff,Fulham,Chelsea,Charlton,Millwall,Bristol Rovers,Brentford,QPR,West Ham,Arsenal,Leyton Orient,Swindon Town,Newport County,Tottenham,Barnet,Wycombe,Swansea,Watford,Oxford United,Luton,Stevenage,Cheltenham,Colchester,Milton Keynes Dons,Ipswich,Cambridge United,Northampton,Coventry,Birmingham,Aston Villa,West Brom,Walsall,Peterborough,Wolves,Leicester,Norwich,Shrewsbury,Burton Albion,Derby,Nottingham Forest,Notts County,Stoke City,Port Vale,Wrexham,Crewe,Mansfield Town,Lincoln,Chesterfield,Sheffield Utd,Tranmere,Stockport County,Sheffield Wednesday,Everton,Liverpool,Rotherham,Manchester United,Manchester City,Salford City,Doncaster,Wigan,Barnsley,Oldham,Grimsby,Bolton,Rochdale,Huddersfield,Blackburn,Hull City,Accrington ST,Preston,Leeds,Burnley,Bradford,Blackpool,Fleetwood Town,York,Middlesbrough,Sunderland,Newcastle'.split(',');
const northOf=id=>SOUTHN.indexOf(club(id).name.replace(/ U21$/,''));
const isReserve=c=>/ II$/.test(c.name);

/* ---------- under-21 teams ---------- */
// their ids are below zero, so that nothing takes one for a club of the leagues. The team is worked out from the seed each season
const U21ID=-1000,isU21=id=>id<=U21ID,u21Of=id=>U21ID-id,parentClub=id=>isU21(id)?u21Of(id):id;
const u21s=new Map();
function u21Club(cid){
  const c=ST.W.clubs[cid],key=ST.seed+'|'+ST.season+'|'+cid;let t=u21s.get(key);if(t)return t;
  if(u21s.size>200)u21s.clear();
  const g=R(ST.seed+'|L|u21|'+ST.season+'|'+cid),_bp={},base=26+.3*c.base;   // just below League Two, and a little better at the biggest clubs: about a quarter get out of the groups, and in life none has ever won it
  U18SQ.forEach((x,k)=>{const pos=x.replace(/[LR]$/,'');(_bp[pos]=_bp[pos]||[]).push({id:-1e6-cid*100-k,n:u18Man(g,g.chance(.75)?LGN[c.lg].country:null),pos,sd:SIDED[x.slice(0,-1)]?x.slice(-1):undefined,ovr:Math.round(base+(k<11?1:-1.5)+g.norm(0,2.5))})});
  for(const p in _bp)_bp[p].sort((a,b)=>b.ovr-a.ovr);
  u21s.set(key,t={id:U21ID-cid,name:c.name+' U21',lg:c.lg,base,sq:[],_bp});return t;
}

/* ---------- the rules ---------- */
const FINALWK=42;   // the cup finals come after the last matchday of the top divisions
// The rounds of a cup, with who joins in each. big: {country: its top division, best first}, old: last season's cups, oldEu: last season's European competitions
function cupRounds(k,y,big,old,oldEu){
  const nat=CUPS[k].c,at=(...t)=>ST.W.clubs.filter(c=>LGN[c.lg].country===nat&&t.includes(LGN[c.lg].tier)&&!isReserve(c)).map(c=>c.id);   // no cup lets a reserve team in
  const inE=id=>euKeys().some(x=>inEu(x,id)),r=(n,w,o,ent)=>({n,w:[].concat(w),et:1,ent:ent||[],...o}),top=big[nat],form=L=>L.slice().sort((a,b)=>lastPlace(a)-lastPlace(b));
  if(k==='fa'){
    const rp=y<=2015?6:y<=2017?5:y<=2019?4:y===2020?0:y===2021?2:y<=2023?4:0,W=[[10,11],[14,15],[18,20],[24,25],[26,28],[33,34],[37],[FINALWK]];
    return['Round 1','Round 2','Round 3','Round 4','Round 5','Quarter-final','Semi-final','Final'].map((n,i)=>r(n,i<rp?W[i]:W[i][0],i<rp?{rp:1}:i>5?{nt:1}:{},i===0?at(3,4):i===2?at(1,2):[]));
  }
  if(k==='lc'){
    const E=at(1,2,3,4).filter(inE),pl=at(1).filter(id=>!inE(id)),fl=form(at(2,3,4).filter(id=>!inE(id))),up=2*(2*(32-E.length)-pl.length)-fl.length,et=y<=2017?1:0,o={et,rest:1};   // up: the best clubs of the Football League who skip round 1, so that 32 are left for round 3
    return[...(up<0?[r('Preliminary round',2,o,fl.splice(2*up))]:[]),r('Round 1',3,o,fl.splice(Math.max(0,up))),r('Round 2',4,o,pl.concat(fl)),r('Round 3',6,o,E),r('Round 4',8,o),r('Quarter-final',16,o),
      y===2020?r('Semi-final',21,{et}):r('Semi-final',[21,22],{et,two:1,aw:et?2:0}),r('Final',30,{nt:1})];
  }
  if(k==='eflt'){
    const all=at(3,4).map(id=>inE(id)?U21ID-id:id),o={et:0,rest:1},last=[r('Final',39,{nt:1})];   // a club that is in Europe sends its under-21 team
    if(y<=2015)return[r('Round 1',5,o,all),r('Round 2',9,o),r('Area quarter-final',13,o),r('Area semi-final',17,{et:0}),r('Area final',[23,27],{et:0,two:1}),...last];
    const higher=at(1,2),want=U21IN(y),young=higher.filter(id=>want.includes(club(id).name)),more=higher.filter(id=>!young.includes(id)).sort((a,b)=>club(b).base-club(a).base).slice(0,16-young.length);
    return[...[5,9,13].map((w,i)=>r('Group stage, game '+(i+1),w,{...o,g:1},i?[]:all.concat(young.concat(more).map(id=>U21ID-id)))),r('Round 2',17,o),r('Round 3',23,o),r('Quarter-final',27,{et:0}),r('Semi-final',31,{et:0}),...last];
  }
  if(k==='cdr'){
    if(y<=2018)return[r('Round 1',4,{},at(3)),r('Round 2',6,{},at(2)),r('Round 3',8),r('Round of 32',[15,16],{two:1,aw:1},at(1)),r('Round of 16',[20,21],{two:1,aw:1}),r('Quarter-final',[24,25],{two:1,aw:1}),r('Semi-final',[28,30],{two:1,aw:1}),r('Final',FINALWK,{nt:1})];
    const four=superTeams('sde',y,big,old),aw=y<=2020?1:0;
    return[r('Round 1',10,{},at(1,2,3).filter(id=>!four.includes(id))),r('Round 2',14),r('Round of 32',18,{},four),r('Round of 16',24),r('Quarter-final',26),r('Semi-final',[28,33],{two:1,aw}),r('Final',FINALWK,{nt:1})];
  }
  if(k==='dfb')return[r('Round 1',3,{},at(1,2,3)),r('Round 2',11),r('Round of 16',16),r('Quarter-final',25),r('Semi-final',33),r('Final',FINALWK,{nt:1})];
  if(k==='ci'){
    const first=top.slice(0,8),rest=top.slice(8),et=y<2024?1:0,ko=[r('Round of 16',16,{et},first),r('Quarter-final',25,{et}),r('Semi-final',[28,30],{two:1,aw:y<=2020?1:0}),r('Final',FINALWK,{nt:1})];
    return y<=2020?[r('Round 2',3,{},at(2)),r('Round 3',4,{},rest),r('Round 4',8),...ko]:[r('Round 1',3,{et},at(2).concat(rest)),r('Round 2',8,{et}),...ko];
  }
  if(k==='cdf'){const et=y<=2019?1:0;return[r('Round 7',12,{et},at(2,3)),r('Round 8',16,{et}),r('Round of 64',18,{et},at(1)),r('Round of 32',21,{et}),r('Round of 16',24,{et}),r('Quarter-final',26,{et}),r('Semi-final',33,{et}),r('Final',FINALWK,{nt:1})]}
  if(k==='cdl'){
    const et=y<=2015?1:0,o={et,rest:1},E=at(1).filter(inE);
    return[r('Round 1',3,o,at(2).concat(form(at(3)).slice(0,4))),r('Round 2',4,o),r('Round 3',11,o,at(1).filter(id=>!inE(id))),r('Round of 16',14,o,E),r('Quarter-final',20,o),r('Semi-final',22,{et}),r('Final',30,{nt:1})];
  }
  // the super cups
  const T=superTeams(k,y,big,old,oldEu),late=k==='sde'&&y>=2019||k==='si'&&!(y<=2017&&y%2)||k==='tdc'&&y>=2023&&y<=2025,et=k==='sde'||k==='usc'&&y<=2022||k==='si'&&!(y>=2023&&y<=2025)?1:0;
  if(T.length===4)return[r('Semi-final',20,{nt:1,et},T),r('Final',22,{nt:1,et})];
  if(k==='sde'&&y<=2017)return[r('Final',[1,3],{two:1,aw:1},T)];
  return[r('Final',k==='usc'?2:late?20:1,{et,nt:k==='dsc'?0:1},T)];
}
// where a club finished last season, the divisions one below the other
function lastPlace(id){const c=club(id),L=ST.prev&&ST.prev[c.lg],i=L?L.indexOf(id):-1;return LGN[c.lg].tier*100+(i<0?90-c.base/2:i)}
const finalLoser=cp=>{const t=cp.rounds[cp.rounds.length-1][0];return t.w===t.h?t.a:t.h};
// the champions first, then the others
function superTeams(k,y,big,old,oldEu){
  const nat=CUPS[k].c,four=k==='sde'&&y>=2019||k==='si'&&y>=2023&&y<=2025,all=ST.W.clubs.concat(xClubs()),n=four?4:2,L=[];
  const add=id=>{if(id!=null&&club(id)&&L.length<n&&!L.includes(id))L.push(id)};   // a club from another country can be gone by the next season
  const main=nat&&old&&old[Object.keys(CUPS).find(x=>CUPS[x].c===nat&&!CUPS[x].t)],won=main&&main.win!=null?main:null;
  if(!nat){if(oldEu&&oldEu.ucl.win!=null){add(oldEu.ucl.win);add(oldEu.uel.win)}}
  else if(won){add(big[nat][0]);if(four)add(big[nat][1]);add(won.win);if(four||k==='sde'||k==='si')add(finalLoser(won))}
  if(!L.length)for(const name of(SUP0[y]||{})[k]||[]){const c=all.find(x=>x.name===name);if(c)add(c.id)}
  for(const id of nat?big[nat]:ST.eu.ucl.teams.slice().sort((a,b)=>club(b).base-club(a).base))add(id);
  return L;
}
// European places the cups gave: {country: [[club, the competition it leads to]]}
function cupPlaces(old,y){
  const out={};if(old)for(const k in old){const t=CUPS[k].t;if((!t||t===2)&&old[k].win!=null)(out[CUPS[k].c]=out[CUPS[k].c]||[]).push([old[k].win,t&&y>=2020?'uecl':'uel'])}
  return out;
}

/* ---------- a season's cups ---------- */
/* How many clubs a round has to leave: worked out from the final back, so that the rounds the bigger clubs join are full. A round nobody needs is left out. */
function planCup(k,y,big,old,oldEu){
  let L=cupRounds(k,y,big,old,oldEu);const cp={R:[],ent:[],cur:[],rounds:[],byes:[],win:null};
  if(L[0].g){
    const g=R(ST.seed+'|L|cupgroups|'+y),T=L[0].ent.sort((a,b)=>northOf(b)-northOf(a)),half=(M,s)=>g.shuffle(s?M.slice(M.length/2):M.slice(0,M.length/2)),low=T.filter(id=>LGN[club(id).lg].tier>2),young=T.filter(id=>LGN[club(id).lg].tier<=2);
    cp.grp=[0,1].flatMap(s=>{const e=half(low,s);return half(young,s).map((u,i)=>[...e.slice(i*3,i*3+3),u])});
  }
  let to=1;for(let i=L.length-1;i>=0;i--){if(L[i].g){L[i].to=i===2?32:64;continue}L[i].to=to;to=2*to-L[i].ent.length}
  let f=0;
  L=L.filter((r,i)=>{
    f+=r.ent.length;if(r.g){f=r.to;return true}
    r.to=clamp(r.to,Math.ceil(f/2),f);if(r.to===f&&i<L.length-1){L[i+1].ent=r.ent.concat(L[i+1].ent);f-=r.ent.length;return false}
    f=r.to;return true;
  });
  for(const{ent,...r}of L){cp.R.push(r);cp.ent.push(ent)}
  cp.cur=cp.ent[0];cp.ent[0]=[];
  if(k==='eflt')cp.north=cp.grp?cp.grp.slice(0,8).flat():cp.cur.slice().sort((a,b)=>northOf(b)-northOf(a)).slice(0,cp.cur.length/2);
  return cp;
}
function initCups(big,old,oldEu){
  ST.cups={};
  for(const k in CUPS)if(ST.season<=(CUPS[k].last||9999))ST.cups[k]=planCup(k,ST.season,big,old,oldEu);
}

/* ---------- draws ---------- */
const byTier=id=>LGN[club(id).lg].tier;
// the next round's draw is a pure function of the seed, so it can be shown before it is played
function cupDraw(k){
  const cp=ST.cups[k],r=cp.rounds.length,rd=cp.R[r];if(!rd||cupOpen(cp))return{ties:[],byes:[]};
  if(rd.g){const m=[[[0,3],[1,2]],[[1,3],[2,0]],[[2,3],[0,1]]][r];return{ties:cp.grp.flatMap(x=>m.map(([h,a])=>({h:x[h],a:x[a]}))),byes:[]}}   // the under-21 team is always away
  const field=cp.cur.concat(cp.ent[r]),f=field.length,m=f-rd.to;
  if(cp.old!=null){   // a season from before these rules draws as it did: the best clubs have the byes
    const g=R(ST.seed+'|L|cupdraw|'+ST.season+'|'+cp.old+'|'+r),s=field.slice().sort((a,b)=>club(b).base-club(a).base+(g.r()-.5)),pool=g.shuffle(s.slice(f-2*m)),ties=[];
    for(let i=0;i<pool.length;i+=2)ties.push({h:pool[i],a:pool[i+1]});return{ties,byes:s.slice(0,f-2*m)};
  }
  const g=R(ST.seed+'|L|cupdraw|'+ST.season+'|'+k+'|'+r),ties=[],byes=[];
  // A against B with A at home, then whoever is left among themselves
  const hat=(A,B,m)=>{A=g.shuffle(A.slice());B=g.shuffle(B.slice());while(m&&A.length&&B.length){ties.push({h:A.pop(),a:B.pop()});m--}const L=g.shuffle(A.concat(B));while(m--)ties.push({h:L.pop(),a:L.pop()});byes.push(...L)};
  if(k==='eflt'&&r<cp.R.length-(cp.grp?3:1)){
    const area=[0,1].map(s=>field.filter(id=>cp.north.includes(id)===!s));
    for(const L of area){const first=cp.grp&&r===3?L.filter(id=>cp.first.includes(id)):[];hat(first,L.filter(id=>!first.includes(id)),L.length-L.length*rd.to/f)}
  }else if(k==='dfb'&&r===0){
    const second=field.filter(id=>byTier(id)===2).sort((a,b)=>lastPlace(b)-lastPlace(a)).slice(0,4),A=field.filter(id=>byTier(id)>2||second.includes(id));hat(A,field.filter(id=>!A.includes(id)),m);
  }else if(k==='cdr'&&rd.n==='Round of 32'){   // the clubs in Europe, or later the four of the super cup, against the lowest
    const S=ST.season<=2018?field.filter(id=>euKeys().some(x=>inEu(x,id))):cp.ent[r],low=field.filter(id=>!S.includes(id)).sort((a,b)=>byTier(b)-byTier(a)||club(a).base-club(b).base),n=Math.min(S.length,low.length);
    hat(low.slice(0,n),S,n);hat([],low.slice(n),m-n);
  }else if(cp.R.length===1)ties.push({h:field[1],a:field[0]});   // a super cup: the champions are the guests
  else hat([],field,m);
  // the club from the lower division is at home
  const gap={cdr:1,dfb:1,cdf:2}[k];if(gap)for(const t of ties)if(byTier(t.a)-byTier(t.h)>=gap&&(k!=='dfb'||byTier(t.a)>2))[t.h,t.a]=[t.a,t.h];
  return{ties,byes};
}
// a group of the EFL Trophy in order. A draw goes to penalties for a second point
function cupGroup(cp,i){
  const t={};cp.grp[i].forEach(id=>t[id]={id,p:0,gd:0,gf:0,pl:0});
  cp.rounds.slice(0,3).flat().forEach(x=>{if(t[x.h]&&x.w!=null)for(const[id,f,a]of[[x.h,x.hg,x.ag],[x.a,x.ag,x.hg]]){const s=t[id];s.pl++;s.gf+=f;s.gd+=f-a;s.p+=x.pen?x.w===id?2:1:x.w===id?3:0}});
  return Object.values(t).sort((a,b)=>b.p-a.p||b.gd-a.gd||b.gf-a.gf||cp.grp[i].indexOf(a.id)-cp.grp[i].indexOf(b.id));
}
