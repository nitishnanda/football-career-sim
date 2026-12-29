/* Playing the domestic cups, and what the calendar holds for a club. Who enters and the rules of each season: 47-cups.js. The European competitions: 47-euro.js. */
// a round is open between its two weeks, while a second leg or a replay is still to come
const cupOpen=cp=>{const t=cp.rounds[cp.rounds.length-1];return!!t&&t.some(x=>x.w==null)};
const cupLabel=(k,rd,leg)=>CUPS[k].n+' · '+rd.n+(rd.two?leg?' · 2nd leg':' · 1st leg':leg?' replay':'');
// the fixture my club plays in a slot, if any (null when not involved)
function slotFixture(s,id){
  if(s.t==='po')return poFixture(id);
  if(s.t==='cup')for(const k in ST.cups){
    const cp=ST.cups[k],open=cupOpen(cp),r=cp.rounds.length-(open?1:0),rd=cp.R[r],leg=rd?rd.w.indexOf(s.w):-1;if(leg<0||leg&&!open&&!rd.two)continue;   // nobody knows yet whether there will be a replay
    const t=(open?cp.rounds[r]:cupDraw(k).ties).find(x=>(x.h===id||x.a===id)&&x.w==null);
    if(t)return{c:cupLabel(k,rd,leg),o:t.h===id?t.a:t.h,h:(t.h===id)===!leg,neutral:!!rd.nt,rest:!!rd.rest};
  }
  if(s.t==='eu')for(const k of euKeys()){
    const e=ST.eu[k];
    if(s.p==='lp'){const f=(e.lp.fx[s.m-1]||[]).find(x=>x[0]===id||x[1]===id);if(f)return{c:euLabel(k,s),o:f[0]===id?f[1]:f[0],h:f[0]===id,k}}
    else{const rs=e.rounds[s.rd],t=rs&&rs.find(x=>(x.h===id||x.a===id)&&x.w==null);if(t){const home=s.rd===4?true:(s.leg===1?t.h===id:t.a===id);return{c:euLabel(k,s),o:t.h===id?t.a:t.h,h:home,k,neutral:s.rd===4}}}
  }
  return null;
}

