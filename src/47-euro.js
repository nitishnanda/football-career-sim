/* The European competitions, each season in the format it really had (euFormat). Who takes part: euroField in 22-euro-clubs.js.
   Up to 2023/24: groups of four, six games, and the third-placed clubs of a competition go on in the one below. From 2024/25: one table of 36, where every
   club plays 8 others, the top 8 go straight to the last 16 and 9th to 24th play off to join them. The knockouts are over two legs up to a single final.
   ST.eu[k]={teams, grp: the groups or null, lp:{fx: games by round, tab}, rank: the final order, wait: who skips the first knockout round,
   drop: who came down from the competition above, rounds: ties by round (EUR), win}. A season from before the formats has no grp: one table of 32. */
const EULPW=[5,9,13,17,19,23,27,29],EUKOW=[[31,32],[35,36],[39,40],[43,44],[46]];
const EUR=['Knockout play-off','Round of 16','Quarter-final','Semi-final','Final'],EUN={ucl:'Champions League',uel:'Europa League',uecl:'Conference League'};   // the Conference League starts in 2021/22
const EUUP={uel:'ucl',uecl:'uel'};   // where the clubs that come down come from
const EUL=[[100,'ucl'],[101,'uel'],[102,'uecl']],euMenu=()=>EUL.filter(x=>ST.eu?ST.eu[x[1]]:euExists(x[1],ST.season));   // their ids beside the divisions, and the ones there are this season
const euExists=(k,y)=>k!=='uecl'||y>=2021;
const euKeys=()=>Object.keys(EUN).filter(k=>ST.eu&&ST.eu[k]);
const euFormat=(k,y)=>y>=2024?{n:36,grp:false,games:k==='uecl'?6:8}:{n:k==='uel'&&y<2021?48:32,grp:true,games:6};
const nation=id=>LGN[club(id).lg].country;
const euRound=(k,i)=>i===0&&ST.eu[k].grp&&ST.eu[k].grp.length===12?'Round of 32':EUR[i];
const euPhase=k=>ST.eu[k].grp?'Group stage':'League phase';
const inEu=(k,id)=>ST.eu[k].teams.includes(id)||(ST.eu[k].drop||[]).includes(id);

/* ---------- draws ---------- */
// a partner in B for everyone in A, at random, or null when the rule leaves no way
function pairUp(A,B,ok,g){
  const of=new Map(),L=g.shuffle(B.slice()),go=(a,seen)=>{for(const b of L)if(!seen.has(b)&&ok(a,b)){seen.add(b);if(!of.has(b)||go(of.get(b),seen)){of.set(b,a);return true}}return false};
  for(const a of g.shuffle(A.slice()))if(!go(a,new Set()))return null;
  return[...of].map(([b,a])=>[a,b]);
}
// the same out of one hat
function pairAll(L,ok,g){
  let n=0;const go=s=>{if(!s.length)return[];if(n++>5000)return null;const[a,...r]=s;for(const b of r)if(ok(a,b)){const x=go(r.filter(z=>z!==b));if(x)return[[a,b],...x]}return null};
  return go(g.shuffle(L.slice()));
}
const byLevel=L=>L.slice().sort((a,b)=>club(b).base-club(a).base);
// groups of four, one club from each pot, nobody with a club from his own country
function drawGroups(teams,g){
  const n=teams.length/4,s=byLevel(teams);
  for(let t=0;t<200;t++){
    const G=Array.from({length:n},()=>[]);let fits=true;
    for(let p=0;p<4&&fits;p++){const m=pairUp(s.slice(p*n,p*n+n),G,(id,x)=>!x.some(y=>nation(y)===nation(id)),g);if(m)for(const[id,x]of m)x.push(id);else fits=false}
    if(fits)return G;
  }
  throw new Error('no groups without two clubs of a country');
}
// the first three rounds of a group. The other three are the same games in the other order and at the other ground, so nobody may start with three at home or away
function groupGames(x,g){
  const o=g.shuffle(x.slice());
  for(;;){const F=[[0,1,2,3],[0,2,1,3],[0,3,1,2]].map(([a,b,c,d])=>[[a,b],[c,d]].map(p=>(g.chance(.5)?p:p.reverse()).map(i=>o[i]))),home=id=>F.filter(m=>m.some(p=>p[0]===id)).length;if(o.every(id=>home(id)%3))return F}
}
/* One table: every round pairs all the clubs, at random at first, then two games of a round swap partners as long as that helps. What counts against a club:
   a game against its own country or one it has played already, then opponents that are not spread evenly over the pots. */
