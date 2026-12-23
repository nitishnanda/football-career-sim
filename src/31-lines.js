/* Match stat lines and ratings for every player, from a model fitted on real per-match data (scripts/fit_ratings.py).
   Each stat is drawn per 90 for the position, scaled by possession, player quality and (for the user) attributes and archetype,
   with real over-dispersion; the rating is the fitted linear model of those stats plus result, clamped 3-10. */
const RM=REAL.rating||null;
const RAVG=RM?6.98:6.8;
const GSK=['shoff','sotng','kpx','pas','pmiss','tk','bl','ic','duw','dul','drs','drf','past','fd','fc','off','sv','yc'];
const SATT={shoff:'sho',sotng:'sho',kpx:'pas',pas:'pas',pmiss:'pas',tk:'def',bl:'def',ic:'def',duw:'phy',dul:'phy',drs:'dri',drf:'dri',past:'def',fd:'dri',fc:'def',off:'pac',sv:'ref',yc:'def'};
const GATT={pas:'kic',pmiss:'kic',sv:'ref'};
const XMAP={shoff:'sh',sotng:'sh',kpx:'kp',pas:'kp',drs:'dr',drf:'dr',tk:'tk',ic:'tk',bl:'tk',duw:'tk'};
function gammaS(g,k){if(k<1)return gammaS(g,k+1)*Math.pow(g.r()||1e-9,1/k);const d=k-1/3,c=1/Math.sqrt(9*d);for(;;){let x,v;do{x=g.norm(0,1);v=1+c*x}while(v<=0);v=v*v*v;const u=g.r();if(u<1-.0331*x*x*x*x||Math.log(u)<.5*x*x+d*(1-v+Math.log(v)))return d*v}}
function cnt(g,mu,disp){if(mu<=0)return 0;if(disp<=1.03)return g.pois(mu);const k=mu/(disp-1);return g.pois(gammaS(g,k)*mu/k)}
// g: optional random stream for the part of a rating no box-score stat explains (model residual)
// the unexplained part of a rating (style, noise), in rating points: it goes to the Impact category (see 32-breakdown.js)
const ratingNoise=(pos,g)=>g?g.norm(0,(RM.model[pos]||RM.model.CM).sd||.25):0;
function ratingOf(pos,f,g){return rateOf(pos,bkScores(pos,f,ratingNoise(pos,g)))}
// q: number (player overall) or function(stat)->effective quality; xm: archetype multipliers; vol: extra spread for dribble-heavy styles
function simLine(g,pos,min,gl,as,gf,ga,poss,opx,q,xm,vol,red,gcOn){
  const G=RM.gen[pos]||RM.gen.CM,f={m90:min/90,short:min<25?1:0,g:gl,g2:Math.max(0,gl-1),a:as};
  for(const s of GSK){
    const P=G[s];if(!P)continue;const[m,kp,kq,d]=P,qq=typeof q==='function'?q(s):q;
    let mu=m*min/90*Math.exp(kp*(poss-.5)+kq*(qq-G.qref))*((xm&&xm[XMAP[s]])||1);
    if(s==='sv')mu*=opx;
    f[s]=cnt(g,mu,(s==='drs'||s==='drf')?d*(vol||1):d);
  }
  f.pmiss=Math.min(f.pmiss,f.pas);
  const gc=gcOn!=null?gcOn:(min>=85?ga:Math.min(ga,Math.floor(ga*min/90+g.r())));
  f.gc=(pos==='GK'||pos==='CB'||pos==='FB')?gc:0;f.cs=(gc===0&&min>=60&&(pos==='GK'||pos==='CB'||pos==='FB'||pos==='DM'))?1:0;
  f.win=gf>ga?1:0;f.loss=gf<ga?1:0;f.gd=clamp(gf-ga,-3,3);f.rc=red?1:0;
  f.pw=g.chance(.012*min/90)?1:0;f.pcm=pos==='CB'||pos==='FB'?(g.chance(.01*min/90)?1:0):0;
  if(pos!=='GK'&&f.sotng+gl>0&&gl===0&&g.chance(.015))f.pm=1;
  return f;
}
const possOf=(sh,sa,g,neutral)=>clamp((neutral?.5:.52)+.011*(sh.m-sa.m)+g.norm(0,.03),.3,.72);
// Same model without drawing every stat: expected stat counts plus the matching random spread. Used for AI players
// in matches the user does not see in detail, so a season sims fast; the distribution matches simLine.
// The model is compiled once per position into flat arrays (FM): every category score is a weighted sum of stats, so
// the weights are worked out up front. Draws the same random numbers in the same order as before.
const _FM={},_MU=new Float64Array(GSK.length),_RW=new Float64Array(5),_SC=[0,0,0,0,0],_LV=new Float64Array(11);
const GIX={};GSK.forEach((k,i)=>GIX[k]=i);
function fastModel(pos){
  if(_FM[pos])return _FM[pos];
  const G=RM.gen[pos]||RM.gen.CM,GP=RM.gen[pos]||{},M=RM.model[pos]||RM.model.CM,w=M.w,n=GSK.length;
  const on=new Uint8Array(n),m0=new Float64Array(n),kp=new Float64Array(n),kq=new Float64Array(n),vr=new Float64Array(n),W=new Float64Array(n),cat=new Int8Array(n).fill(-1);
  GSK.forEach((s,i)=>{const P=G[s];if(P){on[i]=1;m0[i]=P[0];kp[i]=P[1];kq[i]=P[2];vr[i]=(w[s]||0)**2*P[3]}W[i]=w[s]||0;BKSTL.forEach((ks,c)=>{if(ks.includes(s))cat[i]=c})});
  // what an average game contributes, by category: a part that scales with minutes and a part that does not (win, loss)
  const e1=[0,0,0,0,0],e0=[0,0,0,0,0];
  BKSTL.forEach((ks,c)=>ks.forEach(k=>{const v=w[k]||0;if(k==='win'||k==='loss')e0[c]+=v*bkExp(pos,k,1,GP);else e1[c]+=v*bkExp(pos,k,1,GP)}));
  e1[1]+=.5*((w.g||0)*bkExp(pos,'g',1,GP)+(w.g2||0)*bkExp(pos,'g2',1,GP));e1[2]+=.3*(w.a||0)*bkExp(pos,'a',1,GP);
  const B=BKP[pos]||BKP.CM;
  return _FM[pos]={on,m0,kp,kq,vr,W,cat,e1,e0,qref:G.qref,sd2:(M.sd||.25)**2,g:w.g||0,g2:w.g2||0,a:w.a||0,win:w.win||0,loss:w.loss||0,gd:w.gd||0,gc:w.gc||0,cs:w.cs||0,c:B.c,k:B.sd.map(x=>B.k*x),kb:B.sd.map(x=>B.k*x*B.b)};
}
function ratingFast(g,pos,min,gl,as,gf,ga,poss,opx,q,acc,gcOn){
  const F_=fastModel(pos),mu=_MU,n=GSK.length,m=min/90,r=_RW;let v=0;
  for(let i=0;i<n;i++){
    if(!F_.on[i]){mu[i]=0;continue}
    let x=F_.m0[i]*min/90*Math.exp(F_.kp[i]*(poss-.5)+F_.kq[i]*(q-F_.qref));if(i===GIX.sv)x*=opx;
    mu[i]=x;v+=F_.vr[i]*x;
  }
  if(acc)addFast(acc,mu,gl,as,g);
  const gc=gcOn!=null?gcOn:(min>=85?ga:ga*min/90),back=pos==='GK'||pos==='CB'||pos==='FB';
  for(let c=0;c<5;c++)r[c]=-F_.e1[c]*m-F_.e0[c];
  for(let i=0;i<n;i++)if(F_.cat[i]>=0)r[F_.cat[i]]+=F_.W[i]*mu[i];
  const G=F_.g*gl+F_.g2*Math.max(0,gl-1),A=F_.a*as;
  r[0]+=G+A+(gf>ga?F_.win:0)+(gf<ga?F_.loss:0)+F_.gd*clamp(gf-ga,-3,3);r[1]+=.5*G;r[2]+=.3*A;
  if(back)r[4]+=F_.gc*gc;if(gc===0&&min>=60&&(back||pos==='DM'))r[4]+=F_.cs;
  r[0]+=g.norm(0,Math.sqrt(v+F_.sd2));
  for(let c=0;c<5;c++)_SC[c]=clamp(F_.c+r[c]/(r[c]>0?F_.kb[c]:F_.k[c]),-1,1);
  return rateOf(pos,_SC);
}
// addLine for the flat arrays (same order as XK)
function addFast(acc,u,gl,as,g){
  const I=GIX,v=_LV;
  v[0]=u[I.shoff]+u[I.sotng]+gl;v[1]=u[I.kpx]+as;v[2]=u[I.drs];v[3]=u[I.drs]+u[I.drf];v[4]=u[I.tk];v[5]=u[I.ic];v[6]=u[I.pas];v[7]=u[I.pas]-u[I.pmiss];v[8]=u[I.duw]+u[I.dul];v[9]=u[I.duw];v[10]=u[I.sv];
  for(let i=0;i<11;i++){const fl=Math.floor(v[i]);acc[i]=(acc[i]||0)+fl+(g.r()<v[i]-fl?1:0)}
}
// What moved a rating: each stat's contribution relative to an average full game at the position
const FLAB={g:'Goals',g2:'Extra goals',a:'Assists',shoff:'Shots off target',sotng:'Shots on target (saved)',kpx:'Key passes',pas:'Passes',pmiss:'Misplaced passes',tk:'Tackles',bl:'Blocks',ic:'Interceptions',duw:'Duels won',dul:'Duels lost',drs:'Dribbles completed',drf:'Dribbles lost',past:'Dribbled past',fd:'Fouls won',fc:'Fouls committed',yc:'Yellow card',rc:'Red card',pw:'Penalty won',pcm:'Penalty conceded',pm:'Penalty missed',off:'Offsides',sv:'Saves',gc:'Goals conceded',cs:'Clean sheet',win:'Win',loss:'Defeat',gd:'Goal difference'};
function rateParts(pos,f){
  if(!RM||!f)return[];const M=RM.model[pos]||RM.model.CM,G=RM.gen[pos]||{},out=[];
  for(const k in FLAB){const w=M.w[k];if(!w)continue;const base=G[k]?G[k][0]*(f.m90||1):0,d=w*((f[k]||0)-base);if(Math.abs(d)>=.04)out.push([FLAB[k],d,f[k]||0])}
  return out.sort((a,b)=>Math.abs(b[1])-Math.abs(a[1])).slice(0,6);
}

// season totals for a player's stat line, kept as a small integer array (it is saved for every player).
// Unseen matches add expected counts, rounded at random so the totals stay unbiased.
const XK=['sh','kp','dr','dra','tk','ic','pa','pc','du','duw','sv'];
function addLine(acc,f,gl,as,g){
  const v=[(f.shoff||0)+(f.sotng||0)+gl,(f.kpx||0)+as,f.drs||0,(f.drs||0)+(f.drf||0),f.tk||0,f.ic||0,f.pas||0,(f.pas||0)-(f.pmiss||0),(f.duw||0)+(f.dul||0),f.duw||0,f.sv||0];
  for(let i=0;i<v.length;i++){let x=v[i];if(g){const fl=Math.floor(x);x=fl+(g.r()<x-fl?1:0)}acc[i]=(acc[i]||0)+x}
}
const xv=(p,k)=>{const x=p.x;if(!x)return 0;return Array.isArray(x)?(x[XK.indexOf(k)]||0):(x[k]||0)};
