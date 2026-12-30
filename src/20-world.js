let ST=null;
const SQ=[['GK',2],['CB',4],['FB',4],['DM',2],['CM',3],['AM',2],['W',4],['ST',3]];
const NSL={GK:1,CB:2,FB:2,DM:1,CM:1,AM:1,W:2,ST:1};
/* Four peaks. Ability is built from three components that age differently, each with its own curve (all share the climb to 21, F):
     physical   stamina, strength, jumping, pace: peaks early (about 23-25), fades from the late 20s
     technical  first touch, dribbling, skills, finishing and passing technique: peaks mid-to-late 20s, fades slowly
     IQ         decisions, positioning, shot selection, pass quality: keeps rising into the 30s and fades last
   An archetype is a mix of the three (MIXA; positions have a default, MIXP, used for generated players), so a pace-based winger peaks
   early and a deep-lying playmaker late. The mixes were fitted so the statistical peak of each archetype matches the median peak age of its
   real example players (see data/ref_careers.txt and scripts/fit_peaks.py). Statistical peak is not a fourth curve: it is the same three
   components weighted toward what produces numbers (technique and especially IQ, less raw athleticism, SMUL), so goal and assist share
   follows it. Each player also has personal shifts (pks, tks, iqs: years) so some peak early and some late; they are blended in from age 21 to 27. */
function mkComp(pk,pw,a,b){
  const c=F.slice(),f21=F[14];let loss=0,i=0;
  for(let age=22;age<=43;age++){
    if(age<pk){const t=(age-21)/(pk-21);c[age-7]=f21+(1-f21)*(1-(1-t)*(1-t))}
    else if(age<=pk+pw)c[age-7]=1;
    else{loss+=Math.min(.04,a+b*i++);c[age-7]=Math.max(.3,1-loss)}   // a component never loses more than 4% of its peak in a year
  }
  return c;
}
const COMPS=[mkComp(23,2,.010,.006),mkComp(26,3,.004,.003),mkComp(30,4,.004,.002)],SMUL=[.6,1,1.5],CNAME=['Physical','Technical','IQ'];
const MIXP={ST:[0.35,0.53,0.11],W:[0.32,0.52,0.15],AM:[0.16,0.61,0.23],CM:[0.25,0.40,0.35],DM:[0.26,0.26,0.48],FB:[0.38,0.25,0.37],CB:[0.39,0.09,0.52],GK:[0.30,0.30,0.40]};
const MIXA={"ST|Poacher":[.40,.50,.10],"ST|Playmaking Forward":[.25,.60,.15],"ST|Target Man":[.05,.65,.30],"ST|Complete Forward":[.35,.55,.10],"W|Inside Forward":[.35,.50,.15],"W|Traditional Winger":[.40,.55,.05],"W|Flashy Winger":[.40,.55,.05],"W|Pace Abuser":[.80,.20,0],"AM|Classic No.10":[.25,.65,.10],"AM|Shadow Striker":[.40,.55,.05],"AM|Dribbling Ten":[.70,.30,0],"CM|Deep-Lying Playmaker":[0,.20,.80],"CM|Box-to-Box":[.50,.30,.20],"CM|Advanced Creator":[.35,.35,.30],"DM|Anchor":[.25,.25,.50],"DM|Ball Winner":[.50,.30,.20],"DM|Regista":[.15,.30,.55],"FB|Attacking Wing-Back":[.40,.25,.35],"FB|Inverted Full-Back":[.55,.20,.25],"FB|Defensive Full-Back":[.40,.25,.35],"CB|Stopper":[.20,.10,.70],"CB|Ball-Playing Defender":[.20,.10,.70],"CB|Recovery Defender":[.85,.05,.10],"GK|Shot-Stopper":[.15,.35,.50],"GK|Sweeper Keeper":[.15,.35,.50]};
// an archetype belongs to one position, but a player can be filed in another (Mbappé as a striker with a winger's pace game): its mix still applies
const ARCHPOS={};for(const p in ARX)for(const a in ARX[p])ARCHPOS[a]=p;
const mixOf=(pos,arch)=>MIXA[pos+'|'+arch]||MIXA[(ARCHPOS[arch]||'')+'|'+arch]||MIXP[pos]||[.33,.34,.33];
// a component's value at an age, with a personal shift blended in between 21 and 27 (teenage development is untouched)
function compAt(ci,a,sh){a=clamp(a,7,43);if(sh)a=clamp(a-sh*clamp((a-21)/6,0,1),7,43);const T=COMPS[ci],i=Math.floor(a),f=a-i;return f?T[i-7]*(1-f)+T[Math.min(36,i-6)]*f:T[i-7]}
const _mx={};
function blendMax(w){const k=w.join();if(_mx[k]!=null)return _mx[k];let m=0;for(let a=21;a<=43;a++){let r=0;for(let c=0;c<3;c++)r+=w[c]*COMPS[c][a-7];if(r>m)m=r}return _mx[k]=m}
// share of peak ability (or output, with sm=SMUL) at an age for a mix w and personal shifts sh=[physical,technical,iq]
function curveAt(w,a,sh,sm){
  if(sm)w=norm3(w.map((x,i)=>x*sm[i]));
  let r=0;for(let c=0;c<3;c++)r+=w[c]*compAt(c,a,sh&&sh[c]);
  const f21=F[14],mx=blendMax(w);return r<=f21?r:f21+(r-f21)/(mx-f21)*(1-f21);
}
const norm3=w=>{const s=w[0]+w[1]+w[2];return[w[0]/s,w[1]/s,w[2]/s]};
const pkShiftOf=n=>{const h=hashStr('pks|'+n);return Math.round(((h%1000)/1000+((h>>>10)%1000)/1000-1)*5.5*10)/10};
const tkShiftOf=n=>{const h=hashStr('tks|'+n);return Math.round(((h%1000)/1000+((h>>>10)%1000)/1000-1)*5.5*10)/10};
const iqShiftOf=n=>{const h=hashStr('iqs|'+n);return Math.round(((h%1000)/1000+((h>>>10)%1000)/1000-1)*8*10)/10};
// a player's personal shifts, assigned from his name the first time they are needed
function shiftsOf(p){if(p.pks==null)p.pks=pkShiftOf(p.n||'');if(p.tks==null)p.tks=tkShiftOf(p.n||'');if(p.iqs==null)p.iqs=iqShiftOf(p.n||'');return[p.pks,p.tks,p.iqs]}
// share of peak ability: pos/arch pick the mix; sh the personal shifts (omit both for the shared climb only)
function fAge(a,pos,arch,sh){if(!pos)return F[clamp(Math.round(a),7,43)-7];return curveAt(mixOf(pos,arch),a,sh)}
const fOf=(p,a)=>fAge(a,p.pos,p.arch,shiftsOf(p));
// output relative to ability: how much more (or less) a player produces than his ability alone says, at his age
function outRatio(p,a){const w=mixOf(p.pos,p.arch),sh=shiftsOf(p);return curveAt(w,a,sh,SMUL)/curveAt(w,a,sh)}
const ovrAt=(pa,age,dv,p)=>clamp(Math.round(pa*fOf(p,age)+dv),25,98);
/* Attribute-level aging. Each attribute follows its own mix of the three components, so pace and strength fade first while passing,
   positioning and shot selection hold up. attrAging gives each attribute's offset, in rating points, against what the player's overall
   curve alone would say (zero up to 21, where all components are the same curve). refresh() adds it before re-centring, so the overall
   rating is untouched: a 33-year-old winger loses pace and keeps his passing, he does not lose points of overall twice. */
