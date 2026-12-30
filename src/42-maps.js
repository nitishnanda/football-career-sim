/* Where on the pitch he was. matchSpots places every shot, assist and touch as a match is played; the iPhone app draws only those, so an older match has none.
   shotPts and touchPts below make places up from the totals, for the website alone (50-ui.js, 54-season.js). */
const HEATX=10,HEATY=8;
// shots are [x,y,xg,flag] on half a pitch 100 by 62 with the goal at the top (flag 1 goal, 2 header); touches t and assists a are [x,y] on a whole one, 100 by 64, attacking right
function matchSpots(pos,sd,st,seed){
  const g=R(seed),wide=pos==='W'||pos==='FB',coin=g.chance(.5)?'L':'R',side=wide?sd||coin:null,y0=side?(side==='L'?.22:.78):.5,dev=side?.1:.2,zx={ST:.8,W:.7,AM:.62,CM:.5,DM:.4,FB:.45,CB:.3,GK:.08}[pos];
  const list=(k,f)=>Array.from({length:Math.max(0,k)},f),hd=({ST:.22,W:.1,AM:.07,CM:.07,DM:.08,FB:.06,CB:.3,GK:0})[pos]||.1,r=Math.round;
  const s=list(st.sh,()=>{
    const head=g.chance(hd),inb=head||g.chance(pos==='ST'?.72:pos==='W'?.5:.38),x=clamp(inb?50+g.norm(0,head?7:9):50+g.norm(0,19),inb?26:6,inb?74:94),y=inb?(head?g.int(3,11):g.int(3,16)):g.int(18,36);
    const dx=(x-50)*.72,dy=y*.94,d=Math.hypot(dx,dy),xg=clamp(.9*Math.exp(-d/7.5)*(.5+.5*dy/d)*(head?.65:1),.02,.9);   // metres: nearer and straighter is likelier to go in
    return[r(x),y,r(xg*100)/100,head?2:0];
  });
  for(let k=Math.min(st.g,s.length);k>0;k--){   // which of them went in: the better the chance, the likelier
    const left=s.filter(p=>!(p[3]&1));let at=g.r()*left.reduce((t,p)=>t+p[2],0);
    (left.find(p=>(at-=p[2])<=0)||left[left.length-1])[3]|=1;
  }
  const spot=(x,y)=>[r(clamp(x,.02,.98)*100),r(clamp(y,.03,.97)*64)];
  return{sd:side,s,a:list(st.a,()=>spot(.7+g.norm(0,.08),.5+g.norm(0,.2))),t:list(clamp(r((st.pa+st.tk+st.ic+st.dr+st.sh+st.kp)*.85+6),8,100),()=>spot(zx+g.norm(0,.14),y0+g.norm(0,dev)))};
}
// a shot's place on the whole pitch
const onPitch=p=>({x:100-p[1]*14.5/17.5,y:14+(p[0]-22)*36/56});
// the season's recorded shots and where he touched the ball, for the club he is at now
function seasonSpots(){
  const me=ST.me,m=me.shots;
  return m&&m.y===ST.season&&m.cl===me.cl?m:{y:ST.season,cl:me.cl,L:[],heat:Array(HEATX*HEATY).fill(0)};
}
function keepSpots(map){
  const m=ST.me.shots=seasonSpots();m.L.push(...map.s);
  for(const[x,y]of map.t)m.heat[Math.min(HEATY-1,Math.floor(y/64*HEATY))*HEATX+Math.min(HEATX-1,Math.floor(x/100*HEATX))]++;
}
// the season's club shots on half a pitch, 100 by 62 with the goal at the top. h is a header, b inside the box, g a goal, l from the last match
function shotPts(){
  const me=ST.me,ss=me.ss,sh=Math.max(clubSS(me,'sh'),clubSS(me,'g')),g=clubSS(me,'g'),hd=({ST:.22,W:.1,AM:.07,CM:.07,DM:.08,FB:.06,CB:.3,GK:0})[me.pos]||.1,R0=R(ST.seed+'|sm|'+ST.season+'|'+me.cl),n=Math.min(sh,260);
  const lm=ST.last&&ST.last.st&&logKind(ST.last)==='c'?ST.last.st:null,last=lm?Math.min(lm.sh,n):0,pts=[];
  for(let i=0;i<n;i++){
    const head=R0.chance(hd),inb=head||R0.chance(me.pos==='ST'?.72:me.pos==='W'?.5:.38);
    let x=inb?50+R0.norm(0,head?7:9):50+R0.norm(0,19),y=inb?(head?R0.int(3,11):R0.int(3,16)):R0.int(18,36);
    x=inb?clamp(x,26,74):clamp(x,6,94);
    const b=y<=17&&x>=22&&x<=78;                       // the 18-yard box on this drawing
    pts.push({x,y,h:head&&b,b,g:0,l:i>=n-last});
  }
  // most goals are from inside the box. The last match's are among its own shots
  const score=(L,need)=>{
    const ix=L.map(p=>[p,R0.r()]).sort((a,b)=>(a[0].b?0:1)-(b[0].b?0:1)||a[1]-b[1]).map(x=>x[0]);
    for(const p of ix){if(need<=0)break;if(R0.chance(p.b?.9:.35)){p.g=1;need--}}
    for(const p of ix){if(need<=0)break;if(!p.g){p.g=1;need--}}
    return Math.max(0,need);
  };
  const mine=lm?Math.min(lm.g,g):0,left=score(pts.filter(p=>!p.l),Math.min(g,n)-Math.min(mine,last));
  score(pts.filter(p=>p.l),Math.min(mine,last)+left);
  return pts;
}
// my touches, goals, assists and other shots in a match I played in, on a pitch of 100 by 64, attacking to the right
function touchPts(r){
  const s=r.st,me=ST.me,g=R('map|'+r.wk+r.h+r.a+r.hg+r.ag+r.c),line=((r.lu||[])[r.sd]||[]).find(x=>x.me),pos=line?line.pos:me.pos,zx={ST:.8,W:.7,AM:.62,CM:.5,DM:.4,FB:.45,CB:.3,GK:.08}[pos];   // he may have changed position since
  const n=clamp(Math.round((s.pa+s.tk+s.ic+s.dr+s.sh+s.kp)*.85+6),8,100),wide=pos==='W'||pos==='FB',coin=wide&&g.chance(.5)?'L':'R',sd=wide?me.sd||coin:null;
  const side=sd?(sd==='L'?.22:.78):.5,dev=sd?.1:.2,list=(k,f)=>Array.from({length:Math.max(0,k)},f),min=e=>(e.mt||e.m)+"'",y=d=>clamp(.5+g.norm(0,d),.02,.98)*64;
  const touches=list(n,()=>({x:clamp(zx+g.norm(0,.14),.03,.98)*100,y:clamp(side+g.norm(0,dev),.05,.95)*64}));
  const goals=r.evs.filter(e=>e.me).map(e=>({x:93,y:y(.08),min:min(e)})),assists=r.evs.filter(e=>e.am).map(e=>({x:70,y:y(.2),min:min(e)})),shots=list(s.sh-s.g,()=>({x:clamp(84+g.norm(0,4),70,98),y:y(.14)}));
  return{sd,pos,touches,goals,assists,shots,att3:Math.round(s.pa*({ST:.5,W:.5,AM:.45,CM:.3,DM:.15,FB:.28,CB:.1,GK:0}[pos])+s.sh+s.kp),box:Math.round(s.sh*.8+s.kp*.7+s.dr*.5+s.g*.5),press:Math.round(s.ic*.5+s.tk*.5)};
}
