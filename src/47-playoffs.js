/* ---------- promotion and relegation play-offs, by each season's real format ----------
   ST.po.list has one entry per play-off: the clubs as the league finished (T, best first, and their points), the round being played
   and, when it is over, the winner. A tie is {x, y}: x hosts the first or only match. legs 1 or 2; nt: neutral ground; level: the club that
   goes through if it is still level (no penalties); et: 0 when there is no extra time; aw: away goals count. */
const PO_WEEK=47,PO_LEGS=5;
const lgByName=n=>LGN.findIndex(l=>l.n===n);
const poTie=(x,y,o)=>Object.assign({x,y,legs:2,nt:0,level:null,et:1,aw:0,ag:[0,0],away:[0,0],w:null},o);
// which play-offs a season has. d: the division it is for (the lower one, or the one with the tie-break); u: the one above
function poKinds(s){
  const L=[],add=(k,d,u)=>L.push({k,d,u});
  add('eng','Championship','Premier League');add('eng','League One','Championship');add('eng','League Two','League One');
  add('esp','La Liga 2','La Liga');add('pf','Primera Federación G1','La Liga 2');add('pf','Primera Federación G2','La Liga 2');
  add('ger','2. Bundesliga','Bundesliga');add('ger','3. Liga','2. Bundesliga');
  add('ita','Serie B','Serie A');if(s>=2022)add('tie','Serie A');
  // France: brought back in 2016. In 2020 none were played, and in 2023 the divisions shrank without them
  if(s>=2016){
    add(s===2019||s===2022?'none':s===2016?'fra':'ladder','Ligue 2','Ligue 1');
    add(s===2019||s===2022||s===2023?'none':'fra','Ligue 3','Ligue 2');
  }
  return L;
}
// the next round of a play-off, or null when it has its winner. won: the winners of the round just played
function poRound(p,s,won){
  const T=p.T,pos=id=>T.indexOf(id),n=T.length,U=p.U,round=(name,ties)=>({name,ties}),high=(a,b)=>pos(a)<pos(b)?[a,b]:[b,a];
  // a two-legged tie in which the better placed club plays the second match at home
  const home2=(a,b,o)=>{const[h,l]=high(a,b);return poTie(l,h,o)},one=(a,b,o)=>{const[h,l]=high(a,b);return poTie(h,l,Object.assign({legs:1},o))};
  if(p.k==='eng'){
    const st=p.d==='League Two'?3:2,six=p.d==='Championship'&&s>=2026;
    if(six){
      if(p.r===0)return round('Eliminator',[one(T[4],T[7]),one(T[5],T[6])]);
      if(p.r===1){const[a,b]=high(won[0],won[1]);return round('Semi-final',[home2(T[2],b),home2(T[3],a)])}
    }else if(p.r===0)return round('Semi-final',[home2(T[st],T[st+3]),home2(T[st+1],T[st+2])]);
    return p.r===(six?2:1)?round('Final',[one(won[0],won[1],{nt:1})]):null;
  }
  if(p.k==='esp'||p.k==='pf'){
    const st=p.k==='pf'?1:2,two=(a,b)=>home2(a,b,{level:high(a,b)[0]});   // level after extra time, the better placed club goes through
    return p.r===0?round('Semi-final',[two(T[st],T[st+3]),two(T[st+1],T[st+2])]):p.r===1?round('Final',[two(won[0],won[1])]):null;
  }
  if(p.k==='ita'){
    const P=p.pts,level=(a,b)=>({level:high(a,b)[0],et:0}),two=(a,b)=>home2(a,b,level(a,b));
    // no play-offs when third is far enough ahead of fourth; to 2016 a club also had to be within 14 points of third
    if(p.r===0&&P[2]-P[3]>=(s<=2016?10:15)){p.w=T[2];return null}
    const at=i=>s>2016||P[2]-P[i]<=14?T[i]:null;
    if(p.r===0){const pre=(a,b)=>at(b)==null?poTie(T[a],T[a],{legs:1,w:T[a]}):one(T[a],T[b],level(T[a],T[b]));return round('Preliminary round',[pre(4,7),pre(5,6)])}
    if(p.r===1)return round('Semi-final',[two(T[2],won[1]),two(T[3],won[0])]);
    if(p.r===2){const[h,l]=high(won[0],won[1]);return round('Final',[home2(h,l,P[pos(h)]===P[pos(l)]?{}:level(h,l))])}
    return null;
  }
  if(p.k==='tie'){   // Serie A: one match at a neutral ground, only when seventeenth and eighteenth are level on points
    if(p.r||p.pts[n-4]!==p.pts[n-3])return null;
    return round('Relegation tie-break',[poTie(T[n-4],T[n-3],{legs:1,nt:1,et:0})]);
  }
  if(p.k==='ger'||p.k==='fra'){
    if(p.r)return null;
    const up=U[U.length-3],low=T[2],aw=s<=2020?1:0;   // Germany's upper club is at home first, France's lower one
    return round('Play-off',[poTie(p.k==='ger'?up:low,p.k==='ger'?low:up,{aw})]);
  }
  if(p.k==='ladder'){
    const up=U[U.length-3];
    if(p.r===0)return round('Promotion play-off, round 1',[one(T[3],T[4])]);
    if(p.r===1)return round('Promotion play-off, round 2',[one(T[2],won[0])]);
    return p.r===2?round('Play-off',[poTie(won[0],up,{aw:s<=2020?1:0})]):null;
  }
  return null;
}
function poAdvance(p){
  const won=p.ties.map(t=>t.w);p.r++;const next=poRound(p,ST.season,won);
  if(!next){if(p.w==null)p.w=won[0];p.ties=null;return}
  p.name=next.name;p.ties=next.ties;
}
function poStart(){
  const rows=n=>{const lg=lgByName(n);return lg<0?[]:table(lg)};
  ST.po={list:poKinds(ST.season).map(x=>{
    const T=rows(x.d),p={k:x.k,d:x.d,u:x.u||null,T:T.map(c=>c.id),pts:T.map(c=>c.t.p),U:x.u?rows(x.u).map(c=>c.id):[],r:0,leg:0,ties:null,w:null,name:null};
    const next=poRound(p,ST.season,[]);if(next){p.name=next.name;p.ties=next.ties}
    return p;
  })};
  const c=ST.me.cl;
  for(const p of ST.po.list)if(p.ties&&p.ties.some(t=>t.x===c||t.y===c))addMsg('club',poTitle(p)+': '+club(c).name+' are in it',club(c).name+' go into the '+poTitle(p).toLowerCase()+', '+p.name.toLowerCase()+'.');
}
/* what the places of a division lead to this season: auto clubs go straight up, the next po into the play-offs; down go straight down, the one above them into a play-off (rp) */
function poPlaces(lg){
  const l=LGN[lg],K=poKinds(ST.season),below=LGN.filter(x=>x.country===l.country&&x.tier===l.tier+1),above=l.tier>1;
  const of=n=>K.find(x=>x.d===n&&x.k!=='tie');
  // a play-off's lower division: how many go straight up and how many play
  const up=(x,n)=>x.k==='eng'?n==='League Two'?[3,4]:[2,n==='Championship'&&ST.season>=2026?6:4]:x.k==='esp'?[2,4]:x.k==='pf'?[1,4]:x.k==='ita'?[2,6]:x.k==='ladder'?[2,3]:x.k==='none'?[2,0]:[2,1];
  let auto=0,po=0,down=0,rp=0;
  if(above){const x=of(l.n);[auto,po]=x?up(x,l.n):[below.length>1?2:3,0]}
  if(below.length){
    const x=of(below[0].n);
    if(!x){const per=below.length>1?2:3;down=per*below.length}
    else if(x.k==='ger'||x.k==='fra'||x.k==='ladder'){down=2;rp=1}
    else down=x.k==='pf'?4:x.k==='none'?2:up(x,below[0].n)[0]+1;
  }
  return{auto,po,down,rp};
}
const poTitle=p=>p.k==='tie'?p.d+' relegation tie-break':p.d.replace(/ G\d$/,'')+' play-off';
const poLabel=(p,t)=>poTitle(p)+(p.name==='Play-off'||p.k==='tie'?'':' · '+p.name)+(t.legs===2?(p.leg?' · 2nd leg':' · 1st leg'):'');
// the leg of a tie being played now: [home, away]
const poSides=(p,t)=>p.leg?[t.y,t.x]:[t.x,t.y];
// his club's next play-off match, for the fixtures
function poFixture(cid){
  if(!ST.po||ST.me.role==='youth')return null;
  for(const p of ST.po.list)for(const t of p.ties||[])if(t.w==null&&(t.x===cid||t.y===cid)){
    const[h,a]=poSides(p,t);return{c:poLabel(p,t),o:h===cid?a:h,h:h===cid,neutral:!!t.nt,rest:false};
  }
  return null;
}
// one leg of every play-off still going
function playPoSlot(s,inSen,decidePlay,mkReport){
  if(!s.r)poStart();let rep=null;if(!ST.po)return rep;
  for(const p of ST.po.list){
    if(!p.ties)continue;
    for(const t of p.ties){
      if(t.w!=null)continue;
      const[h,a]=poSides(p,t),hc=club(h),ac=club(a),mine=inSen(h,a),rk=ST.season+'|po'+s.r+'|'+h+'|'+a,pl=mine?decidePlay('cup',rk):null,last=p.leg===t.legs-1;
      // what x and y have before this match
      const hx=h===t.x?0:1,had=[t.ag[hx],t.ag[1-hx]],awy=[t.away[hx],t.away[1-hx]];
      const level=(hg,ag)=>had[0]+hg===had[1]+ag&&(!t.aw||awy[0]===awy[1]+ag);
      const res=playMatch(hc,ac,rk,{detail:true,me:mine?ST.me:null,play:pl,side:mine?(ST.me.cl===h?0:1):-1,neutral:!!t.nt,etNeed:last&&t.et?level:null});
      t.ag[hx]+=res.hg;t.ag[1-hx]+=res.ag;t.away[1-hx]+=res.ag;
      if(last){
        const d=t.ag[0]-t.ag[1]||(t.aw?t.away[0]-t.away[1]:0);
        if(d)t.w=d>0?t.x:t.y;
        else if(t.level!=null)t.w=t.level;
        else{res.pen=true;t.w=R(ST.seed+'|L|pen|'+rk).r()<clamp(.5+.012*(res.sh.o-res.sa.o),.3,.7)?h:a}
        res.w=t.w;
      }
      if(mine)rep=mkReport(res,'cup',poLabel(p,t),hc,ac,pl);
    }
    p.leg++;
    if(p.ties.every(t=>t.w!=null)){p.leg=0;poAdvance(p)}
  }
  return rep;
}
/* who goes up and who goes down between the division U and the one or two below it (L), when the season had play-offs or a year's own rule.
   null: the plain rule of promoRel. prev: the tables as they finished */
function poMoves(U,L,prev){
  if(!ST.po)return null;
  const of=d=>ST.po.list.find(p=>p.d===LGN[d].n&&p.k!=='tie'),P=L.map(of);if(P.some(p=>!p))return null;
  const top=prev[U[0]],bottom=n=>top.slice(-n);let up=[];
  if(P[0].k==='pf')L.forEach((d,i)=>up.push(prev[d][0],P[i].w));
  else if(P[0].k==='eng'||P[0].k==='esp'||P[0].k==='ita')up=prev[L[0]].slice(0,P[0].d==='League Two'?3:2).concat(P[0].w);
  else if(P[0].k==='none')up=prev[L[0]].slice(0,2);
  else{
    up=prev[L[0]].slice(0,2);const down=bottom(2);
    if(P[0].w!==P[0].U[P[0].U.length-3]){up.push(P[0].w);down.push(P[0].U[P[0].U.length-3])}
    return{up,down};
  }
  let down=bottom(up.length);
  const tie=ST.po.list.find(p=>p.k==='tie'&&p.d===LGN[U[0]].n);
  if(tie&&tie.w!=null){const lost=tie.T.slice(-4,-2).find(id=>id!==tie.w);down=bottom(up.length-1).concat(lost)}
  return{up,down};
}