function leaguePhase(teams,games,g){
  const s=byLevel(teams),n=s.length,pots=games===6?6:4,want=games/pots,pot=s.map((_,i)=>Math.floor(i*pots/n)),land=s.map(nation);
  const M=Array.from({length:games},()=>{const o=g.shuffle(s.map((_,i)=>i)),m=[];for(let i=0;i<n;i+=2){m[o[i]]=o[i+1];m[o[i+1]]=o[i]}return m});
  const bad=i=>{const by=Array(pots).fill(0),met=new Set();let c=0;for(const m of M){const o=m[i];if(land[o]===land[i]||met.has(o))c+=100;met.add(o);by[pot[o]]++}for(const x of by)c+=(x-want)**2;return c};
  let left=s.reduce((t,_,i)=>t+bad(i),0);
  for(let t=0;left&&(t<40000||left>=100);t++){
    if(t>400000)throw new Error('no league phase without two clubs of a country');
    const m=M[g.int(0,games-1)],a=g.int(0,n-1),b=m[a],c=g.int(0,n-1),d=m[c];if(c===a||c===b)continue;
    const all=()=>bad(a)+bad(b)+bad(c)+bad(d),was=all();m[a]=c;m[c]=a;m[b]=d;m[d]=b;const now=all();
    if(now>was){m[a]=b;m[b]=a;m[c]=d;m[d]=c}else left+=now-was;
  }
  // home and away: of two rounds everyone plays one at home, so never more than two in a row. Going from game to game through both leads back to the start
  const fx=M.map(()=>[]);
  for(let r=0;r<games;r+=2){const done=new Set();for(let i=0;i<n;i++)for(let v=i;!done.has(v);){const w=M[r][v],x=M[r+1][w];done.add(v).add(w);fx[r].push([s[v],s[w]]);fx[r+1].push([s[w],s[x]]);v=x}}
  return fx;
}
function initEurope(field){
  ST.eu={};
  for(const k in EUN){
    if(!field[k])continue;
    const f=euFormat(k,ST.season),teams=field[k].slice(0,f.n),g=R(ST.seed+'|L|eulp|'+ST.season+'|'+k),grp=f.grp?drawGroups(teams,g):null,tab={};
    let fx;if(grp){const G=grp.map(x=>groupGames(x,g)),half=[0,1,2].map(r=>G.flatMap(x=>x[r]));fx=half.concat(half.map(m=>m.map(([h,a])=>[a,h])).reverse())}else fx=leaguePhase(teams,f.games,g);
    teams.forEach(id=>tab[id]={p:0,w:0,d:0,l:0,gf:0,ga:0,pl:0});
    ST.eu[k]={teams,grp,lp:{fx,tab},rounds:[],win:null};
  }
}