const ATTC={pac:[1,0,0],phy:[1,0,0],dri:[.35,.65,0],sho:[0,.65,.35],pas:[0,.5,.5],def:[.45,0,.55],div:[.6,.4,0],han:[0,1,0],kic:[0,.5,.5],ref:[1,0,0],pos:[0,0,1]};
// goalkeepers keep group-level attributes (reflexes, diving, handling, kicking, positioning): their ageing, by component
function gkAging(me,keys){
  const sh=shiftsOf(me),w=mixOf(me.pos,me.arch),a=me.age,o={};
  let raw=0;for(let c=0;c<3;c++)raw+=w[c]*compAt(c,a,sh[c]);
  for(const k of keys){const m=ATTC[k]||[.33,.34,.33];let s=0;for(let c=0;c<3;c++)s+=m[c]*compAt(c,a,sh[c]);o[k]=me.base*(s/raw-1)}
  return o;
}
// peak windows for the tile: the years each component is within 1% of its best, and the years output is within 1% of its best
function peakWindows(p){
  const sh=shiftsOf(p),w=mixOf(p.pos,p.arch),win=fn=>{let m=0;for(let a=16;a<=43;a++)m=Math.max(m,fn(a));let lo=null,hi=null;for(let a=16;a<=43;a++)if(fn(a)>=m*.99){if(lo==null)lo=a;hi=a}return[lo,hi]};
  return{ph:win(a=>compAt(0,a,sh[0])),te:win(a=>compAt(1,a,sh[1])),iq:win(a=>compAt(2,a,sh[2])),st:win(a=>curveAt(w,a,sh,SMUL)),ab:win(a=>curveAt(w,a,sh))};
}
const club=id=>id>=1000?ST.X.clubs[id-1000]:isU21(id)?u21Club(u21Of(id)):ST.W.clubs[id];   // from 1000: src/22-euro-clubs.js, under-21 teams: src/47-cups.js
// countries only met at a continental cup, by the names their players would have
const OPPOOL={Chile:'esp',Ecuador:'esp',Paraguay:'esp',Peru:'esp',Venezuela:'esp',Bolivia:'esp','Ivory Coast':'afr',Egypt:'afr',Algeria:'afr',Cameroon:'afr',Tunisia:'afr',Mali:'afr','South Africa':'afr',Iran:'asa',Australia:'eng','Saudi Arabia':'asa',Uzbekistan:'asa',Qatar:'asa',Iraq:'asa',Canada:'eng','Costa Rica':'esp',Panama:'esp',Jamaica:'eng',Honduras:'esp'};
const poolOf=n=>POOLS[n]?n:(NATS.find(x=>x[0]===n)||[n,OPPOOL[n]||'eng'])[1];

const SLOPE=.034,FSA=1.1,FSD=1.4,EFC=.6;   // FS undoes the shrinkage in the fitted strengths (right for forecasting one match, but it compresses a whole simulated league); EFC caps a club effect
const MINSQ={GK:2,CB:3,FB:3,DM:1,CM:2,AM:1,W:3,ST:2};
const DON={CB:['FB','DM','CM'],FB:['W','CB','DM','CM'],DM:['CM','CB','AM'],CM:['DM','AM','W'],AM:['CM','W','ST'],W:['AM','ST','FB','CM'],ST:['W','AM'],GK:[]};
const TM={1:75,2:66,3:59,4:54},TS={1:5.5,2:3.5,3:3,4:2.8},CADJ={England:1.5,Spain:.5,Germany:0,Italy:0,France:-1.5};

// first names and surnames of today's real players of a country, for when the short lists have run out. Nobody gets a real player's full name
let _WN=null;
function wideNames(nat){
  if(!_WN){_WN={all:[[],[]]};for(const c of REAL.clubs)for(const[t,,,,n]of c.players){const w=t.replace(/\s*\(.*\)$/,'').split(' ');if(w.length!==2||/\./.test(t))continue;for(const k of[n,'all']){const x=_WN[k]=_WN[k]||[[],[]];x[0].push(w[0]);x[1].push(w[1])}}}
  const x=_WN[nat];return x&&x[0].length>=40?x:_WN.all;
}
let _RN=null;
const realNames=()=>_RN||(_RN=[...new Set(REAL.clubs.concat(...Object.values(REAL.hist||{}).map(h=>Object.values(h).map(c=>({players:c.p})))).flatMap(c=>c.players.map(p=>p[0])))]);
function addPlayer(g,c,pos,ovr,age,pa,real){
  const W=ST.W,id=W.free.length?W.free.pop():W.pl.length;
  let n,nat;
  if(real){n=real.n;nat=real.nat}
  else{nat=g.chance(.5)?LGN[c.lg].nat:g.pick(NATS)[0];const pl=POOLS[poolOf(nat)];n=g.pick(pl[0])+' '+g.pick(pl[1]);
    const nm=W._nm||(W._nm=new Set(realNames().concat(W.pl.filter(Boolean).map(x=>x.n))));
    for(let t=0;nm.has(n)&&t<14;t++)n=g.pick(pl[0])+' '+g.pick(pl[1]);
    while(nm.has(n)){const w=wideNames(nat);n=g.pick(w[0])+' '+g.pick(w[1])}
    nm.add(n)}
  const sh=[pkShiftOf(n),tkShiftOf(n),iqShiftOf(n)],p={id,n,nat,pos,age,pks:sh[0],tks:sh[1],iqs:sh[2],pa:Math.round((pa||ovr/fAge(age,pos,null,sh))*10)/10,dv:0,ovr,cl:c.id,g:0,a:0,ap:0,rs:0,eg:0,cs:0,pk:age>=29?Math.min(ovr+12,Math.round(ovr/fAge(age,pos,null,sh))):ovr,sd:undefined,fl:undefined,fk:undefined,gs:null,asr:null,pf:null,gm:null,mn:0,st:0,x:[],zp:0,o0:null,ovf:null,ce:null,wg:null,jn:null,_sfa:null,_sf:1};   // every field a player can ever have is listed here, in one order, so the engine can read players fast. pk: best rating reached (estimated for veterans at the start)
  if(SIDED[pos])p.sd=(real&&real.sd)||pickSide(c,n,pos);
  if(real&&real.fl)p.fl=1;
  if(!real)p.fk=1;   // made-up regen or signing: not a real player
  if(real&&real.gs!=null){p.gs=real.gs;p.asr=real.asr;p.pf=real.pf}
  if(real&&real.gm!=null)p.gm=Math.round(real.gm*100)/100;   // growth-speed multiplier: how closely a young player follows the nominal age curve   // evidence: share of team goals/assists and performance vs position
  W.pl[id]=p;c.sq.push(id);c._bp=null;return p;
}

