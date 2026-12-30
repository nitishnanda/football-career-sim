// Lists the transfer offers a young striker and midfielder get, then totals over five careers. Usage: node test/offers.js
const fs=require('fs'),D=__dirname+'/../data/',src=__dirname+'/../src';
const code=fs.readdirSync(src).filter(f=>/^[0-4]\d-.*\.js$/.test(f)).sort().map(f=>fs.readFileSync(src+'/'+f,'utf8')).join('\n');const REAL=JSON.parse(fs.readFileSync(D+'world.json'));for(const k of['rating','wages','euro'])REAL[k]=JSON.parse(fs.readFileSync(D+k+'.json'));
const E=new Function('REAL',code+'\nreturn{newCareer,youthYear,pickAcademy,step,closePend,applyOffer,ARCH,calcRole,getST:()=>ST,club,LGN}')(REAL);
let kept=0,same=0,loans=0,n=0,low=0,forlow=0,home=0,none=0,s=0,far=0;
for(let i=0;i<5;i++){E.newCareer({seed:'of'+i,name:'T',nat:'England',pos:['ST','CM','W','CB','AM'][i],tier:[2,2,3,1,1][i]});const ST=E.getST();
 while(ST.phase!=='retired'&&ST.me.age<30){if(ST.phase==='youth'){if(ST.pend)E.pickAcademy(0);else E.youthYear();continue}
  if(ST.pend){if(ST.pend.t==='season'){const me=ST.me,cur=E.club(me.parent>=0?me.parent:me.cl),T=ST.pend.opts.filter(o=>o.k==='transfer');s++;if(!T.length)none++;
    for(const o of T){const c=E.club(o.c),a=E.LGN[c.lg],b=E.LGN[cur.lg];n++;if(c.base<cur.base-8)low++;if(a.country!==b.country&&a.tier>1)forlow++;if(a.country===b.country)home++}
    if(i<2&&me.age>=19&&me.age<=26)console.log(me.pos,me.age,'ovr'+me.ovr,cur.name+'('+cur.base.toFixed(0)+')','<-',T.map(o=>E.club(o.c).name+'('+E.club(o.c).base.toFixed(0)+' '+o.role+')').join(', '));
    let b=ST.pend.opts.findIndex(o=>o.k==='transfer'&&o.role==='starter'&&o.sell==='ok'&&E.club(o.c).base>=cur.base);if(b<0)b=ST.pend.opts.findIndex(o=>o.k==='loan'&&o.sell==='ok');if(b<0)b=ST.pend.opts.findIndex(o=>['keep','stay','return'].includes(o.k));b=Math.max(0,b);const o=ST.pend.opts[b];if(o.k==='loan'){loans++;if(o.role==='youth')kept=NaN}E.applyOffer(b);if(o.k!=='retire'){if(ST.me.role===o.role)kept++;else kept=NaN;if(E.calcRole()===o.role)same++}}else E.closePend();continue}
  E.step()}}
console.log('offers/summer',(n/s).toFixed(1),'summers with none',none+'/'+s,'| 8+ weaker',(100*low/n).toFixed(0)+'%','foreign lower division',(100*forlow/n).toFixed(0)+'%','same country',(100*home/n).toFixed(0)+'%');
console.log('roles as promised',kept+'/'+s,'| still his role after the summer',same+'/'+s,'| loans',loans);
const bad=[[!(kept>0),'a role other than the offer said, or a loan to another youth team'],[same/s<.75,'the promised role is often not his real one'],[low/n>.05,'offers from clubs 8+ points weaker'],[forlow/n>.04,'offers from foreign lower divisions']].filter(x=>x[0]);console.log(bad.length?'FAIL: '+bad.map(x=>x[1]).join(', '):'OFFERS OK');process.exit(bad.length?1:0);