/* ---------- playing a slot ---------- */
/* The second leg of a tie, at the ground of t.a. t.l1 has the first one. aw: how away goals count (see 47-cups.js), et: whether there is extra time */
function secondLeg(t,hc,ac,rk,o,aw,et){
  const away=a=>aw?a-t.l1[1]:0;   // a: the goals t.h scores in this one
  if(et)o.etNeed=(h,a)=>t.l1[1]+h===t.l1[0]+a&&!(aw===1&&away(a));
  const res=playMatch(hc,ac,rk,o);
  t.l2=[res.ag,res.hg];t.hg=t.l1[0]+t.l2[0];t.ag=t.l1[1]+t.l2[1];res.etTie=res.et;
  if(t.hg!==t.ag)t.w=t.hg>t.ag?t.h:t.a;
  else if(away(res.ag)){t.w=away(res.ag)>0?t.h:t.a;t.aw=1}
  else{const gp=R(ST.seed+'|L|pen|'+rk),sh=strength(pickXI(club(t.h),R('o|'+t.h))).o,sa=strength(pickXI(club(t.a),R('o|'+t.a))).o;t.pen=1;t.w=gp.r()<clamp(.5+.012*(sh-sa),.3,.7)?t.h:t.a;res.pen=true}
  res.w=t.w;res.agg=[t.hg,t.ag];return res;
}
function playCupSlot(s,inSen,decide,report){
  let rep=null;
  for(const k in ST.cups){
    const cp=ST.cups[k],open=cupOpen(cp),r=cp.rounds.length-(open?1:0),rd=cp.R[r],leg=rd?rd.w.indexOf(s.w):-1;if(leg<0||leg&&!open)continue;
    if(!leg){const d=cupDraw(k);cp.rounds[r]=d.ties;cp.byes[r]=d.byes}
    for(const t of cp.rounds[r]){
      if(t.w!=null)continue;
      const hc=club(leg?t.a:t.h),ac=club(leg?t.h:t.a),mine=inSen(t.h,t.a),rk=ST.season+'|'+k+r+(leg||'')+'|'+t.h+'|'+t.a,pl=mine?decide('cup',rk,rd.rest):null;
      const o={detail:mine,me:mine?ST.me:null,play:pl,side:mine?(ST.me.cl===hc.id?0:1):-1,neutral:!!rd.nt,rest:rd.rest,et:rd.et};let res;
      if(rd.two&&leg)res=secondLeg(t,hc,ac,rk,o,rd.aw,rd.et);
      else if(rd.two||rd.rp&&!leg){
        res=playMatch(hc,ac,rk,o);if(rd.two||res.hg===res.ag){t.l1=[res.hg,res.ag];if(rd.rp)t.rp=1}else{t.hg=res.hg;t.ag=res.ag;t.w=res.w=res.hg>res.ag?t.h:t.a}
      }else{res=koPlay(hc,ac,rk,o);[t.hg,t.ag]=leg?[res.ag,res.hg]:[res.hg,res.ag];t.pen=res.pen?1:0;t.w=res.w}
      if(mine)rep=report(res,'cup',cupLabel(k,rd,leg),hc,ac,pl);
    }
    if(cupOpen(cp))continue;
    const won=cp.rounds[r].map(t=>t.w);
    if(rd.g){if(r===2){const G=cp.grp.map((_,i)=>cupGroup(cp,i));cp.first=G.map(x=>x[0].id);cp.cur=G.flatMap(x=>[x[0].id,x[1].id])}}
    else cp.cur=cp.byes[r].concat(won);
    if(r===cp.R.length-1){cp.win=won[0];crowned(CUPS[k].n,cp.rounds[r][0])}
  }
  return rep;
}
// a cup or a European competition has its winner: a line in the news, and a message when it is my club
function crowned(name,t){
  const w=club(t.w),l=club(t.w===t.h?t.a:t.h),[a,b]=t.w===t.h?[t.hg,t.ag]:[t.ag,t.hg],how=t.pen?`on penalties after a ${a}–${b} draw`:t.aw?`on away goals after ${a}–${b}`:`${a}–${b}`;
  addNews('cup',`${w.name} win the ${name}, beating ${l.name} ${how}`);
  if(t.w===ST.me.cl)addMsg('club',name+' winners',`${w.name} have won the ${name}, beating ${l.name} ${how}.`);
}
/* ---------- where a cup stands, in words ---------- */
const inCup=(k,id)=>{const cp=ST.cups[k];return cp.cur.includes(id)||cp.ent.some(x=>x.includes(id))||cp.rounds.some((r,i)=>r.some(t=>t.h===id||t.a===id)||cp.byes[i].includes(id))};
const roundLow=n=>{n=n.replace(/, game \d$/,'').toLowerCase();return(/^round \d/.test(n)?'':'the ')+n};   // "the round of 32", "round 3", "the group stage"
// how far a club has got
function cupStatus(k,id=ST.me.cl){
  const cp=ST.cups[k],n=cp.rounds.length,open=cupOpen(cp),name=i=>roundLow(cp.R[i].n);if(cp.win===id)return'Winners';
  const later=cp.ent.findIndex((x,i)=>i>=n&&x.includes(id));if(later>=0)return'Enters in '+name(later);
  if(!inCup(k,id))return'Not involved';
  const at=cp.rounds.findLastIndex((r,i)=>r.some(t=>t.h===id||t.a===id)||cp.byes[i].includes(id)),t=at<0?null:cp.rounds[at].find(t=>t.h===id||t.a===id);
  if(open&&t&&t.w==null)return'In '+name(at)+(t.rp?', replay to come':', second leg to come');
  if(cp.grp&&n<3){const i=cp.grp.findIndex(x=>x.includes(id));return'Group '+(i+1)+(n?', '+ordE(cupGroup(cp,i).findIndex(x=>x.id===id)+1)+' of 4':'')}
  if(!n)return cp.R.length===1?'In the final':'Starts in '+name(0);
  if(open?t.w===id||!t:cp.cur.includes(id))return'Through to '+name(open?at+1:n);
  return(at===cp.R.length-1?'Lost ':'Out in ')+name(at);
}