// summer top-up: only when a position falls below its minimum, with a youth regen or a signing
const SQT={1:26,2:25,3:24,4:23};   // first-team squad sizes clubs keep (real top-flight squads carry 25-28)
function newArrival(g,c,pos){
  if(g.chance(TURN.youth)){   // academy graduate or young signing: potential spread around the club's level, rarely world class
    const pa=clamp(c.base-2+g.norm(0,6),45,94),age=g.int(17,19);   // academy graduates: mostly squad-level, the odd gem
    addPlayer(g,c,pos,Math.round(pa*fAge(age,pos)),age,pa);
  }else{
    const ovr=c.base-4+g.norm(0,4)+(g.chance(.08)?g.int(3,6):0);       // squad signings come in below the starters
    addPlayer(g,c,pos,Math.round(clamp(ovr,38,93)),g.int(22,29));
  }
}
// Players also leave the game's world (lower leagues, abroad, retirement): each summer a club lets go of up to TURN.n fringe players
// past TURN.age, which opens places for academy graduates. Without this nobody leaves before 34 and squads get older every season.
const TURN={n:3,p:.75,age:25,youth:.72};
function trimSquad(g,c){
  const W=ST.W,bp=byPos(c),out=[];
  for(const pos in bp)bp[pos].forEach((p,i)=>{if(i>NSL[pos]&&p.age>=TURN.age&&p.ovr<c.base-2)out.push(p)});
  out.sort((a,b)=>(a.ovr-a.age*.3)-(b.ovr-b.age*.3));
  for(const p of out.slice(0,TURN.n))if(g.chance(TURN.p)){p.cl=-1;W.free.push(p.id);c.sq=c.sq.filter(x=>x!==p.id)}
  c._bp=null;
}
function fillSquad(g,c){
  const have={};for(const id of c.sq){const p=ST.W.pl[id];have[p.pos]=(have[p.pos]||0)+1}
  for(const[pos,n]of Object.entries(MINSQ))for(let r=have[pos]||0;r<n;r++){newArrival(g,c,pos);have[pos]=(have[pos]||0)+1}
  const T=LGN[c.lg].eu?20:SQT[LGN[c.lg].tier]||23;
  while(c.sq.length<T){   // replace departures where the squad is thinnest relative to a normal shape
    const pos=Object.keys(MINSQ).sort((a,b)=>(have[a]||0)/MINSQ[a]-(have[b]||0)/MINSQ[b])[0];
    newArrival(g,c,pos);have[pos]=(have[pos]||0)+1;
  }
}

/* Position corrections for the 2026 snapshot, whose generic "Midfielder"/"Attacker" labels file some wingers as central midfielders or strikers and some
   attacking midfielders as central ones. Only players whose real role is clear (applied to the snapshot, not the 2013-2025 squads, which are labelled correctly). */
const POSFIX={'Vinícius Júnior':'W','Raphinha':'W','Bradley Barcola':'W','Igor Paixão':'W','Noni Madueke':'W','Kenan Yıldız':'W','Désiré Doué':'W','Jamie Leweling':'W','Iñaki Williams':'W','Giuliano Simeone':'W','Martin Ødegaard':'AM','Phil Foden':'AM','Álex Baena':'AM','Hakan Çalhanoğlu':'DM','Jurriën Timber':'FB','Maximilian Beier':'ST'};
let _PF=null;
const posFix=(n,pos)=>{if(!_PF){_PF={};for(const k in POSFIX)_PF[norm0(k)]=POSFIX[k]}return _PF[norm0(n||'')]||pos};
const hasPosFix=n=>{posFix('');return _PF[norm0(n||'')]!==undefined};   // a corrected position is not re-shuffled by the squad-balance rule
/* Wingers and full-backs have a side. The engine plays them all as 'W' / 'FB'; sd ('L' or 'R') decides how they are named (LW / RW, LB / RB) and
   which flank they are drawn on. Known players have their real side; the others are split so a squad's top two wingers (and top two full-backs)
   are one of each. */
const SIDED={W:1,FB:1};
const plab=p=>SIDED[p.pos]&&p.sd?(p.sd==='L'?'L':'R')+p.pos.slice(-1)+'':p.pos==='W'?'W':p.pos;
const pname=p=>p.pos==='W'?(p.sd==='L'?'Left winger':p.sd==='R'?'Right winger':'Winger'):p.pos==='FB'?(p.sd==='L'?'Left-back':p.sd==='R'?'Right-back':'Full-back'):POSN[p.pos];
const WSIDE_L="Vinícius Júnior,Rafael Leão,Khvicha Kvaratskhelia,Neymar,Son Heung-min,Luis Díaz,Alejandro Garnacho,Jérémy Doku,Raheem Sterling,Jack Grealish,Marcus Rashford,Anthony Gordon,Cody Gakpo,Nico Williams,Allan Saint-Maximin,Kingsley Coman,Ryan Giggs,Ronaldinho,Lorenzo Insigne,Callum Hudson-Odoi,Bradley Barcola,Kenan Yıldız,Igor Paixão,Mykhailo Mudryk,Jadon Sancho,Christos Tzolis,Eden Hazard,Franck Ribéry,Jack Harrison,Wilfried Zaha,"
 +"Nuno Mendes,Alphonso Davies,Theo Hernández,Alejandro Grimaldo,Marc Cucurella,Federico Dimarco,Riccardo Calafiori,Andrew Robertson,Marcelo,Roberto Carlos,Paolo Maldini,Oleksandr Zinchenko,Alejandro Balde,Milos Kerkez,Lewis Hall,Antonee Robinson,Ben Chilwell,Luke Shaw,Ferland Mendy,Rayan Aït-Nouri,Nico O'Reilly,Álvaro Carreras,Adrien Truffert,Tyrick Mitchell,Vitaliy Mykolenko,Nathaniel Brown,Maximilian Mittelstädt,Jordi Alba";