/* ---------- order, and who goes through ---------- */
const euOrder=k=>{const e=ST.eu[k],t=e.lp.tab;return(a,b)=>t[b].p-t[a].p||(t[b].gf-t[b].ga)-(t[a].gf-t[a].ga)||t[b].gf-t[a].gf||e.teams.indexOf(a)-e.teams.indexOf(b)};
const euGroups=k=>ST.eu[k].grp.map(x=>x.slice().sort(euOrder(k)));
// everyone in order: with groups, the winners first, then the runners-up and so on
function euRank(k){const o=euOrder(k);if(!ST.eu[k].grp)return ST.eu[k].teams.slice().sort(o);const G=euGroups(k);return[0,1,2,3].flatMap(p=>G.map(x=>x[p]).sort(o))}
const euRankOf=(k,id)=>{const e=ST.eu[k];return(e.rank||(e.rank=euRank(k))).indexOf(id)};
// what a place (0 is the first) in the table or in a group leads to
function euZone(k,i){
  const e=ST.eu[k];if(!e.grp)return i<8?'Round of 16 place':i<24?'Play-off place':null;
  const below=Object.keys(EUUP).find(x=>EUUP[x]===k),down=below&&ST.eu[below]?EUN[below]+' place':null;
  if(i===2)return down;if(i>2)return null;
  return k==='ucl'?'Round of 16 place':e.grp.length===12?'Round of 32 place':i?'Play-off place':'Round of 16 place';
}
function mkTie(k,x,y){return euRankOf(k,x)<euRankOf(k,y)?{h:y,a:x}:{h:x,a:y}}   // better league-phase team hosts the second leg
const abroad=(a,b)=>nation(a)!==nation(b);
// two-legged ties where the seeds are at home in the second leg. Clubs of a country are only drawn together when there is no other way
const seeded=(seeds,rest,ok,g)=>(pairUp(seeds,rest,ok,g)||pairUp(seeds,rest,()=>true,g)).map(([s,o])=>({h:o,a:s}));
// the last game of the groups or of the table has been played
function euPhaseOver(k){
  const e=ST.eu[k],rk=e.rank=euRank(k);
  if(!e.grp){e.wait=rk.slice(0,8);e.rounds[0]=e.wait.map((_,j)=>({h:rk[23-j],a:rk[8+j]}));return}
  const g=R(ST.seed+'|L|eudraw|'+ST.season+'|'+k),n=e.grp.length,up=ST.eu[EUUP[k]],at=id=>e.grp.findIndex(x=>x.includes(id)),ok=(a,b)=>abroad(a,b)&&(at(a)<0||at(a)!==at(b));
  const first=rk.slice(0,n),second=rk.slice(n,2*n),drop=up&&up.grp?up.rank.slice(2*up.grp.length,3*up.grp.length):[];e.drop=drop;
  if(k==='ucl')e.rounds=[[],seeded(first,second,ok,g)];
  else if(n===12)e.rounds=[seeded(first.concat(drop.slice(0,4)),second.concat(drop.slice(4)),ok,g)];
  else{e.wait=first;e.rounds=[seeded(second,drop,ok,g)]}
}
function euAdvance(k){
  const e=ST.eu[k],R_=e.rounds,last=R_.length-1,w=R_[last].map(t=>t.w);
  if(last===4){e.win=w[0];return}
  if(e.grp){
    const g=R(ST.seed+'|L|eudraw|'+ST.season+'|'+k+'|'+(last+1)),any=()=>true;
    R_[last+1]=last===0&&e.wait?seeded(e.wait,w,abroad,g):((last===0&&pairAll(w,abroad,g))||pairAll(w,any,g)).map(([h,a])=>({h,a}));return;
  }
  if(last===0){const dir=e.wait||e.rank.slice(0,8);R_[1]=dir.map((id,j)=>mkTie(k,id,w[7-j]));return}
  const ties=[];for(let i=0;i<w.length;i+=2)ties.push(mkTie(k,w[i],w[i+1]));R_[last+1]=ties;
}

/* ---------- where it stands ---------- */
const euLabel=(k,s)=>EUN[k]+' · '+(s.p==='lp'?euPhase(k)+', game '+s.m:euRound(k,s.rd)+(s.rd<4?(s.leg===1?' · 1st leg':' · 2nd leg'):''));
function euAlive(k,id){
  const e=ST.eu[k],n=e.rounds.length;if(!inEu(k,id)||e.win!=null)return false;if(!n)return true;
  return e.rounds[n-1].some(t=>(t.h===id||t.a===id)&&(t.w==null||t.w===id))||(n===1&&(e.wait||e.rank.slice(0,8)).includes(id));
}
function euStage(k){
  const e=ST.eu[k],n=e.rounds.length;if(e.win!=null)return'Finished';
  return n?euRound(k,n-1)+(n<5&&e.rounds[n-1].every(t=>t.w!=null)?' (complete)':''):euPhase(k);
}
// how far a club got, for the individual awards
function eurPts(id){
  const e=ST.eu,n=k=>e[k].rounds.filter((r,i)=>i>=1&&r&&r.some(t=>t.h===id||t.a===id)).length,po=k=>e[k].rounds[0]&&e[k].rounds[0].some(t=>t.h===id||t.a===id),u=n('ucl'),l=n('uel'),c=e.uecl?n('uecl'):0;
  return{pts:[0,1.5,4,7,10.5][Math.min(u,4)]+(e.ucl.win===id?4:0)+[0,.4,1,1.8,2.6][Math.min(l,4)]+(e.uel.win===id?1.2:0)+[0,.2,.5,.9,1.3][Math.min(c,4)]+(e.uecl&&e.uecl.win===id?.6:0)+(po('ucl')&&!u?.5:0),eu:euKeys().some(k=>inEu(k,id))};
}

