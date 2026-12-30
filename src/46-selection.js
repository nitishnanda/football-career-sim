/* Selection: head-to-head with the players competing for your place decides who starts. */
const PARGA={ST:.55,W:.45,AM:.45,CM:.22,DM:.1,FB:.15,CB:.05,GK:0};
const clubSS=(me,k)=>['lg','cup','eu'].reduce((a,x)=>a+((me.ss[x]&&me.ss[x][k])||0),0);
// cl and fresh ask about another club, or the start of a season, when nobody has played yet
function selData(cl=ST.me.cl,fresh){
  const me=ST.me,c=club(cl),sided=!!SIDED[me.pos],k=sided?1:NSL[me.pos],par=PARGA[me.pos]||.2,w=ap=>fresh?0:Math.min(1,ap/10);
  const ap=clubSS(me,'ap'),rn=clubSS(me,'rn'),avg=rn?clubSS(me,'rs')/rn:null,ga=ap?(clubSS(me,'g')+clubSS(me,'a'))/ap:0;
  const f=(ovr,av,n,gr)=>ovr+w(n)*(av?9*(av-RAVG):0)+w(n)*3*(gr-par);
  let L=(byPos(c)[me.pos]||[]).filter(p=>p.id!==(me.p&&me.p.id));
  // a winger or full-back fights for the shirt on his own flank; the other flank's first choice is busy there, its reserves can cross over at a cost
  if(sided){const ob=L.find(p=>p.sd!==me.sd);L=L.filter(p=>p!==ob)}
  L=L.slice(0,k+4);
  const rows=L.map(p=>{const av=p.ap?p.rs/p.ap:null,gr=p.ap?(p.g+p.a)/p.ap:0;return{p,ovr:p.ovr,avg:av,ga:gr,ap:p.ap,sel:f(p.ovr,av,p.ap,gr)+1.2-(sided&&p.sd!==me.sd?SWAPM:0)}}).sort((a,b)=>b.sel-a.sel);
  const mySel=f(me.ovr,avg,ap,ga)+((me.trust||60)-60)*.08;
  const gate=rows[k-1]?rows[k-1].sel:mySel-6,margin=mySel-gate,rank=rows.filter(r=>r.sel>mySel).length+1;
  const ps=clamp(.5+.12*margin,.03,.97);
  return{k,rows,mySel,margin,rank,ps,gate,me:{ovr:me.ovr,avg,ga,ap,mn:clubSS(me,'mn'),st:clubSS(me,'st')}};
}
const roleFromPs=ps=>ps>=.7?'starter':ps>=.3?'rotation':'bench';
// this player's debut/rotation/starter-ready ages (see BRKAGE in 10-data.js), nudged by their own club's situation:
// an established, clearly-better incumbent at the same position pushes the timeline back (up to +3 years); a
// position with no senior options at all pulls it forward, since a desperate club bloods youth early
function effBrk(me,cl=me.cl){
  if(!me.brk)me.brk=rollBrk(R(ST.seed+'|P|brk|'+me.name),me.pos,me.tier);
  let adj=0;
  if(cl>=0){
    const c=club(cl),L=(byPos(c)[me.pos]||[]).filter(p=>p.id!==(me.p&&me.p.id));
    if(L.length)adj=clamp((Math.max(...L.map(p=>p.ovr))-(me.ovr||me.base||50))*.08,-2,3);
    else adj=-1.5;
  }
  return{d:clamp(me.brk.d+adj,15,27),r:clamp(me.brk.r+adj,15,30),s:clamp(me.brk.s+adj,15,33)};
}
// below the debut age: pure development, in the U18s. Between debut and rotation age: fringe first-team
// involvement. Between rotation and starter-ready age: a trusted squad player, but not yet first-choice.
// Past starter-ready age: the normal merit-based selection takes over fully.
const calcRole=(cl=ST.me.cl,fresh)=>{
  const me=ST.me;
  if(cl<0)return'youth';
  const b=effBrk(me,cl);
  // a season of senior games is a squad player's season, whatever his age says
  const played=Math.max(me.ss&&me.ss.lg?clubSS(me,'ap'):0,((me.rows||[]).filter(r=>!r.youth).pop()||{}).ap||0);
  // the U18s end at 18, and nobody who is already good enough for this club's squad stays there, whenever his debut was due
  const grown=me.age>=19||me.age>=16&&me.ovr>=club(cl).base-8;
  if(me.age<b.d)return played>=10||grown?'bench':'youth';
  if(me.age<b.r)return'bench';
  if(me.age<b.s)return'rotation';
  return roleFromPs(selData(cl,fresh).ps);
};

// the players in front of him for a place, best first
const aheadOfMe=()=>{const s=selData();return s.rows.filter(r=>r.sel>s.mySel).slice(0,3).map(r=>r.p)};
// who keeps him out of the team, in words, or null when nobody does
const aheadWhy=()=>{const me=ST.me;if(me.role==='youth'||me.cl<0||me.inj>0||me.sus>0)return null;const s=selData(),p=aheadOfMe()[0];if(s.rank<=s.k||!p)return null;
  const a=Math.round(p.ovr),b=Math.round(me.ovr);return`${p.n} is ahead of you: ${a>b?a+' to your '+b:'the manager picks him for now'}`};
// what he did for the U18s, in every season so far
const u18Sum=k=>ST.me.rows.reduce((n,r)=>n+(r.y?r.y[k]:0),0)+(ST.phase==='play'&&ST.me.ss.yth[k]||0);
// Every change of role in a career goes through here. me.first is the season of his first place in the first team, and ST.promo marks it for the app until he has seen it
function setRole(r){
  const me=ST.me;me.role=r;if(r==='youth'||me.first!=null||me.cl<0)return;
  me.first=ST.promo=ST.season;
  const c=club(me.cl),ap=u18Sum('ap'),up=aheadOfMe().map(p=>p.n);
  addMsg('club',"You're in the first team",`${c.name} have moved you up${ap?' after '+plural(ap,'game')+' and '+plural(u18Sum('g'),'goal')+' for the U18s':' from the academy'}. You start as a ${{starter:'starter',rotation:'rotation player',bench:'squad player'}[r]}. ${up.length?(up.length>1?up.slice(0,-1).join(', ')+' and ':'')+up[up.length-1]+(up.length>1?' are':' is')+' ahead of you for a place.':'Nobody is ahead of you for a place.'}`);
}

/* Ballon d'Or voters tire of the same winner: each consecutive win costs a slice of the score. */
function bdoStreak(name,isMe){let n=0;for(let i=ST.hof.length-1;i>=0;i--){const b=ST.hof[i].bdo;if(b&&(isMe?b.me:(b.n===name&&!b.me)))n++;else break}return n}
const bdoWins=(name,isMe)=>ST.hof.reduce((n,h)=>n+(h.bdo&&(isMe?h.bdo.me:(h.bdo.n===name&&!h.bdo.me))?1:0),0);
const bdoAdj=(sc,isMe,name)=>{const w=bdoWins(name,isMe);return w?sc*(1-.08*Math.min(bdoStreak(name,isMe),4)-.02*Math.min(w,6)):sc};