const WSIDE_R="Mohamed Salah,Bukayo Saka,Lamine Yamal,Michael Olise,Bryan Mbeumo,Antoine Semenyo,Jarrod Bowen,Raphinha,Riyad Mahrez,Ángel Di María,Arjen Robben,Luís Figo,Theo Walcott,Daniel James,Adama Traoré,Rodrygo,Estêvão Willian,Noni Madueke,Christian Pulisic,Ismaïla Sarr,Pedro Neto,Mohammed Kudus,Antony,Amad Diallo,Savinho,Désiré Doué,Serge Gnabry,Leroy Sané,Gareth Bale,Ousmane Dembélé,Giuliano Simeone,Kevin Schade,"
 +"Achraf Hakimi,Trent Alexander-Arnold,Reece James,Pedro Porro,Jeremie Frimpong,Diogo Dalot,Kyle Walker,Dani Carvajal,Dani Alves,Philipp Lahm,João Cancelo,Jurriën Timber,Tino Livramento,Matheus Nunes,Joško Stanišić,Josip Stanišić,Jules Koundé,Malo Gusto,Matty Cash,Neco Williams,Ben White,Benjamin Pavard,Rico Lewis,Michael Kayode,Julian Ryerson,Pierre Kalulu,Andrea Cambiaso,Giovanni Di Lorenzo,Marcos Llorente,Jonathan Clauss";
let _WS=null;
function knownSide(n){if(!_WS){_WS={};for(const x of WSIDE_L.split(','))_WS[norm0(x)]='L';for(const x of WSIDE_R.split(','))_WS[norm0(x)]='R'}return _WS[norm0(n||'')]}
const sideHash=n=>hashStr('side|'+n)%2?'L':'R';
// a new winger / full-back joins the flank the club has fewer of
function pickSide(c,n,pos){const k=knownSide(n);if(k)return k;let l=0,r=0;for(const id of c.sq){const q=ST.W.pl[id];if(q&&q.pos===pos){if(q.sd==='L')l++;else if(q.sd==='R')r++}}return l<r?'L':r<l?'R':sideHash(n)}
// sides for one squad's players of a position, listed best first: real sides stand, the rest fill the thinner flank in order
function assignSides(arr){
  const m=new Map();let l=0,r=0;
  for(const x of arr){const k=x.conv?null:knownSide(x.n);if(k){m.set(x,k);if(k==='L')l++;else r++}}
  arr.forEach((x,i)=>{
    if(m.has(x))return;
    // a starter takes the opposite flank to the other starter if that one is settled; otherwise the thinner flank
    const o=i<2?m.get(arr[1-i]):null,s=o?(o==='L'?'R':'L'):l<r?'L':r<l?'R':sideHash(x.n);
    m.set(x,s);if(s==='L')l++;else r++;
  });
  return m;
}
/* Players stay in the position the data gives them. When a squad is short somewhere, a player may only be moved there if he is genuinely listed at two
   positions (POSALT, from club sites), or if the data only calls him a "CM" (its generic midfielder label), which can be an AM or DM. Anything else is
   filled with a generated player instead of turning, say, a winger into a full-back. */
const POSALT={'Ben White':['FB'],'Jurriën Timber':['CB'],'Trent Alexander-Arnold':['CM'],'Joshua Kimmich':['FB','CM'],'João Cancelo':['FB'],'Kyle Walker':['CB'],'Reece James':['CM'],'Rico Lewis':['CM'],'Oleksandr Zinchenko':['CM'],"Nico O'Reilly":['W'],'Marc Cucurella':['CB'],'Alphonso Davies':['W'],'Jeremie Frimpong':['W'],'Lewis Hall':['CM'],'Matheus Nunes':['CM'],'Rayan Aït-Nouri':['W'],'Declan Rice':['DM'],'Martin Ødegaard':['CM'],'Bernardo Silva':['W','AM'],'Phil Foden':['W'],'Kai Havertz':['ST'],'Julián Álvarez':['AM'],'Marcus Thuram':['W'],'Kylian Mbappé':['W'],'Ousmane Dembélé':['ST'],'Gabriel Jesus':['W'],'Eberechi Eze':['W'],'Ryan Gravenberch':['CM'],'Martín Zubimendi':['CM'],'Aurélien Tchouaméni':['CB'],'Eduardo Camavinga':['FB'],'Federico Valverde':['FB','W'],'Jules Koundé':['FB'],'Cole Palmer':['W'],'Alexis Mac Allister':['DM'],'Moisés Caicedo':['DM'],'Enzo Fernández':['DM'],'Sandro Tonali':['DM'],'Bruno Guimarães':['DM'],'Rodri':['CM'],'Pedri':['AM'],'Florian Wirtz':['W'],'Jamal Musiala':['W'],'Luis Díaz':['ST'],'Bryan Mbeumo':['ST']};
let _PA=null;
const canSwitch=(x,pos)=>{if(x.pos==='CM'&&(pos==='AM'||pos==='DM'))return true;if(!_PA){_PA={};for(const k in POSALT)_PA[norm0(k)]=POSALT[k]}const a=_PA[norm0(x.n||'')];return!!a&&a.includes(pos)};
/* What a market value (EUR m) says about a rating. Values were much lower in the past: in 2013 the tenth most valuable player was worth 45, in 2026 130. So in a season
   with real squads a player gets the rating that his place among the players of the five top divisions has in a 2026 start (TOPR: place, rating).
   Careers from before this (no ST.hs) keep the old scale, or his own overall would fall behind everyone else's. */