function playEuSlot(s,inSen,decide,report){
  const me=ST.me;let rep=null;
  for(const k of euKeys()){
    const e=ST.eu[k];
    if(s.p==='lp'){
      for(const[h,a]of e.lp.fx[s.m-1]||[]){
        const hc=club(h),ac=club(a),mine=inSen(h,a),rk=ST.season+'|'+k+'lp'+s.m+'|'+h+'|'+a,pl=mine?decide('eu',rk):null;
        const res=playMatch(hc,ac,rk,{detail:mine,scorers:true,eu:true,me:mine?me:null,play:pl,side:mine?(me.cl===h?0:1):-1});
        const T=e.lp.tab,A=T[h],B=T[a];A.pl++;B.pl++;A.gf+=res.hg;A.ga+=res.ag;B.gf+=res.ag;B.ga+=res.hg;
        if(res.hg>res.ag){A.w++;A.p+=3;B.l++}else if(res.hg<res.ag){B.w++;B.p+=3;A.l++}else{A.d++;B.d++;A.p++;B.p++}
        if(mine)rep=report(res,'eu',euLabel(k,s),hc,ac,pl);
      }
      if(s.m===e.lp.fx.length)euPhaseOver(k);
    }else{
      const ties=e.rounds[s.rd]||[],fin=s.rd===4;
      for(const t of ties){
        const mine=inSen(t.h,t.a),first=s.leg===1&&!fin,hid=first||fin?t.h:t.a,aid=first||fin?t.a:t.h,hc=club(hid),ac=club(aid),rk=ST.season+'|'+k+s.rd+s.leg+'|'+t.h+'|'+t.a,pl=mine?decide('eu',rk):null;
        const o={detail:mine,scorers:true,eu:true,drop:e.drop,me:mine?me:null,play:pl,side:mine?(me.cl===hid?0:1):-1,neutral:fin};
        if(fin){const res=koPlay(hc,ac,rk,o);t.hg=res.hg;t.ag=res.ag;t.pen=res.pen?1:0;t.w=res.w;if(mine)rep=report(res,'eu',euLabel(k,s),hc,ac,pl);continue}
        if(!first)o.etNeed=(h,a)=>t.l1[1]+h===t.l1[0]+a;   // second leg: home side here is t.a
        const res=playMatch(hc,ac,rk,o);
        if(first)t.l1=[res.hg,res.ag];
        else{
          t.l2=[res.ag,res.hg];t.hg=t.l1[0]+t.l2[0];t.ag=t.l1[1]+t.l2[1];
          res.etTie=res.et;if(t.hg===t.ag){const gp=R(ST.seed+'|L|pen|'+rk),sh=strength(pickXI(club(t.h),R('o|'+t.h))).o,sa=strength(pickXI(club(t.a),R('o|'+t.a))).o;t.pen=1;t.w=gp.r()<clamp(.5+.012*(sh-sa),.3,.7)?t.h:t.a;res.pen=true;res.w=t.w}
          else{t.w=t.hg>t.ag?t.h:t.a;res.w=t.w}
          res.agg=[t.hg,t.ag];
        }
        if(mine)rep=report(res,'eu',euLabel(k,s),hc,ac,pl);
      }
      if(ties.length&&(fin||s.leg===2))euAdvance(k);
    }
  }
  return rep;
}
