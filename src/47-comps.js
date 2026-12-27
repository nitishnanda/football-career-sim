/* The domestic cups, and playing a slot of the calendar. Every club in the country enters, lower divisions first, the top flight joins later; single-leg ties.
   The European competitions are in 47-euro.js. */
const CUPWK=[2,7,11,15,21,25,33,38];
const ENTRY={2:{2:0,1:1},3:{3:0,2:1,1:2},4:{4:0,3:0,2:1,1:2}};
const p2=n=>{let p=1;while(p*2<=n)p*=2;return p};
const topLg=lg=>LGN.findIndex(l=>l.country===LGN[lg].country&&l.tier===1);

function planCup(lg){
  const clubs=ST.W.clubs.filter(c=>LGN[c.lg].country===LGN[lg].country),T=Math.max(...clubs.map(c=>LGN[c.lg].tier)),tbl=ENTRY[Math.min(T,4)]||ENTRY[2],ent=[];
  for(const c of clubs){const r=tbl[Math.min(LGN[c.lg].tier,4)]||0;(ent[r]=ent[r]||[]).push(c.id)}
  for(let i=0;i<ent.length;i++)ent[i]=ent[i]||[];
  const sizes=[];let surv=0;
  for(let r=0;r<ent.length||surv>1;r++){
    const f=surv+(ent[r]?ent[r].length:0);if(f<2)break;sizes.push(f);
    if(f===2)break;const P=p2(f),m=f===P?f/2:f-P;surv=f-m;
  }
  const nm=n=>n===2?'Final':n===4?'Semi-final':n===8?'Quarter-final':n===16?'Round of 16':n===32?'Round of 32':null;
  return{nr:sizes.length,sizes,names:sizes.map((f,r)=>nm(f)||('Round '+(r+1))),ent,cur:[],rounds:[],byes:[],win:null};
}
// the draw for round r is a pure function of the seed, so it can be shown before it is played
function cupDraw(lg,r){
  const cp=ST.cup[lg],field=cp.cur.concat(cp.ent[r]||[]),g=R(ST.seed+'|L|cupdraw|'+ST.season+'|'+lg+'|'+r),f=field.length;
  if(f<2)return{ties:[],byes:field,field};
  const P=p2(f),m=f===P?f/2:f-P,s=field.slice().sort((a,b)=>club(b).base-club(a).base+(g.r()-.5)),byes=s.slice(0,f-2*m),pool=g.shuffle(s.slice(f-2*m)),ties=[];
  for(let i=0;i<pool.length;i+=2)ties.push({h:pool[i],a:pool[i+1]});
  return{ties,byes,field};
}
const cupRoundOf=(cp,i)=>i-(CUPWK.length-cp.nr);
function initComps(field){
  ST.cup=LGN.slice(0,NTOP).map((_,lg)=>planCup(lg));
  ST.cup.forEach(cp=>{cp.cur=(cp.ent[0]||[]).slice()});   // round 0 entrants are the starting field; later entrants join when their round comes
  ST.cup.forEach(cp=>{cp.ent[0]=[]});
  initEurope(field);
}
// the fixture my club plays in a slot, if any (null when not involved)
function slotFixture(s,id){
  if(s.t==='cup'){
    const lg=topLg(club(id).lg),cp=ST.cup[lg],r=cupRoundOf(cp,s.r);if(r<0||r>=cp.nr)return null;
    const d=cupDraw(lg,r),t=d.ties.find(x=>x.h===id||x.a===id);return t?{c:LGN[lg].cup+' · '+cp.names[r],o:t.h===id?t.a:t.h,h:t.h===id,neutral:r===cp.nr-1}:(d.byes.includes(id)?{bye:1,c:LGN[lg].cup+' · '+cp.names[r]}:null);
  }
  if(s.t==='eu')for(const k of euKeys()){
    const e=ST.eu[k];
    if(s.p==='lp'){const f=(e.lp.fx[s.m-1]||[]).find(x=>x[0]===id||x[1]===id);if(f)return{c:euLabel(k,s),o:f[0]===id?f[1]:f[0],h:f[0]===id,k}}
    else{const rs=e.rounds[s.rd],t=rs&&rs.find(x=>(x.h===id||x.a===id)&&x.w==null);if(t){const home=s.rd===4?true:(s.leg===1?t.h===id:t.a===id);return{c:euLabel(k,s),o:t.h===id?t.a:t.h,h:home,k,neutral:s.rd===4}}}
  }
  return null;
}

/* ---------- playing a slot ---------- */
function playCupSlot(s,inSen,decide,report){
  const W=ST.W,me=ST.me;let rep=null;
  for(let lg=0;lg<NTOP;lg++){
    const cp=ST.cup[lg],r=cupRoundOf(cp,s.r);if(r<0||r>=cp.nr)continue;
    const{ties,byes}=cupDraw(lg,r),done=[],fin=r===cp.nr-1;
    for(const t of ties){
      const hc=W.clubs[t.h],ac=W.clubs[t.a],mine=inSen(t.h,t.a),rk=ST.season+'|cup'+r+'|'+t.h+'|'+t.a,pl=mine?decide('cup',rk):null;
      const res=koPlay(hc,ac,rk,{detail:mine,me:mine?me:null,play:pl,side:mine?(me.cl===t.h?0:1):-1,neutral:fin});
      t.hg=res.hg;t.ag=res.ag;t.pen=res.pen?1:0;t.w=res.w;done.push(res.w);
      if(mine)rep=report(res,'cup',LGN[lg].cup+' · '+cp.names[r],hc,ac,pl);
    }
    cp.rounds[r]=ties;cp.byes[r]=byes;cp.cur=byes.concat(done);if(fin)cp.win=done[0];
  }
  return rep;
}
/* ---------- where a competition stands, in words ---------- */
// how far my club has got in the domestic cup
function cupStatus(lg){
  const me=ST.me,tl=topLg(lg),cp=ST.cup[tl];let last=-1;
  cp.rounds.forEach((r,i)=>{if(r&&(r.some(t=>t.h===me.cl||t.a===me.cl)||(cp.byes[i]||[]).includes(me.cl)))last=i});
  if(cp.win===me.cl)return'Winners';
  const alive=cp.cur.includes(me.cl);
  if(last>=0&&!alive)return'Out in the '+cp.names[last].toLowerCase();
  if(alive)return cp.rounds.length>=cp.nr?'Season over':'Through to the '+cp.names[Math.min(cp.nr-1,cp.rounds.length)].toLowerCase();
  return cp.rounds.length?'Not involved':'Enters in '+(cp.names[cp.ent.findIndex(x=>x.includes(me.cl))]||'a later round').toLowerCase();
}