const TOPR=[[1,92],[3,89],[10,86],[20,84],[50,82],[100,79.5],[200,77],[300,75],[500,73],[800,70],[1200,66.3],[1600,63.3],[2000,61]];
const rawRating=(v,age,pos)=>65+.9*Math.log(Math.max(v,.05)/5)/.155-Math.max(0,24-age)*.9+(pos==='GK'?3:0);
const _VS={};
function valScale(y){
  if(_VS[y])return _VS[y];
  const a=Object.values(REAL.hist[y]).flatMap(c=>c.p.filter(p=>p[4]>0).map(p=>rawRating(p[4],y-p[2],p[1]))).sort((x,z)=>z-x);
  return _VS[y]=TOPR.filter(([r])=>r<=a.length).map(([r,t])=>[a[r-1],t]);
}
// a rating on the old scale (raw value) on the scale of season y
function eraRating(r,y){
  const S=valScale(y),i=S.findIndex(([a])=>r>=a);
  if(i<=0){const[a,t]=S[i?S.length-1:0];return t+r-a}
  const[a,ta]=S[i-1],[b,tb]=S[i];return tb+(ta-tb)*(r-b)/(a-b||1);
}
function valRating(v,age,pos,y=ST.season){
  const r=rawRating(v,age,pos);return ST.hs&&REAL.hist&&REAL.hist[y]?eraRating(r,y):r;
}
/* The all-time greats in their great years: never rated below this, whatever their price that summer. Nobody else is lifted.
   [birth year, [first season, last season, rating]...]. The year of birth keeps out a namesake, such as the younger Luis Suárez.
   Only peaks inside the seasons the data has (2013 on), and 2026 for those still at theirs */
const GREATS={'Lionel Messi':[1987,[2013,2019,94]],'Cristiano Ronaldo':[1985,[2013,2018,93]],
  'Manuel Neuer':[1986,[2013,2015,93]],'Luis Suárez':[1987,[2013,2016,93]],'Neymar':[1992,[2015,2017,93]],
  'Luka Modrić':[1985,[2017,2018,93]],'Mohamed Salah':[1992,[2017,2018,93],[2024,2024,93]],'Virgil van Dijk':[1991,[2018,2019,93]],
  'Kevin De Bruyne':[1991,[2019,2022,93]],'Robert Lewandowski':[1988,[2019,2019,93],[2020,2020,94],[2021,2021,93]],
  'Karim Benzema':[1987,[2021,2022,93]],'Kylian Mbappé':[1998,[2021,2021,93],[2022,2023,94],[2024,2026,93]],
  'Erling Haaland':[2000,[2022,2022,93],[2023,2023,94],[2024,2026,93]],'Harry Kane':[1993,[2023,2025,93]],'Rodri':[1996,[2023,2023,93]]};
function greatOvr(n,age,y=ST.season){
  const g=GREATS[n];if(!g||Math.abs(y-age-g[0])>1)return 0;
  const r=g.slice(1).find(([a,b])=>y>=a&&y<=b);return r?r[2]:0;
}
/* A career from the past saved before ratings followed their season (no ST.hs): everybody, me included, moves to that scale by the same rule, so who is above whom stays.
   What is already history (my season rows) is left as it was. */
function toEraScale(){
  const S=ST,me=S.me;if(S.hs||S.yr0+8>LAST_HIST||!REAL.hist)return false;
  const y=Math.min(S.season,LAST_HIST),to=v=>clamp(Math.round(eraRating(v,y)),25,97);
  for(const p of S.W.pl){
    if(!p)continue;const o=Math.max(to(p.ovr),greatOvr(p.n,p.age)),d=o-p.ovr;
    p.pa+=d/fOf(p,p.age);p.ovr=o;if(p.pk!=null)p.pk=Math.max(o,p.pk+d);if(p.o0!=null)p.o0+=d;p.ovf=null;
  }
  for(const c of S.W.clubs.concat(S.X?S.X.clubs.filter(Boolean):[])){for(const k of['base','b0','bs'])if(c[k]!=null)c[k]=eraRating(c[k],y);c._bp=null;c._av=null}
  const d=to(me.ovr)-me.ovr;me.pa+=d/fOf(me,me.age);me.base+=d;for(const k in me.amax||{})me.amax[k]=Math.min(99,me.amax[k]+d);
  S.hs=1;S.W.q0=S.W._q=topDist();S.W._qs=S.season;
  return true;
}
// the level of a real squad of the past: its best 14 by value
const realBase=(L,y=ST.season)=>avgOf(L.map(([,pos,by,,v])=>valRating(v,y-by,pos,y)).sort((a,b)=>b-a).slice(0,14));
// real squad -> ratings. Order within a position by caps, squad number and age; ratings hang off club strength.
function addReal(g,c,list){
  const L=list.map(([t,d,pos,by,nat,caps,no,v,m,pid,gs,asr,pf,evm])=>({gs,asr,pf,evm:evm||0,fx:pid!==0&&hasPosFix(t.replace(/\s*\(.*\)$/,'')),n:t.replace(/\s*\(.*\)$/,''),pos:pid!==0?posFix(t.replace(/\s*\(.*\)$/,''),pos):pos,age:clamp(ST.season-by,16,42),nat:nat==='United States'?'USA':(nat||LGN[c.lg].nat),caps,v:v||0,m:m||0,q:caps+(v||0)*2+(m||0)/20+(no>0&&no<=11?12:no>0&&no<=25?6:0)}));
  L.forEach(x=>{if(x.age>=24&&x.age<=31)x.q+=4});
  // Among the real squads of the past, a club without one has today's squad, but not what those players are worth today: the club's level rates them all.
  // Whoever was not 16 yet, or is in a real squad, is a made-up player instead
  const H=realSquads();
  if(H&&!isX(c.id)&&!H[c.id])L.forEach((x,i)=>{if(list[i][3]>ST.season-16||H.names.has(x.n))Object.assign(x,{n:'',mk:1,nat:'',age:g.int(19,31),q:g.r()*10});Object.assign(x,{caps:0,v:0,m:0,evm:0,pf:null,gs:null})});
  const cov=L.filter(x=>x.v>0).length/L.length;
  const cnt=p=>L.filter(x=>x.pos===p).length;
  for(const pos in NSL)while(cnt(pos)<NSL[pos]){let cv=null;for(const d of DON[pos]){if(cnt(d)<=NSL[d])continue;cv=L.filter(x=>x.pos===d&&!x.fx&&canSwitch(x,pos)).sort((a,b)=>a.q-b.q)[0];if(cv)break}if(!cv)break;cv.pos=pos;cv.conv=1}   // a converted player takes whichever flank the squad lacks
  for(const pos in NSL){
    const arr=L.filter(x=>x.pos===pos).sort((a,b)=>b.q-a.q),k=NSL[pos],made=[];
    arr.forEach((x,r)=>{
      const bump=x.caps>=80?5:x.caps>=50?3.5:x.caps>=25?2:x.caps>=10?1:0;
      let ovr=r<k?c.base+g.norm(0,3.2)+bump:c.base-4-2*Math.min(r-k,4)+g.norm(0,3)+bump*.5;
      if(x.age<22)ovr-=(22-x.age)*1.3;
      if(!(x.v>0)&&!x.mk&&cov>=.4&&x.m<400)ovr-=5+(x.age<21?4:0);  // no market value at a club that has them for its real players: fringe or academy
      // market value (EUR m) sets the rating when known; young players' values include potential, so they are discounted
      if(x.v>0)ovr=clamp(valRating(x.v,x.age,pos),c.base-14,c.base+14);
      // recent real performance (average match rating against his position, shrunk by minutes) moves the rating
      if(x.pf!=null)ovr=clamp(ovr+clamp(x.pf,-3,3)*2.2,c.base-16,c.base+16);
      ovr=Math.max(Math.round(clamp(ovr,38,95)),ST.hs||ST.season===DEFAULT_SEASON?greatOvr(x.n,x.age):0);
      // potential: young players only keep the nominal growth if their real performances back it up
      let pa,gm;
      if(x.age<24){const rel=x.evm/(x.evm+600);gm=clamp(.8+.3*(x.pf||0)*rel-(x.evm<300?.1:0),.3,1.2);pa=Math.min(96,ovr/fAge(x.age,pos,null,[pkShiftOf(x.n),tkShiftOf(x.n),iqShiftOf(x.n)]))}
      made.push({p:addPlayer(g,c,pos,ovr,x.age,pa,x.mk?null:{n:x.n,nat:x.nat,gs:x.gs,asr:x.asr,pf:x.pf,gm}),n:x.n,conv:x.conv});
    });
    // sides are settled once ratings are known, so the two players who start are one on each flank where possible
    if(SIDED[pos]){const it=made.sort((a,b)=>b.p.ovr-a.p.ovr),m=assignSides(it);for(const o of it)o.p.sd=m.get(o)}
    for(let r=arr.length;r<k;r++)addPlayer(g,c,pos,Math.round(c.base-6+g.norm(0,2)),g.int(21,30));   // a gap in the real squad: a generated player
  }
}

