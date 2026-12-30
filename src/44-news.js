/* What people say about him after the things worth talking about. Only what happened goes in: nothing hidden such as his
   potential, and no named website or gadget, so it reads right from 2013 on. ST.buzz is new: an older save starts with none. */
const HOME='A home fan',AWAY='A rival fan',NEU='A neutral',PRESS='Local paper',PUNDIT='A pundit';
const bzNow=()=>ST.season*60+((ST.slots&&ST.slots[ST.si-1]||{}).w||0);
// posts: [[who, text], …]. Two or three of them are kept, the same ones every time for the same moment
function buzz(head,posts){
  const w=(ST.slots&&ST.slots[ST.si-1]||{}).w,g=R(ST.seed+'|buzz|'+bzNow()+'|'+head),p=posts.slice();
  while(p.length>g.int(2,3))p.splice(g.int(0,p.length-1),1);
  (ST.buzz=ST.buzz||[]).unshift({t:head,p,s:label(ST.season)+(w?' · wk '+w:'')});
  if(ST.buzz.length>30)ST.buzz.pop();
}
// after one of his matches. A hat-trick, a first goal, a winner's final or a red card always; other good or bad days at most every six weeks
function buzzMatch(r,m,red){
  const me=ST.me,n=me.name,gf=r.sd?r.ag:r.hg,ga=r.sd?r.hg:r.ag,opp=r.sd?r.h:r.a,score=gf+'–'+ga;
  const won=gf>ga||(!!r.wn&&r.wn===(r.sd?r.a:r.h)),senior=r.k!=='y';
  if(!senior)return;
  const goals=['lg','cup','eu','nat'].reduce((t,k)=>t+(me.ss[k]?me.ss[k].g:0),0),first=m.g>0&&goals===m.g&&!me.rows.some(x=>x.g>(x.y?x.y.g:0));
  if(m.g>=3)buzz(`${n} ${m.g===3?'hits a hat-trick':'scores '+m.g} against ${opp}`,[[HOME,`${m.g} goals. I was there and I'm still not over it.`],[AWAY,`We couldn't get near ${n}. Simple as that.`],[PRESS,`The match ball goes home with ${n} after a ${score} to remember.`],[NEU,`That's the performance of the weekend.`]]);
  else if(first)buzz(`${n} opens his senior account against ${opp}`,[[HOME,`First one! Remember where you were.`],[PRESS,`A first senior goal for ${n}, in a ${score} game.`],[NEU,`Nothing like the first. Look at that celebration.`]]);
  else if(/· Final$/.test(r.c)&&m.g>0&&won)buzz(`${n} scores as the final is won against ${opp}`,[[HOME,`A goal in a final. ${n} can have anything they want in this town.`],[AWAY,`Gutted. ${n} turned up when it mattered.`],[PUNDIT,`Big games find out players. This one found out ${n} could handle it.`]]);
  else if(red)buzz(`${n} sent off against ${opp}`,[[HOME,`What was ${n} thinking?`],[AWAY,`Off you go. Enjoy the ban.`],[PUNDIT,`No complaints. It was a red.`]]);
  else if(bzNow()-(ST.buzzAt||0)<6)return;
  else if(m.g>=2||m.rating>=9)buzz(m.g>=2?`${n} scores ${m.g} against ${opp}`:`${n} runs the show against ${opp}`,[[HOME,`${n} was unplayable today.`],[AWAY,`Annoyingly good, that one.`],[PUNDIT,`A ${m.rating.toFixed(1)} from me, and that may be mean.`],[PRESS,`${n} shines in ${score}.`]]);
  else if(m.rating<=5&&m.min>=60)buzz(`Questions for ${n} after ${opp}`,[[HOME,`Off day. ${n} owes us one.`],[PUNDIT,`Nothing came off. It happens, but it can't happen often.`],[AWAY,`Thanks for the help.`]]);
  else return;
  ST.buzzAt=bzNow();
}
function buzzMove(kind,from,to){
  const n=ST.me.name;
  if(kind==='stay')buzz(`${n} signs a new deal at ${to}`,[[HOME,`Get in. Exactly what we needed.`],[PRESS,`${n} commits their future to ${to}.`],[NEU,`Loyalty. You don't see it every summer.`]]);
  else if(kind==='loan')buzz(`${n} joins ${to} on loan`,[[HOME,`Welcome. Show us something.`],[`A ${from} fan`,`Go and get minutes, then come back.`],[PRESS,`${to} borrow ${n} from ${from}.`]]);
  else if(kind==='transfer')buzz(`${n} leaves ${from} for ${to}`,[[`A ${to} fan`,`Welcome to ${to}! Can't wait.`],[`A ${from} fan`,`Gutted to see ${n} go.`],[`A ${from} fan`,`Never wanted to be here anyway. Bye.`],[PUNDIT,`A move that will be judged on minutes as much as goals.`]]);
}
function buzzInjury(t,weeks){
  const n=ST.me.name;
  if(weeks>=6)buzz(`${n} out for about ${weeks} weeks: ${t.toLowerCase()}`,[[HOME,`No no no. Get well soon.`],[PRESS,`A blow for ${club(ST.me.cl).name} as ${n} faces a spell out.`],[AWAY,`Never like to see that. Come back strong.`]]);
}
// the awards of one night, as the inbox lists them: a place such as "Ballon d'Or: #3" counts for the top three
function buzzAwards(aw){
  const n=ST.me.name,won=aw.filter(t=>!/: #/.test(t)),near=aw.find(t=>/: #[23]$/.test(t));
  if(won.length)buzz(`${n} wins ${won.join(', ')}`,[[HOME,`Deserved. Every bit of it.`],[AWAY,`Hate to say it, but fair enough.`],[PUNDIT,`Hard to argue with that vote.`],[PRESS,`Silverware for the mantelpiece: ${won[0]} goes to ${n}.`]]);
  else if(near)buzz(`${n} finishes ${near.replace(': #2',' runner-up').replace(': #3',' third')}`.replace(/finishes (.+?) (runner-up|third)$/,'finishes $2 for the $1'),[[HOME,`Robbed.`],[NEU,`Some company to be keeping.`],[PUNDIT,`On the podium. That says plenty about the year.`]]);
}
function buzzTrophies(list,side){
  if(!list.length)return;
  const n=ST.me.name,c=side||club(ST.me.cl).name;
  buzz(`${n} lifts ${list.length>1?'the '+list.slice(0,-1).join(', ')+' and '+list[list.length-1]:'the '+list[0]}`,[[HOME,`Champions! I've waited for this.`],[AWAY,`Enjoy it while it lasts.`],[PRESS,`A season ${c} will not forget.`],[NEU,`They earned it over the long run.`]]);
}
function buzzRecord(title){
  const n=ST.me.name;
  buzz(`Record: ${n} passes the mark for ${title}`,[[HOME,`We watched history.`],[AWAY,`Respect. That one stood a long time.`],[PUNDIT,`Put the name in the book.`]]);
  addMsg('media','Record broken: '+title,`You now hold the record for ${title}.`);
}
// what he chose, where people would hear of it
function buzzChoice(k,x){
  const n=ST.me.name;
  if(k==='asked')buzz(`${n} hands in a transfer request${x?' and '+x+' agree to listen':''}`,[[HOME,`If you don't want to be here, fine.`],[NEU,`Ambition. Can't blame anyone for that.`],[PUNDIT,`Brave. Now the performances have to hold up.`]]);
  else if(k==='deal')buzz(`${n} signs with a ${x.toLowerCase()}`,[[HOME,`Looking forward to the adverts.`],[AWAY,`Play first, pose later.`],[NEU,`Get paid while you can.`]]);
  else if(k==='lavish')buzz(`${n}'s nights out make the back page`,[[HOME,`Do what you like, just turn up on match day.`],[PUNDIT,`Careers are short. I'd be at home with an early night.`],[AWAY,`Keep partying, please.`]]);
}