// Real squads for a 2013-2025 start (data/historical.json, England/Spain/Germany/Italy/France top flight only;
// earlier than 2013 isn't available -- that's as far back as the source data has full squads, not just results).
// Returns {players,ground,manager} for club id `cid` in ST.season, or `fallback` (today's single 2026/27 snapshot)
// when no real data exists for that club that season (lower divisions, or a club outside the top flight that year).
function histDataFor(cid,fallback){
  const H=REAL.hist&&REAL.hist[String(ST.season)]&&REAL.hist[String(ST.season)][String(cid)];
  const manager=(H&&H.mgr)||mgrThen(ST.season,cid)||fallback.manager;
  if(!H)return Object.assign({},fallback,{manager});
  return{players:H.p.map(([n,pos,by,nat,v,mn])=>[n,'',pos,by,nat,0,0,v,mn,0,null,null,null,0]),ground:H.gd||fallback.ground,manager};
}
// who really managed the club that August, for the clubs whose squad data does not say
const mgrThen=(s,cid)=>(REAL.managers&&REAL.managers[s]&&REAL.managers[s][cid])||null;
// a manager who arrives in the summer of a past season
function arrives(c,name){
  if(!name||mgr(c)===name){if(name)c.mgr=name;return}
  if(c.id===ST.me.cl||c.id===ST.me.parent){newEyes();addMsg('club','New manager: '+name,name+' takes over from '+mgr(c)+' for the new season. Everyone starts again in his eyes.')}
  c.mgr=name;
}
// Summer transfer window for the historic era: swap a top-flight club's whole squad for the real one, where we have
// it, instead of the usual procedural ageing/retirement/AI-transfer machinery. Runs after rollWorld's own summer
// so it has the final say; once ST.season runs past the last real season (2025) this simply finds nothing and the
// normal procedural engine carries the world on exactly as it does for a 2026-start career.
// the real squads of this season by club id, with everyone's name in names, or null when there are none
let _RS=null;
function realSquads(){
  const H=REAL.hist&&REAL.hist[String(ST.season)];if(!H)return null;
  if(!_RS||_RS.H!==H){_RS=Object.create(H);Object.defineProperties(_RS,{H:{value:H},names:{value:new Set(Object.values(H).flatMap(c=>c.p.map(p=>p[0])).concat([...xNames(ST.season)]))}})}
  return _RS;
}
function applyHistoricSeason(g){
  const H=REAL.hist&&REAL.hist[String(ST.season)];if(!H)return;
  for(const c of ST.W.clubs)if(!H[c.id])arrives(c,mgrThen(ST.season,c.id));
  const names=realSquads().names;
  for(const c of ST.W.clubs)if(!H[c.id]){   // nobody is at two clubs
    const out=c.sq.filter(id=>names.has(ST.W.pl[id].n));if(!out.length)continue;
    for(const id of out){ST.W.pl[id].cl=-1;ST.W.free.push(id)}
    c.sq=c.sq.filter(id=>!out.includes(id));c._bp=null;c._av=null;fillSquad(g,c);
  }
  for(const cid in H){
    const c=club(+cid);if(!c)continue;
    for(const id of c.sq){ST.W.pl[id].cl=-1;ST.W.free.push(id)}
    c.sq=[];c._bp=null;c._av=null;
    const hd=histDataFor(+cid,{ground:c.gd,manager:c.mgr});
    arrives(c,hd.manager);c.gd=hd.ground;
    c.base=realBase(H[cid].p);addReal(g,c,hd.players);
    fillSquad(g,c);c.base=c.b0=xLevel(c);
  }
  ST.W.q0=ST.W._q=topDist();ST.W._qs=ST.season;   // these are the real elite now, so they are this season's ceiling. The one from 2013, or a random shift, would cut them down at the first review
}
// the level of an ordinary club of a division whose clubs have no real squad, the same as in a 2026 start
const divMid=lg=>{const{tier:t,country:n}=LGN[lg];return t===1?TM[1]+CADJ[n]:t===2?(n==='England'?63.5:60):t===3?57.5:TM[t]};
/* A career that starts in the past: the division of every club, and how strong it is there (z) if it has no real squad.
   The data has the real top divisions, so those clubs are there. A place whose real club is not in the game goes to a club that was up closest to that season, and if
   there are too many clubs for the league the weakest start below. Further down every club stays as near to today's division as the sizes allow, except
   that one within two years of the top division is in the second. sc: how good each club's squad is today */
function histStart(H,sc){
  const y=ST.season,ys=Object.keys(REAL.hist),lg=[],z=[];
  const near=REAL.clubs.map((_,i)=>Math.min(7,...ys.filter(k=>REAL.hist[k][i]).map(k=>Math.abs(k-y))));
  const lv=REAL.clubs.map((_,i)=>H[i]?realBase(H[i].p):0),fit=(a,b)=>lv[b]-lv[a]||near[a]-near[b]||sc[b]-sc[a];
  for(const ct of CO){
    const D={};DVS.forEach((d,i)=>{if(d.country===ct)(D[d.tier]=D[d.tier]||[]).push(i)});
    const now=i=>DIVI[REAL.clubs[i].div],tr=i=>near[i]<=2?2:Math.max(2,DVS[now(i)].tier),size=d=>LGN[d].md/2+1;
    let L=REAL.clubs.map((_,i)=>i).filter(i=>DVS[now(i)].country===ct).sort(fit);
    for(const t in D){
      if(+t===2)L.sort((a,b)=>tr(a)-tr(b)||sc[b]-sc[a]);
      const n=D[t].reduce((s,d)=>s+size(d),0),in_=L.slice(0,n),left={};L=L.slice(n);for(const d of D[t])left[d]=size(d);
      for(const i of in_)if(left[now(i)]>0){lg[i]=now(i);left[now(i)]--}
      for(const i of in_)if(lg[i]==null){const d=D[t].find(d=>left[d]>0);lg[i]=d;left[d]--}
      for(const d of D[t]){const M=in_.filter(i=>lg[i]===d&&!H[i]).sort(fit);M.forEach((i,r)=>z[i]=+t===1?-1.2:M.length>1?1.7-3.4*r/(M.length-1):0)}
    }
  }
  return{lg,z};
}
function genWorld(){
  const g=R(ST.seed+'|world'),RC=REAL.clubs,H=realSquads();
  const sc=RC.map(c=>c.players.map(p=>Math.max(Math.log(1+10*(p[7]||0)),p[5]/30)).sort((a,b)=>b-a).slice(0,12).reduce((s,x)=>s+x,0));
  const st={};RC.forEach((c,i)=>{const k=DIVI[c.div];(st[k]=st[k]||[]).push(sc[i])});
  const ms={};for(const k in st){const a=st[k],m=a.reduce((x,y)=>x+y,0)/a.length;ms[k]=[m,Math.sqrt(a.reduce((x,y)=>x+(y-m)*(y-m),0)/a.length)||1]}
  const hs=H&&histStart(H,sc);
  RC.forEach((rc,i)=>{
    const lg=hs?hs.lg[i]:DIVI[rc.div],l=LGN[lg],z=hs?hs.z[i]:clamp((sc[i]-ms[lg][0])/ms[lg][1],-2.2,1.7);
    const base=H&&H[i]?realBase(H[i].p):(H?divMid(lg):TM[l.tier]+(l.tier===1?CADJ[l.country]:0))+TS[l.tier]*z;
    // a past season never borrows today's manager: the real one of that August, or else a made-up one
    const hd=histDataFor(i,{players:rc.players,ground:rc.ground,manager:ST.season<=LAST_HIST?null:rc.manager});
    const c={id:i,lg,name:rc.name,gd:hd.ground,mgr:hd.manager,base,b0:base,sq:[],t:{p:0,w:0,d:0,l:0,gf:0,ga:0}};
    if(!c.mgr)c.mgr=genMgr(c);ST.W.clubs.push(c);addReal(g,c,hd.players);
    const bp=byPos(c),used={};let tot=0;
    for(const pos of SLOTS){const k=used[pos]=used[pos]||0;used[pos]++;tot+=((bp[pos]||[])[k]||{ovr:c.base}).ovr}
    c.base=c.b0=tot/11;
    const used2={},xi=[];for(const pos of SLOTS){const k=used2[pos]=used2[pos]||0;used2[pos]++;const p=(bp[pos]||[])[k];if(p)xi.push({p,pos})}
    const st=strength(xi);c._o=st.o;c._d=st.d;
  });
  // club effect: what real results say beyond the squad ratings (system, manager, cohesion), per division and centred on it
  // measured in the division where the evidence came from; carried over at 35% when a club has since moved division
  // in the past those results say nothing yet: every club starts from its squad, and rollEffects gives it its own year
  if(H){for(const c of ST.W.clubs)c.ea=c.ed=c.ea0=c.ed0=0;rollEffects(R(ST.seed+'|L|effect|start'))}
  const bySrc={};if(!H)ST.W.clubs.forEach(c=>{const f=RC[c.id].fit;if(f)(bySrc[f[3]]=bySrc[f[3]]||[]).push(c)});
  for(const k in bySrc){
    const cs=bySrc[k];if(cs.length<4)continue;
    const m=f=>cs.reduce((s,c)=>s+f(c),0)/cs.length,ma=m(c=>RC[c.id].fit[0]),md=m(c=>RC[c.id].fit[1]),mo=m(c=>c._o),mdd=m(c=>c._d);
    cs.forEach(c=>{const f=RC[c.id].fit,sc=DVS[c.lg].short===k?1:.35;c.ea=clamp(((f[0]-ma)*FSA-SLOPE*(c._o-mo))*sc,-EFC,EFC);c.ed=clamp(((f[1]-md)*FSD-SLOPE*(c._d-mdd))*sc,-EFC,EFC);c.ea0=c.ea;c.ed0=c.ed});
  }
  ST.W.q0=topDist();   // the real world's elite: how good the 300 best players are at the start
  seedWages();
}

function byPos(c){
  if(c._bp)return c._bp;
  const o={};for(const id of c.sq){const p=ST.W.pl[id];(o[p.pos]=o[p.pos]||[]).push(p)}
  for(const k in o)o[k].sort((a,b)=>b.ovr-a.ovr);
  return c._bp=o;
}

// one summer of ageing, retirements and replacements for every NPC squad
const QN=300;
function topDist(){return ST.W.pl.filter(p=>p&&p.cl>=0&&!isX(p.cl)).map(p=>p.ovr).sort((a,b)=>b-a).slice(0,QN)}
// Keeps the number of world-class players stable from season to season, as in real football, by ranking players and
// pulling anyone above the start-of-game rating at their rank back to it (order is kept; ordinary players are untouched).
// The ceiling moves a little each season (a shared shift plus small noise per rank), so some years have a deeper crop of
// stars than others, as in real football, while the long-run size of the elite stays where the real world is.
function eliteCeiling(){
  const W=ST.W,g=R(ST.seed+'|L|elite|'+ST.season),q=[];
  const sh=W.esh=clamp(.6*(W.esh||0)+g.norm(0,.35),-1,1);   // drifts gradually rather than jumping year to year
  for(let i=0;i<W.q0.length;i++){let v=W.q0[i]+sh+g.norm(0,.35);if(i>0)v=Math.min(v,q[i-1]);q.push(v)}
  return q;
}
function holdEliteTail(){
  const W=ST.W;if(!W.q0)return;
  const q=W._qs===ST.season&&W._q?W._q:(W._q=eliteCeiling(),W._qs=ST.season,W._q);
  const P=W.pl.filter(p=>p&&p.cl>=0&&!isX(p.cl)).sort((a,b)=>b.ovr-a.ovr||(b.ovf||b.ovr)-(a.ovf||a.ovr));
  for(let i=0;i<Math.min(QN,P.length);i++){const c=Math.round(q[i]);if(P[i].ovr>c){P[i].ovr=c;P[i].o0=c}}
}
/* System effect: what a club gets beyond its players (coaching, cohesion, style), as a shift in its goal rates (ea attack, ed defence).
   It drifts each summer toward a level set by the club's own history (EF.keep of its starting effect) and its standing in the
   division (EF.st per rating point above or below the division average), with fresh noise. Noise replaces what the drift removes,
   so the spread between clubs stays as wide in season 20 as in season 1. */
const EF={rho:.75,keep:.6,st:.026,sd:.035,both:.03};
function rollEffects(g){
  const by={};for(const c of ST.W.clubs)(by[c.lg]=by[c.lg]||[]).push(c);
  for(const k in by){
    const L=by[k],m=L.reduce((s,c)=>s+c.b0,0)/L.length;
    for(const c of L){
      if(c.ea0==null){c.ea0=c.ea||0;c.ed0=c.ed||0}
      const z=EF.st*clamp(c.b0-m,-7,7),n=g.norm(0,EF.both),t=(e0)=>EF.keep*e0+z;
      c.ea=clamp(t(c.ea0)+EF.rho*((c.ea||0)-t(c.ea0))+n+g.norm(0,EF.sd),-EFC,EFC);
      c.ed=clamp(t(c.ed0)+EF.rho*((c.ed||0)-t(c.ed0))+n+g.norm(0,EF.sd),-EFC,EFC);
    }
    const ma=L.reduce((s,c)=>s+c.ea,0)/L.length,md=L.reduce((s,c)=>s+c.ed,0)/L.length;for(const c of L){c.ea-=ma;c.ed-=md}   // centred, so goals per game do not drift
  }
}
function ageClub(g,c){
  const W=ST.W;c._bp=null;
  for(const id of c.sq.slice()){
    const p=W.pl[id],dvN=clamp(p.dv*.75+g.norm(0,1.5),-8,8),o0=p.o0!=null?p.o0:p.ovr;
    p.age++;p.dv=dvN;const nom=ovrAt(p.pa,p.age,dvN,p);
    p.ovr=p.gm!=null&&p.age<=25&&nom>o0?Math.round(o0+p.gm*(nom-o0)):nom;p.o0=p.ovr;p.ovf=null;p.pk=Math.max(p.pk||p.ovr,p.ovr);
    if(p.age>=43||(p.age>=34&&g.chance((p.age-33)*.17))){p.cl=-1;W.free.push(id);c.sq=c.sq.filter(x=>x!==id)}
  }
  // what a club is pulled back to moves over the years, loosely tied to where it began (bs): no club stays the best for good
  if(c.lg<NTOP){c.bs=c.bs==null?c.b0:c.bs;c.b0+=g.norm(0,1.8)+.05*(c.bs-c.b0)}
  c.base=clamp(c.b0+.8*(c.base-c.b0)+g.norm(0,1.2),c.b0-7,c.b0+7);
}
/* Careers that began in the past before the clubs without a real squad got a level of their own (no ST.lv): they had today's strength, and the best of them were above
   the real giants. Once, in the next summer, each one above what suits its division comes down to it, on the scale of the real squads of that career: an ordinary club in a top division
   (a little more after the last real season, when it has had years to grow), the best of a normal year further down. */
function levelOld(){
  if(ST.lv)return;ST.lv=1;if(!REAL.hist||ST.yr0+8>=DEFAULT_SEASON)return;
  const H=REAL.hist[Math.min(ST.season,LAST_HIST)],top=ST.W.clubs.filter(c=>H[c.id]&&c.lg<NTOP),mid=c=>divMid(c.lg);
  const sh=avgOf(top.map(c=>xLevel(c)-mid(c)));let n=0;
  for(const c of ST.W.clubs){
    if(H[c.id])continue;
    const max=mid(c)+sh+(c.lg<NTOP?ST.season>LAST_HIST?4:0:2.2*TS[LGN[c.lg].tier]),d=xLevel(c)-max;c.b0=Math.min(c.b0,max);c.base=Math.min(c.base,max);if(d<=0)continue;n++;
    for(const id of c.sq){const p=ST.W.pl[id];p.pa=Math.max(30,p.pa-d/fOf(p,p.age));p.ovr=Math.max(30,Math.round(p.ovr-d));p.o0=p.ovr;p.ovf=null}
    c._bp=null;c._av=null;
  }
  if(n)addMsg('club','Clubs brought into line',plural(n,'club')+' that had no real squad for this era had been too strong. They now suit their divisions. Your own rating and your history have not changed.');
}
function rollWorld(){
  const W=ST.W,g=R(ST.seed+'|L|roll|'+ST.season);
  for(const c of W.clubs)ageClub(g,c);
  rollEffects(R(ST.seed+'|L|effect|'+ST.season));
  // summer: contracts run out, veterans are released, clubs trade; only then are remaining gaps filled with new players
  ensureContracts(g);releaseVeterans(g);summerWindow(g);
  for(const c of W.clubs){trimSquad(g,c);fillSquad(g,c)}
  if(!W.q0)W.q0=topDist();   // older saves: anchor on the current world
  holdEliteTail();
  applyHistoricSeason(g);levelOld();
  tellMoves();
  rollWages(g);
}
