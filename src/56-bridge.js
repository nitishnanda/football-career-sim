/* The one door between the engine and the iPhone app. Swift calls GAME and draws what comes back; it never touches ST.
   Everything returned is plain JSON (numbers, text, true/false, null, lists): never HTML, never undefined. No browser code, and nothing from the
   website's 50-54 and 60 files, because scripts/build_engine.py leaves those out.
     GAME.start(o)          new career; o = {name,nat,pos,side,arch,foot,ht,frame,tier,startYear}, plus an optional seed. view('choices') lists what each can be
     GAME.act(name,data)    a button press; data = {v} where the button needs a value. One that does not fit the moment does nothing, as on the website
     GAME.view(name,params) what a screen shows; null before a career exists, except 'choices' and 'about'
     GAME.save() / load(t)  the career as text; load also takes the file the website exports. A bad file returns false and changes nothing
   start and act return {phase,pending,note}; note says what came of the action, or is null when there is nothing to say. clubId and oppId are API-Football ids for the badge, or null. pos is the label shown (LW, RB, ST).
   Money is in thousands of euros a week (wage) or ready-made text. */
const GAME=(()=>{
  const PEND={academy:'academy',train:'training',season:'offers'};
  const r2=x=>Math.round(x*100)/100,avg=(sum,n)=>n?r2(sum/n):null;
  const logo=n=>(REAL.logos&&REAL.logos[n.replace(/ U(18|21)$/,'')])||(REAL.nations&&REAL.nations[n])||null;   // a youth team wears its club's badge
  const compLogo=n=>(REAL.comps&&REAL.comps[n])||null;
  const clubNo=n=>{const c=ST.W.clubs.concat(xClubs()).find(c=>c.name===n.replace(/ U(18|21)$/,''));return c?c.id:null};   // the game's own number, which opens the club's page. No two clubs share a name
  // my own match log files league games under a short name ("PL · Matchday 3"); the app always gets the full one
  const comp=c=>{const m=/^(.+)( · Matchday \d+)$/.exec(c),l=m&&LGN.find(x=>x.s===m[1]);return l?l.n+m[2]:c};
  const pend=()=>ST&&ST.pend?PEND[ST.pend.t]:null;
  let note=null,summary=null;
  const state=()=>Object.assign({phase:ST?ST.phase:null,pending:pend(),note:note&&everyday(note)},summary&&{sim:summary});
  const mine=()=>ST.me.cl>=0?club(ST.me.cl):null;
  const clubName=()=>mine()?mine().name:'Local club';
  const wdl=(gf,ga)=>gf>ga?'W':gf<ga?'L':'D';
  const played=t=>t.w+t.d+t.l;
  // market value in millions. valueFor() pays extra for a teenager's hidden potential: passing his current rating in its place leaves that out
  const worth=me=>valueFor(me.ovr,me.age,me.ovr,mine());
  // my season so far: the U18 games while I am in the youth team, every club competition after that
  const my=k=>{const s=ST.me.ss;return!s?0:ST.me.role==='youth'?(s.yth[k]||0):clubSS(ST.me,k)};

  /* ---------- actions ---------- */
  const offerAt=v=>{const o=pend()==='offers'&&v!=null?ST.pend.opts[+v]:null;return o&&!o.rej?o:null};   // a rejected offer is gone
  const free=()=>ST&&!ST.pend;
  const may=(v,what)=>{const o=offerAt(v);return o&&offerOut(o,+v)[what]?o:null};   // only what the offer's own can... fields say
  const cname=o=>club(o.c).name,home=()=>club(ST.me.parent>=0?ST.me.parent:ST.me.cl).name;
  const DONE={stay:'You signed a new contract at ',keep:'You stayed on your current deal at ',loan:'You joined on loan: ',return:'You are back at ',transfer:'You joined '};
  function accept(v){
    const o=may(v,'canAccept'),old=ST&&ST.me.role;if(!o)return;applyOffer(+v);
    if(o.k!=='retire'){note=DONE[o.k]+cname(o)+'. €'+o.w+'k a week, '+plural(o.y,'year')+(o.cur?' left.':'.')+(old!=='youth'&&ST.me.role==='youth'?' '+roleNote(old):'');return}
    const s=ST.sum;note='You retired at '+ST.me.age+'. Your legacy: '+s.tier+'. '+plural(s.ap,'game')+', '+plural(s.g,'goal')+' and '+plural(s.a,'assist')+'.';
  }
  function reject(v){const o=may(v,'canReject');if(o){rejectOffer(+v);note='You turned down '+cname(o)+'.'}}
  function counter(v){
    const o=may(v,'canCounter');if(!o)return;const w=o.w;counterOffer(+v);
    note=cname(o)+(o.rej?' withdrew their offer.':o.w>w?' agreed to pay more: €'+o.w+'k a week.':' refused to improve their terms.');
  }
  function push(v){
    const o=may(v,'canPush');if(!o)return;pushBid(+v);
    note=cname(o)+(o.rej?' walked away from the deal.':' raised their bid to '+fmtM(o.fee)+'. '+home()+(o.sell==='ok'?' have agreed to sell you.':o.sell==='ask'?' are still reluctant to sell.':' still say you are not for sale.'));
  }
  function ask(v){const o=may(v,'canAsk');if(o){askLeave(+v);note=o.ext?(o.sell==='ok'?'Both clubs agree: you can stay at '+cname(o)+' for another season.':'The clubs would not extend your loan.'):o.sell==='ok'?home()+' accepted your transfer request. You can join '+cname(o)+' now.':home()+' refused your transfer request. They will not sell you to '+cname(o)+'.'}}
  function carryOn(){
    if(pend()==='training')closePend();
  }
  // The website stops at a review between blocks of matches. The app plays on: the review leaves a card, ST.check, that stays until the next match or a new training focus
  // was: his role before the action. The manager can change it on the way to the review
  function checkIn(was){
    if(!ST||!ST.pend||ST.pend.t!=='block')return;
    const old=was||ST.me.role,n=ST.pend.n;closePend();ST.check=n;if(ST.me.role!==old&&!promotion())note=roleNote(old);
    wonder(n);
  }
  /* Choices that matter: now and then someone asks him something. At most two a season, never answered for him, and the answer says what it changed. */
  const trustBy=d=>{const me=ST.me,was=Math.round(me.trust||60);me.trust=clamp((me.trust||60)+d,5,99);const now=Math.round(me.trust);return now===was?'':' Your manager’s trust in you '+(now>was?'rose':'fell')+' ('+was+' → '+now+' out of 99).'};
  const ASKS={
    contract:{can:me=>me.role!=='youth'&&me.parent<0&&me.ct&&me.ct.exp<=ST.season+1&&me.age>=17,title:'Contract talks',
      text:()=>'Your contract ends this summer. '+clubName()+' want to settle it now.',
      opts:[['Sign a new deal now','15% more, three more years. You will not be a free agent this summer.',me=>{me.ct.w=Math.round(me.ct.w*11.5)/10;me.ct.exp=ST.season+4;return'You signed: €'+me.ct.w+'k a week until '+me.ct.exp+'.'+trustBy(4)}],
        ['Wait until the summer','You can leave for free, but the club may not offer again.',()=>'You will decide in the summer.'+trustBy(-4)]]},
    minutes:{can:me=>me.role==='bench'||me.role==='rotation',title:'A word with the manager',
      text:()=>'The manager asks how you feel about your playing time.',
      opts:[['Ask for more minutes','Good recent ratings win him over. Poor ones will not.',me=>{const f=me.form.slice(-5),good=f.length>2&&f.reduce((a,x)=>a+x,0)/f.length>=RAVG;return(good?'He agrees you have earned a chance.':'He points at your recent ratings and is not impressed.')+trustBy(good?8:-6)}],
        ['Say you will be patient','A small, safe step.',()=>'He likes the answer.'+trustBy(3)]]},
    training:{can:me=>me.role!=='youth'&&!(me.inj>0),title:'Extra training',
      text:()=>'The coaches offer extra sessions after training.',
      opts:[['Do the extra work','Improves one skill. One time in eight you pick up a knock.',me=>{const g=R(ST.seed+'|P|extra|'+ST.season+'|'+ST.ask.n),k=g.pick(focusKeys()),was=Math.round(trainVals(me)[k]);trainBoost(me,k,2);refresh(me);
          const up=fLabel(k)+' '+was+' → '+Math.round(trainVals(me)[k])+'.';if(!g.chance(.125))return up;me.inj=2;me.hurt='Muscle fatigue';return up+' You overdid it: muscle fatigue, out for a match.'}],
        ['Rest instead','No risk, and fresh legs please the manager.',()=>'You rested.'+trustBy(2)]]},
    press:{can:me=>me.role!=='youth'&&me.age>=18,title:'Press question',
      text:()=>'A reporter asks whether you see your future at '+clubName()+'.',
      opts:[['I want to win things here','The manager will like it.',()=>'The club welcomes your words.'+trustBy(4)],
        ['I would like a bigger challenge one day','Your club is likelier to sell this summer. The manager will not like it.',me=>{me.stir=ST.season;return'Other clubs took note: yours is likelier to sell this summer.'+trustBy(-5)}]]}
  };
  function wonder(n){
    const me=ST.me;if(ST.ask&&ST.ask.s===ST.season&&ST.ask.open)return;
    const done=ST.ask&&ST.ask.s===ST.season?ST.ask.done:[];if(done.length>=2||me.cl<0||ST.phase!=='play')return;
    const g=R(ST.seed+'|P|ask|'+ST.season+'|'+n);if(!g.chance(.45))return;
    const can=Object.keys(ASKS).filter(k=>!done.includes(k)&&ASKS[k].can(me));if(!can.length)return;
    const k=can.includes('contract')?'contract':g.pick(can);
    ST.ask={s:ST.season,n,k,open:1,done:done.concat(k)};
  }
  // on loan he can ask to come back, once a season, after a couple of months there. It waits for him to choose
  const RECALL={title:'Your loan',text:()=>'You are on loan at '+clubName()+'. You can ask '+home()+' to call you back, once a season.',
    opts:[['Ask to be recalled','They agree more readily if they have a place for you and you are playing well.',()=>{const from=clubName();return recall()?from+' let you go: you are back at '+clubName()+'. '+roleNote2():home()+' want you to stay at '+from+' for the season.'}]]};
  const roleNote2=()=>'You return as a '+ROLEN[ST.me.role].toLowerCase()+'.';
  const asking=()=>!ST||ST.phase!=='play'||ST.pend?null:ST.ask&&ST.ask.open&&ST.ask.s===ST.season&&ASKS[ST.ask.k].can(ST.me)?ASKS[ST.ask.k]:ST.me.parent>=0&&ST.recall!==ST.season&&ST.si>=8?RECALL:null;
  function say(v){const a=asking(),o=a&&v!=null&&a.opts[+v];if(o){note=o[2](ST.me);if(a!==RECALL)ST.ask.open=0}}
  const seen=()=>{if(ST.check)ST.check=null};
  const roleNote=old=>ST.me.role==='youth'?'You are back in the U18s at '+clubName()+' for now. Play well there to return to the first team.':'Your squad role changed from '+ROLEN[old]+' to '+ROLEN[ST.me.role]+'.';
  /* Sim 3 and Sim 10: the same single matches as "next", one after another, until something needs him */
  const BAD_INJURY=4;   // matchdays out
  const spot=()=>{const c=mine();return ST.phase==='play'&&c&&ST.me.role!=='youth'&&c.t.p?table(c.lg).findIndex(x=>x.id===c.id)+1:null};
  function sim(v){
    const n=v===10||v==="10"?10:3;if(!free()||ST.phase!=="play")return;
    const season=ST.season,first=ST.promo,hurt=ST.me.inj,pos=spot(),ovr=ST.me.ovr,lg=mine()&&mine().lg,games=[];let why=null,logged=ST.mineLog.length;
    while(games.length<n&&!why){
      const last=ST.last;seen();step();checkIn();
      if(ST.last!==last&&ST.last){const l=ST.mineLog.length>logged?ST.mineLog[ST.mineLog.length-1]:null;logged=ST.mineLog.length;
        games.push(Object.assign(scoreOut(ST.last),{log:l}));}
      if(ST.phase!=='play')why='You have retired.';
      else if(ST.season!==season||pend()==="offers")why='The season is over.';
      else if(ST.pend)why='There is a decision to make.';
      else if(ST.me.inj>hurt&&ST.me.inj>=BAD_INJURY)why='You are injured and out for about '+plural(ST.me.inj-1,'week')+'.';
      else if(ST.promo===ST.season&&first!==ST.season)why='You are in the first team.';
    }
    const L=games.map(x=>x.log).filter(Boolean),rated=L.filter(l=>l.rt!=null),sum=k=>L.reduce((t,l)=>t+(l[k]||0),0),after=mine()&&mine().lg===lg?spot():null;
    summary={asked:n,played:games.length,reason:why,results:games.map(({log,...g})=>g),minutes:sum('mn'),goals:sum('g'),assists:sum('a'),
      rating:rated.length?(rated.reduce((t,l)=>t+l.rt,0)/rated.length).toFixed(1):null,
      position:pos&&after&&ST.season===season&&pos!==after?{from:ordE(pos),to:ordE(after)}:null,ovr:ST.me.ovr!==ovr?{from:ovr,to:ST.me.ovr}:null};
  }
  const ACTS={
    sim,
    yr:()=>{if(free()&&ST.phase==='youth')youthYear()},
    next:()=>{if(free()){seen();step();checkIn()}},
    blk:()=>{if(free()){const was=ST.me.role;seen();simTo(false);checkIn(was)}},
    ssn:()=>{if(free()){seen();simTo(true)}},
    cont:carryOn,
    say,
    promo:()=>{if(ST&&ST.promo!=null)ST.promo=null},   // he has seen that he is in the first team
    acad:v=>{if(pend()==='academy'&&v!=null&&ST.pend.opts[+v]!=null)ST.pend.sel=+v},
    sign:()=>{if(pend()==='academy'){pickAcademy(ST.pend.sel||0);note='You joined '+clubName()+' Academy.'}},
    focus:v=>{if(ST&&ST.phase==='play'&&focusKeys().includes(v)){ST.me.focus=v;seen()}},
    acc:accept,rej:reject,ctr:counter,push,ask,
    cons:()=>{if(pend()==='offers'&&ST.bud>=1){consult();note=ST.inbox[0].body}},
    rein:v=>{const r=pend()==='offers'&&v!=null&&ST.pend.rein;if(r&&r.opts[+v]){reinvent(+v);note=ST.inbox.find(m=>m.title.startsWith('Reinvention: ')).body+' Your offers have changed to match.'}},
    reinx:()=>{if(pend()==='offers'&&ST.pend.rein){reinventDecline();note='You are sticking with your game as it is.'}},
    deal:v=>{if(ST&&v!=null)signDeal(+v)},style:v=>{if(ST)setStyle(v)},staff:v=>{if(ST)toggleStaff(v)},
    read:v=>{if(ST)for(const m of ST.inbox)if(v==='all'||m.id===+v)m.seen=1}   // the mark the website makes when a message is opened
  };
  function act(name,data){
    if(!Object.prototype.hasOwnProperty.call(ACTS,name))throw new Error('Unknown action: '+name);
    const had=ST&&passed();
    note=null;summary=null;ACTS[name](data?data.v:undefined);
    // a record that was not his before this press. A season's record can fall again in another season
    if(had)for(const k of passed())if(!had.includes(k)&&!(ST.broke||[]).includes(k)){(ST.broke=ST.broke||[]).push(k);buzzRecord(k.split(' · ')[0])}
    return state();
  }
  const passed=()=>chase({apps:0}).filter(c=>c.broken).map(c=>c.title+(/season/.test(c.title)?' · '+label(ST.season):''));

  /* ---------- creating a player ---------- */
  // everything start() takes, with ready-to-show text. The keys go back into start() as they are
  function choices(){
    const opt=(key,label,text)=>({key:String(key),label,text:text||null}),same=x=>opt(x,x);
    return{nations:NATS.map(n=>same(n[0])),
      positions:Object.keys(POSN).map(p=>({key:p,label:POSN[p],sides:SIDED[p]?[opt('L','Left'),opt('R','Right')]:[],styles:[opt('random',...SURPRISE)].concat(Object.entries(ARX[p]).map(([n,x])=>opt(n,n,x.blurb)))})),
      feet:['Left','Right','Both'].map(same),builds:FRAMES.map(same),height:{from:HTR[0],to:HTR[1]},talents:TALENTS.map(t=>opt(...t)),eras:ERAS.map(e=>opt(...e)),
      defaults:{name:'',nat:'England',pos:'ST',side:'R',arch:'random',foot:'Right',ht:182,frame:'Athletic',tier:'random',startYear:String(DEFAULT_SEASON)}};
  }

  /* ---------- fixtures ---------- */
  // my club's next n matches. Only the next round of a cup has been drawn
  const upcoming=(n,yth)=>coming(n,yth).map(x=>x.f);
  // the next match: which competition and round it is, with its badge, and who his country meets when it is an international one
  function nextUp(){
    const x=coming(1)[0];if(!x)return null;
    const f=x.f,intl=x.k==='nat',[name,...rest]=f.comp.split(' · '),comp=intl?x.comp||rest.join(' · '):name;
    return Object.assign(f,{kind:x.k,name:comp,round:intl?x.round||'International break':rest.join(' · '),badge:intl?null:compLogo(name),
      intl:intl?{nat:ST.me.nat,natId:logo(ST.me.nat),opp:x.on,oppId:logo(x.on),comp}:null});
  }
  // one line when a break comes before his next club match and he is not in the squad
  function leftOut(){
    const me=ST.me;if(ST.phase!=='play'||me.nr||me.role==='youth'||me.cl<0)return null;
    const s=ST.slots.slice(ST.si).find(s=>s.t==='int'||s.t==='lg'||s.t==='cup'||s.t==='eu');
    return s&&s.t==='int'?'You are not in the '+me.nat+' squad for this international break.':null;
  }
  // his injury: what it is, how long and how many matches, and when he should be back. The count runs down on league matchdays only
  function injury(){
    const me=ST.me;if(ST.phase!=='play'||!(me.inj>0)||me.cl<0)return null;
    const msg=(ST.inbox||[]).find(m=>m.title.startsWith('Injury: ')),title=me.hurt||(msg?msg.title.slice(8):'Injury');   // an older save has it in the inbox
    const lg=club(me.cl).lg,left=ST.slots.slice(ST.si).filter(s=>s.t==='lg'&&s.w<=LGN[lg].md&&s.w<=leagueStop(lg)),last=left[me.inj-1];
    const all=coming(80),missed=last?all.filter(x=>x.w<=last.w).length:all.length,back=last&&all.find(x=>x.w>last.w);
    const now=ST.slots[ST.si]||{},weeks=last&&now.w?Math.max(1,Math.round((matchDay(last.w)-matchDay(now.w))/6048e5)+1):me.inj;
    const when=back?back.f.date.split(' · ')[0]:null;
    return{id:'inj|'+title+'|'+(when||'next season'),kind:'injury',title,
      detail:'About '+plural(weeks,'week')+' · '+plural(missed,'match').replace('matchs','matches')+' · '+(when?'back around '+when:'out for the rest of the season')};
  }
  // the same, with the kind of match and whether the regulars rest, which his chance to start depends on
  function coming(n,yth=ST.me.role==='youth'){
    const me=ST.me,out=[];if(ST.phase!=='play'||me.cl<0)return out;
    const lg=club(me.cl).lg,add=(k,comp,w,o,home,name,f)=>out.push({k,w,rest:!!(f&&f.rest),f:{opp:name||(o!=null?club(o).name:'Opponent TBC'),oppId:o!=null?logo(club(o).name):null,home,comp,date:matchDate(w,o!=null&&!home?o:me.cl,!!f),neutral:!!(f&&f.neutral)}});
    for(let i=ST.si;i<ST.slots.length&&out.length<n;i++){
      const s=ST.slots[i];
      if(s.t==='int'){if(me.nr){add('nat',me.nat+' · International break',s.w,null,true,'International break');const f=out[out.length-1].f;f.oppId=logo(me.nat);f.neutral=true;out[out.length-1].on=intOpp(s.w);out[out.length-1].comp=intName(INTW.indexOf(s.w),ST.season)}continue}
      if(s.t==='tour'){const nm=tourName(s);if(me.nr&&!(ST.tour&&!ST.tour.alive&&(ST.tour.n||nm)===nm)){add('nat',me.nat+' · '+nm,s.w,null,true,'International break');const f=out[out.length-1].f;f.oppId=logo(me.nat);f.neutral=true;out[out.length-1].round=tourRound(s.r,ST.slots.filter(x=>x.t==='tour'&&tourName(x)===nm).length);out[out.length-1].on=tourOpp(s,R(ST.seed+'|L|tour|'+(s.y||tourOf(ST.season).y)+'|'+s.r))}continue}
      if(yth){const f=s.t==='yth'&&u18Match(s);if(f)add('yth','U18 League · Match '+f.n,s.w,f.o,f.h,f.o!=null?club(f.o).name+' U18':null);continue}
      if(s.t==='lg'&&s.w<=LGN[lg].md&&s.w<=leagueStop(lg)){const f=fixtures(lg)[s.w-1].find(x=>x[0]===me.cl||x[1]===me.cl),h=f[0]===me.cl;add('lg',LGN[lg].n+' · Matchday '+s.w,s.w,h?f[1]:f[0],h)}
      if(s.t==='cup'||s.t==='eu'||s.t==='po'&&s.r===0){const f=slotFixture(s,me.cl);if(f)add(s.t,f.c,s.w,f.o,f.h,null,f)}
    }
    return out;
  }
  // matches already played this season, oldest first
  const nation=l=>l.c.startsWith(ST.me.nat+' · ')||TOURRE.test(l.c);
  const logRow=l=>({opp:l.o,oppId:logo(l.o),comp:comp(l.c),home:!!l.h,neutral:!!l.nt,gf:l.gf,ga:l.ga,result:wdl(l.gf,l.ga),rating:l.rt});
  function results(yth=ST.me.role==='youth'){
    const me=ST.me;if(!ST.res||me.cl<0)return[];
    const log=ST.mineLog||[],row=(l,w)=>Object.assign(logRow(l),{date:matchDate(w,me.cl,!nation(l)&&!/^U18 | · Matchday \d+$/.test(l.c))});
    if(yth&&!ST.u18)return log.map(l=>row(l,l.wk));
    if(yth)return log.filter(l=>!/^U18 /.test(l.c)).map(l=>[l.wk,row(l,l.wk)]).concat(Object.entries(ST.u18.res).map(([n,[h,a,hg,ag]])=>{   // his U18 team played before he came back to it too
      const home=h===me.cl,o=club(home?a:h).name,gf=home?hg:ag,ga=home?ag:hg,c='U18 League · Match '+n,l=log.find(x=>x.c===c);
      return[2*n+.2,{opp:o+' U18',oppId:logo(o),home,neutral:false,comp:c,date:matchDate(2*n,home?me.cl:club(a===me.cl?h:a).id),gf,ga,result:wdl(gf,ga),rating:l?l.rt:null}];
    })).sort((a,b)=>a[0]-b[0]).map(x=>x[1]);
    // the league comes from the results table (it has the weeks before I joined the first team too), the rest from my own match log
    const lg=club(me.cl).lg,inLg=l=>/ · Matchday \d+$/.test(l.c),out=log.filter(l=>!inLg(l)&&!/^U18 /.test(l.c)).map(l=>[l.wk,row(l,l.wk)]);
    for(const w in ST.res[lg]||{}){
      const m=ST.res[lg][w].find(x=>x[0]===me.cl||x[1]===me.cl);if(!m)continue;
      const h=m[0]===me.cl,o=club(h?m[1]:m[0]),gf=h?m[2]:m[3],ga=h?m[3]:m[2],l=log.find(x=>inLg(x)&&x.wk===+w);
      out.push([+w+.5,{opp:o.name,oppId:logo(o.name),home:h,neutral:false,comp:LGN[lg].n+' · Matchday '+w,date:matchDate(+w,h?me.cl:o.id),gf,ga,result:wdl(gf,ga),rating:l?l.rt:null}]);
    }
    return out.sort((a,b)=>a[0]-b[0]).map(x=>x[1]);
  }

  /* ---------- season ---------- */
  // "Premier League", "England qualifier", "FA Cup · Round of 32": the competition in as few words as it needs
  const league1=c=>comp(c).replace(/ · Matchday \d+$/,''),natl=c=>{const[n,k]=c.split(' · ');return n===ST.me.nat&&k?n+' '+(k==='International friendly'?'friendly':/^(Qualifier|Friendly)$/.test(k)?k.toLowerCase():k):null};
  const short=c=>natl(c)||comp(c).split(' · ')[0];
  const HOW={start:'started',sub:'sub',dnp:'not used',out:'missed'};
  // "Saka", "van Dijk", "Mac Allister", "João Pedro": the name a scoreboard would show
  function surname(n){
    const w=n.split(' ');let i=w.length-1;
    if(i>0&&/^([A-Z]\.|Jr\.?|J[uú]nior|Filho|Neto|Pedro|Paulo|Miguel|Henrique)$/.test(w[i]))i--;
    while(i>1&&/^(van|von|der|den|de|del|della|di|da|do|dos|la|le|el|al|ten|ter|st\.?|mac|ben|bin)$/i.test(w[i-1]))i--;
    if(i===1&&/^(van|von|de|di|da|la|le|el|al|mac)$/i.test(w[0]))i=0;
    return w.slice(i).join(' ');
  }
  // one line per scorer, in the order they first scored: "Saka 8', 73'"
  function scorers(l){
    const by=new Map();for(const e of l.evs||[]){const k=e.s+'|'+e.n,m=(e.mt||e.m)+"'",x=by.get(k);if(x)x.text+=', '+m;else by.set(k,{home:!e.s,text:surname(e.n)+' '+m})}
    return[...by.values()];
  }
  // when I scored and assisted: "23', 67'"
  const myMin=(l,k)=>(l.evs||[]).filter(e=>e[k]).map(e=>(e.mt||e.m)+"'").join(', ')||null;
  function mySay(l){
    if(!l.st)return l.mp==='out'?'You missed it'+(l.why?': '+l.why.toLowerCase():''):l.mp==='dnp'?l.k==='yth'?'You were not in the squad':'You stayed on the bench':'You did not play';
    const m=((l.lu||[])[l.sd]||[]).find(x=>x.me),full=m?m.off==null:l.min>=90;
    return l.mp==='sub'?'You came on for '+plural(l.min,'minute'):full?'You played the whole match':'You played '+plural(l.min,'minute');
  }
  function when(){
    const me=ST.me,c=mine();if(ST.phase==='youth')return'Age '+me.age;if(ST.phase!=='play'||!c)return'Retired at '+me.age;
    const n=played(c.t);return label(ST.season)+' · '+(me.role==='youth'?'U18 League':n?'Matchday '+n+' of '+LGN[c.lg].md:'Pre-season');
  }
  // what he can train, by group. A goalkeeper has one group with no name
  const focuses=()=>{const sub=groups().filter(([,l])=>l.length),one=k=>({key:k,label:fLabel(k)});return sub.length?sub.map(([g,l])=>({name:KL[g],options:l.map(one)})):[{name:null,options:focusKeys().map(one)}]};
  function scoreOut(l){
    const id=n=>logo(n),own=l.sd?l.a:l.h;
    return{result:l.pen?l.wn===own?'W':'L':l.sd?wdl(l.ag,l.hg):wdl(l.hg,l.ag),home:l.h,homeId:id(l.h),away:l.a,awayId:id(l.a),comp:comp(l.c),hg:l.hg,ag:l.ag,rating:l.st?l.st.rating:null,goals:l.st?l.st.g:0,assists:l.st?l.st.a:0,minutes:l.min,
      title:natl(l.c)||league1(l.c),status:l.pen?l.wn+' won on penalties':l.et?'After extra time':'Full time',scorers:scorers(l),you:mySay(l),goalsAt:myMin(l,'me'),assistsAt:myMin(l,'am'),report:matchKey(l)};
  }
  // the season's club shots, in groups that do not overlap: with the foot from inside the box, from outside it, and headers. Null for a goalkeeper and before the first team
  function shots(){
    const me=ST.me;if(ST.phase!=='play'||me.pos==='GK'||me.role==='youth'||!me.ss)return null;
    const m=seasonSpots(),lm=ST.last&&ST.last.st&&logKind(ST.last)==='c'?ST.last.st:null,from=m.L.length-(lm?lm.sh:0),L=m.L.map((p,i)=>({x:p[0],y:p[1],xg:p[2],kind:p[3]&2?'head':p[1]<=17&&p[0]>=22&&p[0]<=78?'box':'out',goal:!!(p[3]&1),last:i>=from}));
    return{shots:L,missing:Math.max(0,clubSS(me,'sh')-L.length),heat:m.heat.slice(),across:HEATX,groups:[['all','All'],['box','Box'],['out','Outside'],['head','Headers']].map(([key,label])=>{const a=key==='all'?L:L.filter(p=>p.kind===key),goals=a.filter(p=>p.goal).length;return{key,label,shots:a.length,goals,xg:a.reduce((t,p)=>t+p.xg,0).toFixed(2),rate:a.length?(goals/a.length*100).toFixed(1)+'%':null}})};
  }
  const gain=()=>ST.phase==='play'&&ST.me.o0?ST.me.ovr-ST.me.o0:null;
  // his season next to that of the player he competes with, in the numbers that matter in his position: his total, then both per 90 minutes. best is who has more per 90: 0 for him, 1 for the other.
  // Only what the match engine counted: without minutes there is nothing per 90, and what neither has done is left out
  const SEASON={sh:'Shots',kp:'Key passes',dr:'Dribbles',tk:'Tackles',ic:'Interceptions',duw:'Duels won',pc:'Passes',sv:'Saves',cs:'Clean sheets',g:'Goals',a:'Assists'};
  const MATTER={GK:['sv','cs','pc'],CB:['tk','ic','duw','pc','g'],FB:['tk','ic','kp','dr','a'],DM:['tk','ic','duw','pc','a'],CM:['g','a','kp','pc','tk'],AM:['g','a','sh','kp','dr'],W:['g','a','sh','kp','dr'],ST:['g','a','sh','kp','dr']};
  function compareOut(yth){
    const me=ST.me;if(ST.phase!=='play'||!me.ss||me.cl<0)return null;
    const c=club(me.cl),{man}=lineup(yth?u18Side(c.id):c,yth),mn=my('mn'),his=man&&man.mn||0,line=his&&XK.some(k=>xv(man,k));
    const per=(v,m)=>v==null||!m?null:v/m*90,show=x=>x==null?null:x.toFixed(x<9.995?2:1);
    const rows=!mn?[]:(MATTER[me.pos]||MATTER.CM).map(k=>{
      const v=my(k),o=!his?null:XK.includes(k)?line?xv(man,k):null:man[k]|0,a=show(per(v,mn)),b=show(per(o,his));
      return{label:SEASON[k],total:String(v),per:a,his:b,best:b==null||a===b?null:+a>+b?0:1,none:!v&&!o};
    }).filter(x=>!x.none).map(({none,...x})=>x);
    return{games:my('ap'),minutes:mn,avg:avg(my('rs'),my('rn')),rival:man&&his?{name:surname(man.n),full:man.n,minutes:his}:null,rows};
  }
  // after a block of matches: how it is going, and a chance to train something else
  function checkCard(){
    if(ST.phase!=='play'||!ST.check)return null;
    const up=gain();
    return{text:(my('ap')?'You have played '+plural(my('ap'),'game')+', with '+plural(my('g'),'goal')+' and '+plural(my('a'),'assist'):'You have not played '+(ST.me.role==='youth'?'yet this season':'for the first team yet this season'))+'. '+(up?'Your overall has gone '+(up>0?'up':'down')+' by '+Math.abs(up)+' this season.':'Your overall is the same as at the start of the season.')};
  }
  // the first time in the first team, until he has seen it or played a match there
  function promotion(){
    const me=ST.me;if(ST.phase!=='play'||ST.promo!==ST.season||me.role==='youth'||clubSS(me,'ap'))return null;
    return{club:clubName(),clubId:logo(clubName()),age:me.age,role:ROLEN[me.role],ahead:aheadOfMe().map(p=>({name:p.n,ovr:p.ovr})),first:upcoming(1)[0]||null,u18:{apps:u18Sum('ap'),goals:u18Sum('g'),assists:u18Sum('a')}};
  }
  // the career in one page, once it is over. ST.sum is worked out when he retires, and saved
  function legacy(){
    const me=ST.me,s=ST.sum;if(ST.phase!=='retired'||!s)return null;
    const T=trophies(),cups=T.filter(t=>t.kind==='trophy').reduce((n,t)=>n+t.count,0);
    // the next name up, at the scores retire() hands them out by
    const up=[[8,'Solid professional'],[20,'Club legend'],[40,'World-class'],[75,'All-time great'],[130,'The GOAT']].find(t=>s.sc<t[0]);
    return{next:up?plural(Math.max(1,up[0]-s.sc),'point')+' short of '+up[1]+'.':null,tier:s.tier,score:s.sc,stats:kv([['Games',s.ap],['Goals',s.g],['Assists',s.a]]),facts:kv([['Seasons',s.seasons],['Caps',me.caps],['Peak overall',s.peak],['Trophies',cups]].concat(me.life&&me.life.since!=null?[['Money saved',euros(me.life.bank)]]:[])),trophies:T};
  }
  // the awards as they were last given: the Ballon d'Or list and the prizes of the same night. Null before the first one
  function nightOut(){
    const n=ST.night;if(!n)return null;
    const mine=r=>r?'You finished '+ordE(r)+'.':null,man=(x,rank)=>({rank,name:x.n,club:x.c,clubId:logo(x.c),me:!!x.me});
    return{id:n.id,year:n.year,ballonDor:n.bdo,list:n.list.map((x,i)=>man(x,i+1)),mine:!n.bdo?null:mine(n.rank)||'You were not on the shortlist.',
      prizes:n.young.map(a=>({name:a.t,winner:a.n,club:a.c,clubId:logo(a.c),me:!!a.me,mine:a.me?null:mine(a.r),young:!!a.age}))};
  }
  function season(){
    const me=ST.me,c=mine(),H=ST.hist||[],y=in18(),T=!c?[]:y?u18Table(c.lg).map(x=>({id:x.id,name:club(x.id).name,t:x.t})):table(c.lg);
    return{phase:ST.phase,pending:pend(),when:when(),seasonLabel:label(ST.season),league:c?y?u18Name(c.lg):LGN[c.lg].n:null,
      player:{name:me.name,club:clubName(),clubId:logo(clubName()),pos:plab(me),age:me.age,ovr:me.ovr,gain:gain(),role:ROLEN[me.role]},check:checkCard(),ask:asking()&&{title:asking().title,text:asking().text(),options:asking().opts.map((o,index)=>({index,title:o[0],text:o[1]}))},promotion:promotion(),legacy:legacy(),
      last:ST.last?scoreOut(ST.last):null,
      fitness:me.inj>0?'Injured, '+plural(me.inj,'matchday')+' out':me.sus>0?'Suspended':cond()+'%',
      stats:{apps:my('ap'),goals:my('g'),assists:my('a'),avg:avg(my('rs'),my('rn'))},shots:shots(),compare:compareOut(me.role==='youth'),
      focus:me.focus?{key:me.focus,label:fLabel(me.focus)}:null,focuses:focuses(),
      recent:(ST.mineLog||[]).slice(-14).reverse().map((l,i)=>Object.assign(logRow(l),{goals:l.g||0,assists:l.a||0,note:short(l.c)+(HOW[l.m]?' · '+(l.m==='dnp'&&logKind(l)==='y'?'not in the squad':HOW[l.m]):''),report:H[i]&&H[i].c===l.c&&H[i].wk===l.wk?matchKey(H[i]):null})),   // both lists get every match; one from an old save can lack a report
      table:T.map((x,i)=>({pos:i+1,club:x.name,clubId:logo(x.name),p:played(x.t),gd:x.t.gf-x.t.ga,pts:x.t.p,me:x.id===me.cl})),
      next:nextUp(),injury:injury(),feats:feats(),night:nightOut(),callUp:leftOut(),ahead:[...new Set(upcoming(12).map(f=>f.oppId).filter(Boolean))],unread:urgent().length,mail:urgent().slice(0,3).map(m=>({id:m.id,title:m.title,from:FROM[m.t]||'Club'})),news:(ST.news||[]).map(x=>({kind:x.k,text:x.t,when:week(x.s)})),
      buzz:(ST.buzz||[]).slice(0,10).map(x=>({text:x.t,when:week(x.s),posts:x.p.map(([from,text])=>({from,text}))}))};
  }

  /* ---------- inbox ---------- */
  const FROM={national:'National team',medical:'Medical staff',agent:'Your agent'};
  const week=s=>s.replace(/ · wk (\d+)$/,(_,w)=>+w?' · Week '+w:'');   // stored as "2026/27 · wk 7". Week 0 is before the season
  const unreadMail=()=>ST.inbox.filter(m=>!m.seen).length;   // the website counts the offers too: here they are a decision, with a sheet of their own
  // the unread ones worth a number on the tab: offers, injuries, call-ups, his place in the team, a new manager and trophies. The rest wait in the inbox. By title, so it holds for the messages of an old save
  const MATTERS=/^(Your agent: (transfer interest|you are a free agent)|Contract not renewed|Injury: .+|Lasting damage: .+|Senior call-up: .+|.+: squad named|You're in the first team|New manager: .+|.+ winners!?)$/;
  const urgent=()=>ST.inbox.filter(m=>!m.seen&&MATTERS.test(m.title));
  const mail=m=>({id:m.id,kind:m.t,from:FROM[m.t]||'Club',title:m.title,text:m.body,when:week(m.s),unread:!m.seen});
  const inbox=()=>({unread:unreadMail(),messages:ST.inbox.map(mail),decisions:(ST.archive||[]).slice(0,30).map(a=>({text:a.t.replace('k/wk','k a week'),when:a.s}))});
  function message(o){const m=ST.inbox.find(m=>m.id===+o.id);return m?mail(m):null}

  /* ---------- match report ---------- */
  const sgn=v=>{const x=r2(v);return(x<0?'−':'+')+Math.abs(x).toFixed(2)};
  // how the rating adds up from 6.5, one row for each side of the game that counts in his position
  function ratingOut(pos,s){
    const bd=s.bd||breakdown(pos,s.f,s.rating);if(!bd||!bd.bs||bd.bs.length!==5)return null;
    const w=BKW[pos]||BKW.CM,rows=bkCats(pos).map(([label,i])=>{const v=bd.bs[i]||0;return{label,score:v,shown:sgn(v),sum:sgn(v)+' × '+Math.round(w[i]*100)+'% × '+(v>=0?4:3),points:sgn(bkPts(pos,i,v))}}),tot=bkSum(pos,bd.bs);
    return{rows,extra:tot>9.05?sgn(bkBonus(tot)):null,kept:s.rating<=3||s.rating>=10,rating:s.rating};
  }
  // where he was on the pitch, 100 by 64 and attacking to the right. Null for a match from before places were recorded
  function touchesOut(l){
    const m=l.st.map;if(!m)return null;
    const mins=(f,i)=>{const e=l.evs.filter(e=>e[f])[i];return e?{minute:(e.mt||e.m)+"'"}:{}},at=p=>({x:r2(p.x),y:r2(p.y)}),xy=([x,y])=>({x,y}),line=((l.lu||[])[l.sd]||[]).find(x=>x.me),pos=line?line.pos:ST.me.pos;
    const touches=m.t.map(xy),goals=m.s.filter(p=>p[3]&1).map((p,i)=>Object.assign(at(onPitch(p)),mins('me',i))),shots=m.s.filter(p=>!(p[3]&1)).map(p=>at(onPitch(p))),all=touches.concat(goals,shots);
    return{side:m.sd,touches,goals,assists:m.a.map((p,i)=>Object.assign(xy(p),mins('am',i))),shots,facts:pos==='GK'?[]:[['Touches in the final third',all.filter(p=>p.x>200/3).length],['Touches in the box',all.filter(p=>p.x>=85&&p.y>=14&&p.y<=50).length]].map(([label,v])=>({label,value:String(v)}))};
  }
  // his numbers in a match, the ones that matter in his position: a few to show large, then the rest. Only what the match engine counted, so one an old save lacks is left out
  function mineOut(pos,l,iv){
    const s=l.st,of=(a,b)=>a==null?null:b==null?a:a+' of '+b,num=x=>x==null?null:x.toFixed(2),pass=['Passes completed',of(s.pc,s.pa)],drib=['Dribbles completed',of(s.dr,s.dra)];
    const conceded=(l.evs||[]).filter(e=>e.s!==l.sd&&(e.t==null||e.t>=iv[0]&&e.t<=iv[1])).length;   // while he was on, as in his rating
    const[top,rest]=pos==='GK'?[[['Saves',s.sv],['Goals conceded',conceded]],[pass]]:['CB','FB','DM'].includes(pos)?[[['Tackles',s.tk],['Interceptions',s.ic]],[pass,drib]]:[[['Shots',s.sh],['On target',s.sot],['xG',num(s.xg)],['xA',num(s.xa)]],[['Key passes',s.kp],pass,drib]];
    const has=L=>kv(L.filter(x=>x[1]!=null));return{top:has(top),rest:has(rest)};
  }
  function match(o){
    const H=ST.hist||[],l=o.key==null?H[0]||ST.last:H.find(x=>matchKey(x)===o.key);if(!l)return null;
    const me=ST.me,s=l.st,L=l.len||{a1:0,a2:0,et:0,e1:0,e2:0},T=totAct(L),at=t=>clamp(t/T,0,1),min=t=>minLabel(t,L)+"'",iv=l.iv||(l.mp==='sub'?[90-l.min,90]:[0,l.min]);
    const sub=l.mp==='sub',off=s&&!sub&&iv[1]<T-.5,you=(n,x)=>n+(x?' (you)':''),line=((l.lu||[])[l.sd]||[]).find(x=>x.me),pos=line?line.pos:me.pos;   // he may have changed position since
    const evs=(l.evs||[]).map(e=>({t:e.t!=null?e.t:e.m,e}));if(s&&sub)evs.push({t:iv[0],kind:'on',title:'You come on'});
    if(off)evs.push({t:iv[1],kind:'off',title:l.red?'You are sent off':l.inj?'You go off injured':'You are taken off'});
    // the match engine says he was booked, not when: a minute of his own time on the pitch, the same every time the report is opened
    if(s&&s.yc>0)evs.push({t:iv[0]+1+Math.floor(R('yc|'+l.c+l.wk+l.hg+l.ag).r()*Math.max(1,iv[1]-iv[0]-1)),kind:'yellow',title:'You are booked'});
    let h=0,a=0;
    const events=evs.sort((x,y)=>x.t-y.t).map(({t,e,kind,title})=>{
      if(!e)return{at:at(t),minute:min(t),kind,home:null,title,text:null,score:null,me:true,assisted:false};
      if(e.s)a++;else h++;
      return{at:at(t),minute:(e.mt||e.m)+"'",kind:'goal',home:!e.s,title:you(e.n,e.me),text:e.a?'Assist: '+you(e.a,e.am):null,score:h+'–'+a,me:!!(e.me||e.am),assisted:!!e.am};
    });
    const side=i=>{
      const name=i?l.a:l.h;
      return{name,clubNo:nation(l)?null:clubNo(name),clubId:logo(name),home:!i,men:((l.lu||[])[i]||[]).map(x=>{
        const p=x.me?null:ST.W.pl[x.id],him=p&&p.n===x.n?p:null,sd=x.me?me.sd:him?him.sd:null,did=[x.g&&plural(x.g,'goal'),x.a&&plural(x.a,'assist')].filter(Boolean);   // the number of a player who stopped goes to a new one
        return{id:him&&him.cl>=0?x.id:null,name:x.n,pos:plab({pos:x.pos,sd}),job:job(x.pos,sd),sub:!!x.sub,rating:x.r,me:!!x.me,
          did:x.me&&did.length?did.join(' · '):null,   // what his text starts with, to stand out
          text:[...did,'Overall '+Math.round(x.o),plural(x.m,'minute'),x.on!=null&&'On '+min(x.on),x.off!=null&&'Off '+min(x.off)].filter(Boolean).join(' · ')};
      })};
    };
    const t=l.ts,stat=(label,x,y,f)=>({label,home:f?f(x):String(x),away:f?f(y):String(y),share:x+y?Math.round(x/(x+y)*100):50});
    const boss=l.k==='nat'?natMgr(me.nat):(c=>c?mgr(c):null)(club(l.sd?l.aid:l.hid)||mine());
    return{score:Object.assign(scoreOut(l),{title:comp(l.c)}),
      ticks:[[0,"0'"],[45+L.a1,'HT'],[90+L.a1+L.a2,'FT']].concat(L.et?[[T,'AET']]:[]).map(([t,label])=>({at:at(t),label})),on:s?{from:at(iv[0]),to:at(iv[1])}:null,events,
      best:l.motm?{name:you(l.motm.n,l.motm.me),rating:l.motm.r,me:!!l.motm.me}:null,
      verdict:s&&boss?{name:boss,text:R('vd|'+l.c+l.wk+l.hg+l.ag).pick(verdicts(s.rating))}:null,   // the same words as on the website
      warnings:[l.inj&&'Injury: '+l.inj.t+', about '+plural(l.inj.w,'week')+'.',l.red&&'Sent off. You miss the next match.'].filter(Boolean),
      mine:s?mineOut(pos,l,iv):null,breakdown:s?ratingOut(pos,s):null,touches:s?touchesOut(l):null,teams:[side(0),side(1)],my:l.sd||0,
      stats:t?[stat('Possession',t.poss[0],t.poss[1],v=>v+'%'),stat('Shots',t.h.sh,t.a.sh),stat('Shots on target',t.h.sot,t.a.sot),stat('Expected goals',t.h.xg,t.a.xg,v=>v.toFixed(2)),stat('Corners',t.h.cor,t.a.cor),stat('Fouls',t.h.fls,t.a.fls),stat('Yellow cards',t.h.yc,t.a.yc)]:[]};
  }

  /* ---------- team ---------- */
  const FORM='4-2-3-1',LINES=[['ST'],['LW','AM','RW'],['DM','CM'],['LB','CB','RB'],['GK']],ACROSS=LINES.flat();   // how SLOTS stand on the pitch: from the front, left to right
  const job=(pos,sd)=>SIDED[pos]&&sd?(sd==='L'?'Left ':'Right ')+POSN[pos].toLowerCase():POSN[pos];   // "Left winger", for reading out
  const inSquad=()=>ST.phase==='play'&&ST.me.role!=='youth',in18=()=>ST.phase==='play'&&ST.me.role==='youth'&&!!ST.u18;   // in the U18s of a season that has their league
  // the likely line-up, picked like the match engine picks it: one winger and one full-back per flank, me on my own flank when I would start.
  // side is the flank a wide player lines up on, line his row on the pitch (0 is the attack). man is whoever has my place, or would have it without me
  function lineup(c,yth){
    const me=ST.me,bp=byPos(c),used={},pair={};for(const k in SIDED)pair[k]=flankPair(bp[k]||[]);
    const xi=[];for(const pos of SLOTS){const k=used[pos]=used[pos]||0;used[pos]++;const p=(pair[pos]||bp[pos]||[])[k];if(p)xi.push({p,pos,sd:SIDED[pos]?(k?'R':'L'):null})}
    const spot=xi.filter(x=>x.pos===me.pos&&(!x.sd||x.sd===me.sd)).sort((a,b)=>a.p.ovr-b.p.ovr)[0],man=spot?spot.p:null;
    if(spot&&(yth||inSquad())&&!(me.inj>0||me.sus>0)&&(yth||me.role==='starter'||me.ovr>man.ovr)){spot.p=me;spot.me=true}
    const row=x=>{const pos=plab({pos:x.pos,sd:x.sd}),name=x.me?me.name:x.p.n;return{id:x.me?null:idOf(x.p),name,short:x.me?'You':surname(name),pos,job:job(x.pos,x.sd),side:x.sd,line:LINES.findIndex(l=>l.includes(pos)),ovr:x.p.ovr,me:!!x.me}};
    return{man,ahead:!!(spot&&spot.me),xi:xi.map(row).sort((a,b)=>ACROSS.indexOf(a.pos)-ACROSS.indexOf(b.pos))};
  }
  const idOf=p=>p.id<0?null:p.id;   // a U18 player has no page of his own
  // me against him, whoever starts first. Only the games of the team shown count, so a youth player has none for the first team yet
  // best is the side with the better number: 0, 1, or null when they are level
  function versus({man,ahead},yth){
    const me=ST.me;if(!man||ST.phase!=='play'||!me.ss)return null;
    const k=x=>yth?me.ss.yth[x]||0:clubSS(me,x),sides=[[me.ovr,avg(k('rs'),k('rn')),k('ap'),k('g'),k('a'),k('cs')],[man.ovr,avg(man.rs,man.ap),man.ap,man.g,man.a,man.cs|0]];if(!ahead)sides.reverse();
    const row=(label,f,show=x=>x.toFixed(2))=>{const v=sides.map(f),t=v.map(x=>x==null?'–':show(x));return{label,values:t,best:t[0]===t[1]?null:(v[0]==null?-1:v[0])>(v[1]==null?-1:v[1])?0:1}},per=i=>x=>x[2]?x[i]/x[2]:null;
    const you={id:null,name:'You',full:me.name,me:true},him={id:idOf(man),name:surname(man.n),full:man.n,me:false};
    return{verb:ahead?'start ahead of':'starts ahead of',men:ahead?[you,him]:[him,you],
      rows:[row('Overall',x=>x[0],String),row('Average rating',x=>x[1]),...(keeper()?[row('Clean sheets a game',per(5))]:[row('Goals a game',per(3)),row('Assists a game',per(4))])]};
  }
  // his chance to start the next match, or why there is none to give
  function startOut(yth){
    const me=ST.me,x=ST.phase==='play'&&(yth||me.role!=='youth')?coming(1)[0]:null;
    if(!x)return{start:null,idle:ST.phase==='retired'?'You have retired':me.role==='youth'?'You play for the U18s':'No matches left this season'};
    const f=x.f,away=country(f);   // with his country the opponent is not known yet
    return{idle:null,start:{pct:Math.round(startChance(x.k,x.rest)*100),opp:away?f.comp.split(' · ').pop():f.opp,oppId:f.oppId,oppNo:away?null:clubNo(f.opp),place:away?me.nat:f.neutral?'Neutral ground':f.home?'Home':'Away',comp:away?null:f.comp.split(' · ')[0],
      reason:yth?null:aheadWhy(),status:me.inj>0?'Injured, '+plural(me.inj,'matchday')+' out':me.sus>0?'Suspended':ROLEN[me.role]}};
  }
  function trustOut(){const v=Math.round(ST.me.trust||60);return{value:v,word:trustWord(v)}}   // the word goes with the number shown
  // where the club is against what the board wants: inside it with points to spare, or short of the last place that will do
  function targetOut(c){
    const g=boardGoal(c),T=table(c.lg),i=T.findIndex(x=>x.id===c.id),games=Math.min(LGN[c.lg].md,leagueStop(c.lg)),z=places(c.lg).zone;
    const rows=T.map((x,j)=>({name:x.name,pts:x.t.p,left:Math.max(0,games-played(x.t)),zone:z(j,T.length)}));
    return{goal:g.t,ok:played(c.t)?i<g.max:null,now:played(c.t)?ordE(i+1)+', '+posLine(rows,i,games,1):'No league matches played yet'};
  }
  function squad(men,withMe,yth){
    const me=ST.me,L=men.map(p=>({id:idOf(p),name:p.n,pos:plab(p),job:job(p.pos,p.sd),age:p.age||p.yrs,ovr:p.ovr,apps:p.ap,goals:p.g,assists:p.a,avg:avg(p.rs,p.ap),me:false}));
    if(withMe)L.push({id:null,name:me.name,pos:plab(me),job:job(me.pos,me.sd),age:me.age,ovr:me.ovr,apps:my('ap'),goals:my('g'),assists:my('a'),avg:avg(my('rs'),my('rn')),me:true});
    // what he has done, for the U18s, who have no page to show it
    for(const p of L)p.did=yth&&p.apps?[plural(p.apps,'game'),p.goals&&plural(p.goals,'goal'),p.assists&&plural(p.assists,'assist'),p.avg.toFixed(2)].filter(Boolean).join(' · '):null;
    return L.sort((a,b)=>b.ovr-a.ovr);
  }
  // what the U18s of my club have done: a table row with the clean sheets and the record at home and away, like the one a club has
  function record18(id){
    const t={p:0,w:0,d:0,l:0,gf:0,ga:0,cs:0};
    for(const[h,,hg,ag]of Object.values(ST.u18.res)){
      const at=h===id?'h':'a',[f,g]=h===id?[hg,ag]:[ag,hg],r=wdl(f,g).toLowerCase();t.gf+=f;t.ga+=g;t[r]++;t[at+r]=(t[at+r]|0)+1;t.p+=r==='w'?3:r==='d'?1:0;if(!g)t.cs++;
    }
    return t;
  }
  const country=f=>f.comp.startsWith(ST.me.nat+' · ')||TOURRE.test(f.comp);   // my country's games are not the club's
  // side 'first' shows the first team to a player of the U18s, who otherwise gets his own
  function team(o){
    const me=ST.me,c=mine(),inYouth=!!c&&in18(),yth=inYouth&&o.side!=='first';if(!c)return{empty:ST.phase==='youth'?'Your team shows up here once you have joined an academy.':ST.phase==='retired'?'You have retired.':'You have no club at the moment.',start:null,idle:null,trust:null,target:null,youth:false,inYouth,club:clubName(),clubNo:null,clubId:logo(clubName()),summary:null,manager:null,board:null,ground:null,spot:null,formation:null,xi:[],squad:[],stats:[],scorers:[],assists:[],fixtures:[]};
    const t=yth?record18(c.id):c.t,L=lineup(yth?u18Side(c.id):c,yth),sq=squad(yth?ST.u18.sq:c.sq.map(id=>ST.W.pl[id]),yth||inSquad(),yth),place=yth?u18Table(c.lg).findIndex(x=>x.id===c.id)+1:posOf(c),rec=(...a)=>a.map(x=>x|0).join('–');
    const top=(k,k2)=>sq.filter(p=>p[k]>0).sort((a,b)=>b[k]-a[k]||b[k2]-a[k2]).slice(0,3).map(p=>({id:p.id,name:p.name,value:p[k],me:p.me}));
    return{empty:null,...startOut(yth),trust:ST.phase==='play'&&(yth||me.role!=='youth')?trustOut():null,target:yth?null:targetOut(c),youth:yth,inYouth,club:c.name,clubNo:c.id,clubId:logo(c.name),summary:(yth?u18Name(c.lg):LGN[c.lg].n)+' · '+(played(t)?ordE(place)+' · '+plural(t.p,'point'):'Pre-season'),manager:mgr(c),board:boardGoal(c).t,ground:c.gd||null,
      spot:versus(L,yth),formation:FORM,xi:L.xi,squad:sq,
      stats:[['Won',t.w],['Drawn',t.d],['Lost',t.l],['Points',t.p],['Goals scored',t.gf],['Goals let in',t.ga],['Clean sheets',t.cs|0],['Home',rec(t.hw,t.hd,t.hl)],['Away',rec(t.aw,t.ad,t.al)]].map(([label,v])=>({label,value:String(v)})),
      scorers:top('goals','assists'),assists:top('assists','goals'),
      fixtures:results(yth).map(f=>Object.assign(f,{note:(f.neutral?'Neutral ground · ':f.home?'Home · ':'Away · ')+f.comp.replace(/^.+ · (Match(day)? \d+)$/,'$1')})).concat(upcoming(60,yth).map(f=>Object.assign(f,{gf:null,ga:null,result:null,rating:null,note:yth?f.comp.replace('U18 League · ',''):f.comp}))).filter(f=>!country(f)).map(f=>Object.assign(f,{oppNo:clubNo(f.opp)}))};
  }

  /* ---------- league ---------- */
  // of a tie over two games: the first score, then both added up
  const tieOut=t=>{const h=club(t.h).name,a=club(t.a).name,d=t.w!=null,l=t.l1;return{home:h,homeId:logo(h),homeNo:parentClub(t.h),away:a,awayId:logo(a),awayNo:parentClub(t.a),hg:d?t.hg:l?l[0]:null,ag:d?t.ag:l?l[1]:null,pens:!!t.pen,note:d?(t.pen?club(t.w).name+' won on penalties':t.aw?club(t.w).name+' won on away goals':t.rp?'After a replay':l?'On aggregate':null):l?t.rp?'To be replayed':'After the first leg':null,played:d||!!l,winner:d?club(t.w).name:null,me:t.h===ST.me.cl||t.a===ST.me.cl}};
  const rowOut=(c,t,i,p,zone)=>({pos:i+1,club:c.name,clubId:logo(c.name),clubNo:c.id,p,w:t.w,d:t.d,l:t.l,gd:t.gf-t.ga,pts:t.p,me:c.id===ST.me.cl,group:null,zone:zone||null,form:null});
  // the last five results, oldest first. A club keeps its form over the summer, so only this season's games count
  const lastFive=(f,n)=>n?(f||'').slice(-Math.min(5,n)):'';
  // where my club stands, in the words of posLine, and every club from the top down to three below it. Null when it is not in this table, before the first match and once he has retired
  function standing(table,games,title){
    const at=table.findIndex(x=>x.me);if(at<0||ST.phase==='retired')return null;
    const T=table.filter(x=>x.group===table[at].group),i=T.indexOf(table[at]),x=T[i];if(!T.some(y=>y.p))return null;
    const top=posLine(T.map(y=>({name:y.club,pts:y.pts,left:Math.max(0,games-y.p),zone:y.zone})),i,games,title);
    return{pos:x.pos,place:ordE(x.pos),of:T.length,pts:x.pts,where:null,after:null,top,next:null,near:T.slice(0,i+4).map(y=>({club:y.club,clubId:y.clubId,pos:y.pos,pts:y.pts,me:y.me}))};
  }
  // what each place in a division leads to, by the rules of euroField and promoRel
  function places(lg){
    const l=LGN[lg],N=['','one','two','three','four','five','six'],{auto:up,po,down,rp}=poPlaces(lg);
    const top=l.tier===1,eu=top?euNext(lg).filter(x=>x[1]):[],claims=top?euClaims(lg):null,T=table(lg);
    return{zone:(i,n)=>i<up?'Promotion place':i<up+po?'Play-off place':top&&claims.has(T[i].id)?EUN[claims.get(T[i].id)]+' place':i>=n-down?'Relegation place':i>=n-down-rp?'Relegation play-off place':null,
      note:(top?'Lines mark '+eu.map(x=>'the '+EUN[x[0]]+' places').join(', ')+' and the bottom '+N[down]+', who go down':
        'Lines mark the top '+N[up]+', who go up'+(po?', the next '+N[po]+', who play off':'')+(down?', and the bottom '+N[down]+', who go down':''))+
        (rp?', with the club above them in a play-off':'')+'.'+(top?' A cup winner who finishes lower takes one of the European places.':'')};
  }
  // which rounds to show: the one asked for, or the next one followed by the last one
  const rounds=(want,done,n)=>want!=null?[clamp(Math.round(+want)||1,1,n)]:[done+1,done].filter(x=>x>=1&&x<=n);
  function leaders(list){
    const row=(x,f)=>({id:x.me?null:x.id,name:x.n,club:club(x.cl).name,clubId:logo(club(x.cl).name),value:f(x),me:!!x.me});
    // ties keep one order: goals and assists together, then the name
    const order=(f,min)=>list.filter(x=>x.ap>=(min||0)&&f(x)>0).sort((a,b)=>f(b)-f(a)||b.g+b.a-a.g-a.a||a.n.localeCompare(b.n));
    const top=(f,min,n=30)=>order(f,min).slice(0,n).map(x=>row(x,f));
    const pin=f=>{const L=order(f),i=L.findIndex(x=>x.me);return i<30?null:Object.assign(row(L[i],f),{rank:i+1})};
    return{goals:top(x=>x.g),assists:top(x=>x.a),rating:top(x=>avg(x.rs,x.ap)||0,Math.min(8,Math.max(1,...list.map(x=>x.ap))),10),
      mine:{goals:pin(x=>x.g),assists:pin(x=>x.a)}};
  }
  // the Cups tab: a few lines for each cup, about his own club where it takes part and about the country's clubs where it does not
  const NATION={England:'English',Spain:'Spanish',Germany:'German',Italy:'Italian',France:'French'},line=(title,text,value,c)=>({title,text,value:String(value),club:c==null?null:{id:c,name:club(c).name}});   // club is the one the line names, if it does
  const ahead=name=>upcoming(60).filter(f=>f.comp.startsWith(name+' · ')).slice(0,3).map(f=>{const r=f.comp.split(' · ').slice(1).join(', ').replace(/(League phase|Group stage), g/,'G');return line(f.opp,r,f.neutral?'Neutral ground':f.home?'Home':'Away',clubNo(f.opp))});
  // the round a cup is in: the next draw, or the results of a round that is still open or was the last
  function cupDrawOut(k){
    const cp=ST.cups[k],n=cp.rounds.length,next=cupDraw(k).ties,i=next.length?n:n-1;
    return{name:CUPS[k].n,round:cp.R[i]?cp.R[i].n:null,ties:(next.length?next:cp.rounds[i]||[]).map(tieOut)};
  }
  function cupCard(k){
    const cp=ST.cups[k],me=ST.me,n=cp.rounds.length-(cupOpen(cp)?1:0),out=cp.R.length>1?[line('Rounds played',null,n+' of '+cp.R.length)]:cp.win==null?[line('Final',null,cp.cur.map(id=>club(id).name).join(' v '))]:[];
    if(cp.win!=null)out.push(line('Winners',null,club(cp.win).name,parentClub(cp.win)));
    if(me.cl>=0&&LGN[club(me.cl).lg].country===CUPS[k].c&&cp.win!==me.cl&&(!CUPS[k].t||inCup(k,me.cl)))out.push(line(club(me.cl).name,null,cupStatus(k),me.cl),...ahead(CUPS[k].n));
    return{name:CUPS[k].n,rows:out,draw:cupDrawOut(k)};
  }
  const euTeams=k=>ST.eu[k].teams.concat(ST.eu[k].drop||[]);
  function euCup(k,country){
    const e=ST.eu&&ST.eu[k];if(!e)return null;
    const me=ST.me,tab=e.lp.tab,rk=e.rank||euRank(k),G=e.grp&&euGroups(k),games=e.lp.fx.length,done=Math.max(...e.teams.map(id=>tab[id].pl)),n=e.rounds.length,from=L=>L.filter(id=>LGN[club(id).lg].country===country).length,who=NATION[country]+' clubs ',out=[];
    if(e.win!=null)out.push(line('Winners',null,club(e.win).name,e.win));
    if(me.cl>=0&&inEu(k,me.cl)&&LGN[club(me.cl).lg].country===country){
      const gi=G?G.findIndex(x=>x.includes(me.cl)):-1,L=G?G[gi]||[]:rk,at=L.indexOf(me.cl),was=e.rounds.map(r=>r.some(t=>t.h===me.cl||t.a===me.cl)).lastIndexOf(true),alive=euAlive(k,me.cl),phase=G?'Group '+String.fromCharCode(65+gi):'League phase',place=ordE(at+1)+' of '+L.length+' in '+(G?phase:'the league phase'),T=tab[me.cl],so=done&&T?plural(T.p,'point')+' after '+plural(T.pl,'game'):phase;   // a club that came down has no row in this table
      if(e.win!==me.cl)out.push(line(club(me.cl).name,!n?so:was>=0?euRound(k,was):alive?'Straight to the round of 16':place,!n?done?place:'Not started':alive?'Still in':'Out',me.cl),...ahead(EUN[k]));
    }else if(n)out.push(...(e.win!=null?[]:[line('Stage',null,euStage(k).replace(' (complete)','')),line(who+'still in',null,from(euTeams(k).filter(id=>euAlive(k,id))))]));
    else out.push(...(done?G?[line(who+'in the top two',null,from(G.flatMap(x=>x.slice(0,2))))]:[line('Leaders',null,club(rk[0]).name,rk[0]),line(who+'in the top 8',null,from(rk.slice(0,8)))]:[line(who+'taking part',null,from(e.teams))]));
    return out.length?{name:EUN[k],rows:out,draw:null}:null;
  }
  function domestic(lg,on,round){
    const me=ST.me,T=table(lg),n=Math.max(...T.map(c=>played(c.t))),md=LGN[lg].md,out={id:lg,name:LGN[lg].n,when:label(ST.season)+' · '+(n?'Matchday '+n+' of '+md:'Pre-season')};
    if(on('table')){const z=places(lg);out.table=T.map((c,i)=>Object.assign(rowOut(c,c.t,i,played(c.t),z.zone(i,T.length)),{form:lastFive(c.f,played(c.t))}));out.tableNote=z.note;out.games=Math.min(md,leagueStop(lg))}
    if(on('matches')){
      const fx=fixtures(lg),res=(ST.res&&ST.res[lg])||{};
      out.rounds=fx.map((_,i)=>({round:i+1,name:'Matchday '+(i+1)}));
      out.matches=rounds(round,Object.keys(res).length,md).flatMap(w=>(res[w]||fx[w-1]).map(([h,a,hg,ag])=>({round:w,name:'Matchday '+w,date:matchDate(w,h),home:club(h).name,homeId:logo(club(h).name),homeNo:h,away:club(a).name,awayId:logo(club(a).name),awayNo:a,hg:hg==null?null:hg,ag:ag==null?null:ag,pens:false,note:null,played:hg!=null,me:h===me.cl||a===me.cl})));
    }
    if(on('leaders')){
      const L=me.ss&&me.ss.lg,list=ST.W.pl.filter(p=>p&&p.cl>=0&&club(p.cl).lg===lg);
      if(L&&L.ap&&club(me.cl).lg===lg)list.push({n:me.name,cl:me.cl,g:L.g,a:L.a,ap:L.ap,rs:L.rs,me:1});
      out.leaders=leaders(list);if(L&&mine()&&mine().lg===lg)out.you={goals:L.g,assists:L.a};
    }
    if(on('cups')&&ST.cups){
      const own=k=>me.cl>=0&&LGN[club(me.cl).lg].country===LGN[lg].country&&inEu(k,me.cl),ks=euKeys(),top=ks.find(k=>own(k)&&euAlive(k,me.cl))||ks.filter(own).pop()||ks[0];   // the European cup his own club is in comes first
      out.cups=[euCup(top,LGN[lg].country),...cupKeys(LGN[lg].country).map(cupCard),...ks.filter(k=>k!==top).map(k=>euCup(k,LGN[lg].country)),ST.cups.usc?cupCard('usc'):null].filter(Boolean);
    }
    return out;
  }
  function europe(k,on,round){
    const me=ST.me,e=ST.eu&&ST.eu[k],out={id:EUL.find(x=>x[1]===k)[0],name:EUN[k],when:label(ST.season)+' · Not started'};if(!e)return out;
    const tab=e.lp.tab,done=Math.max(...e.teams.map(id=>tab[id].pl)),games=e.lp.fx.length,game=w=>euPhase(k)+', game '+w;
    if(done)out.when=label(ST.season)+' · '+(e.rounds.length?euStage(k).replace(' (complete)',''):game(done)+' of '+games);
    if(on('table')){
      const rows=(L,g)=>L.map((id,i)=>Object.assign(rowOut(club(id),tab[id],i,tab[id].pl,euZone(k,i)),{group:g}));
      out.table=e.grp?euGroups(k).flatMap((x,i)=>rows(x,'Group '+String.fromCharCode(65+i))):rows(e.rank||euRank(k),null);out.games=games;
      const z=[0,1,2].map(i=>euZone(k,i)),go=x=>x==='Play-off place'?'play off for the round of 16':'go to the '+x.replace(/ place$/,'').replace(/^R/,'r');
      out.tableNote=!e.grp?'Lines mark the top eight, who go straight to the round of 16, and the next sixteen, who play off to join them.':
        (z[0]===z[1]?'The top two '+go(z[0]):'The winners '+go(z[0])+', and second place '+go(z[1]).replace(/^play off/,'plays off'))+'.'+(z[2]?' Third place goes on in the '+z[2].replace(/ place$/,'')+'.':'');
    }
    // the rounds are the games of the groups or the table first, then the knockouts. The engine only keeps tables, not scores, for the first ones, so only my own games have one
    const kos=e.rounds.map((_,i)=>i).filter(i=>e.rounds[i].length),n=games+kos.length;
    if(on('matches')){
      out.rounds=Array.from({length:n},(_,i)=>({round:i+1,name:i<games?game(i+1):euRound(k,kos[i-games])}));if(done)out.matchNote='Scores in the '+euPhase(k).toLowerCase()+" are only kept for your own club's games.";
      out.matches=rounds(round,kos.length?n-1:done,n).flatMap(w=>{
        const ko=kos[w-games-1],wk=w<=games?EULPW[w-1]:EUKOW[ko][0],base=(h,o)=>Object.assign({round:w,name:out.rounds[w-1].name,date:matchDate(wk,h,true)},o);
        if(w>games)return e.rounds[ko].map(t=>{const o=tieOut(t);delete o.winner;return base(t.h,o)});
        const l=(ST.mineLog||[]).find(x=>x.c===euLabel(k,{p:'lp',m:w}));
        return e.lp.fx[w-1].map(([h,a])=>{const me_=h===me.cl||a===me.cl,s=me_&&l?(h===me.cl?[l.gf,l.ga]:[l.ga,l.gf]):[null,null];return base(h,{home:club(h).name,homeId:logo(club(h).name),homeNo:h,away:club(a).name,awayId:logo(club(a).name),awayNo:a,hg:s[0],ag:s[1],pens:false,note:null,played:w<=done,me:me_})});
      });
    }
    if(on('leaders')){   // European goals are all the engine counts per player. A club that came down has some in two competitions
      const drop=e.drop||[],list=ST.W.pl.filter(p=>p&&p.eg>0&&p.cl>=0).map(p=>({id:p.id,n:p.n,cl:p.cl,g:drop.includes(p.cl)?p.ed||0:e.teams.includes(p.cl)?p.eg-(p.ed||0):0,a:0,ap:0,rs:0})),mine=(ST.mineLog||[]).reduce((t,l)=>t+(l.c.startsWith(EUN[k]+' · ')?l.g:0),0);
      if(mine)list.push({n:me.name,cl:me.cl,g:mine,a:0,ap:0,rs:0,me:1});
      out.leaders=Object.assign(leaders(list),{assists:[],rating:[]});if(inEu(k,me.cl))out.you={goals:mine,assists:0};
    }
    if(on('cups')){const n=e.rounds.length;const c=euCup(k,me.cl>=0?LGN[club(me.cl).lg].country:CO[0]);if(c&&n)c.draw={name:EUN[k],round:euRound(k,n-1),ties:e.rounds[n-1].map(tieOut)};out.cups=[c,ST.cups.usc&&k!=='uecl'?cupCard('usc'):null].filter(Boolean)}
    return out;
  }
  // the U18 league of a division
  function academy(lg,on,round){
    const me=ST.me,fx=u18Rounds(lg),n=fx.length,done=Math.min(n,u18WeeksPlayed()),out={id:1000+lg,name:u18Name(lg),when:label(ST.season)+' · '+(done?'Match '+done+' of '+n:'Not started')};
    if(on('table')){out.games=n;const form={};for(const[h,a,hg,ag]of u18Played(lg)){form[h]=(form[h]||'')+wdl(hg,ag);form[a]=(form[a]||'')+wdl(ag,hg)}out.table=u18Table(lg).map((x,i)=>Object.assign(rowOut(club(x.id),x.t,i,played(x.t)),{form:lastFive(form[x.id],played(x.t))}));out.tableNote='The U18 teams of the clubs in the '+LGN[lg].n+'. '+(ST.u18?'Each pair meets once a season.':'Your own matches count from next season.')}
    if(on('matches')){
      out.rounds=fx.map((_,i)=>({round:i+1,name:'Match '+(i+1)}));
      out.matches=rounds(round,done,n).flatMap(w=>(w<=done?u18Results(lg,w,fx[w-1]):fx[w-1]).map(([h,a,hg,ag])=>({round:w,name:'Match '+w,date:matchDate(2*w,h),home:club(h).name,homeId:logo(club(h).name),homeNo:h,away:club(a).name,awayId:logo(club(a).name),awayNo:a,hg:hg==null?null:hg,ag:ag==null?null:ag,pens:false,note:null,played:hg!=null,me:h===me.cl||a===me.cl})));
    }
    if(on('leaders')&&in18()&&club(me.cl).lg===lg)out.you={goals:me.ss.yth.g,assists:me.ss.yth.a};
    if(on('leaders')&&ST.u18)out.leaders=Object.assign(leaders(u18Scorers(lg).map(x=>({id:null,ap:0,rs:0,...x}))),{rating:[]});   // only his own team's ratings are known
    return out;
  }
  // tab (table, matches, leaders, cups) fills only that part, which is quicker; without it everything is filled
  function league(o){
    const c=mine(),want=o.lg!=null?+o.lg:c?c.lg+(in18()?1000:0):0,eu=euMenu().find(x=>x[0]===want),yth=ST.phase==='play'&&!!LGN[want-1000],lg=yth?want-1000:LGN[want]?want:0,tabs=['table','matches','leaders','cups'],on=t=>!tabs.includes(o.tab)||o.tab===t;
    const home=c?LGN[c.lg].country:CO[0],near=l=>l.country===home?-1:CO.indexOf(l.country);   // his own country first
    const young=ST.phase==='play'?LGN.map((l,i)=>({id:1000+i,name:u18Name(i),country:l.country,tier:l.tier+10})).filter(x=>x.tier===11||c&&x.id===1000+c.lg):[];   // after the divisions: the top U18 league of each country, and his own club's
    const out={leagues:LGN.map((l,id)=>({id,name:l.n,country:l.country,tier:l.tier})).concat(young).sort((a,b)=>near(a)-near(b)||a.tier-b.tier).concat(euMenu().map(([id,k])=>({id,name:EUN[k],country:'Europe',tier:1}))),
      table:[],tableNote:null,rounds:[],matches:[],matchNote:null,leaders:{goals:[],assists:[],rating:[],mine:null},cups:[],cupNames:[],race:[],young:[],mine:null,you:null};
    if(on('leaders')&&ST.me.ss&&!yth){
      // the ones the chances are shared between, and me wherever I am
      const runners=(rows,od)=>rows.map((r,i)=>[r,i]).filter(([r,i])=>i<od.length||r.me).map(([r,i])=>({rank:i<od.length?i+1:0,id:r.me?null:r.id??r.p.id,name:r.n,club:club(r.c).name,clubId:logo(club(r.c).name),goals:r.g,assists:r.a,pct:i<od.length?Math.round(od[i]*100):null,me:!!r.me}));
      const all=race(),kids=youngRace();out.race=runners(all,bdoOdds(all,bdoSize()));out.young=runners(kids,youngOdds(kids))}
    Object.assign(out,eu?europe(eu[1],on,o.round):yth?academy(lg,on,o.round):domestic(lg,on,o.round));if(ST.phase==='retired')out.you=null;out.mine=standing(out.table,out.games,eu?0:1);delete out.games;out.cupNames=CO.map(n=>({country:n,names:Object.values(CUPS).filter(c=>c.c===n).map(c=>namesIn(c.n,ST.season))})).filter(x=>x.names.length);
    if(eu&&out.mine){const x=out.table.find(y=>y.me);out.mine.where='in '+(x.group||'the league phase');out.mine.after=plural(x.pts,'point')+' after '+plural(x.p,'game')}
    return out;
  }

  /* ---------- career ---------- */
  const groups=()=>ST.me.pos==='GK'||!ST.me.sub?(ST.me.pos==='GK'?GKK:OUTK).map(k=>[k,[]]):GROUPS;
  const focusKeys=()=>groups().flatMap(([k,l])=>l.length?l:[k]);
  // the biggest first, in the order of the website's cabinet: Europe and the national team, the top divisions, the cups, the lower divisions, then the super cups
  const HONOURS=[['ucl','Champions League'],['wc','World Cup'],['euro','European Championship'],['copa','Copa América'],['afcon','Africa Cup of Nations'],['asian','Asian Cup'],['gold','Gold Cup'],...LGN.filter(l=>l.tier===1).map(l=>['league',l.n]),['uel','Europa League'],['uecl','Conference League'],...[0,2,3].flatMap(t=>Object.values(CUPS).filter(c=>(c.t||0)===t).map(c=>[t?'lcup':'cup',c.n])),...LGN.filter(l=>l.tier>1).sort((a,b)=>a.tier-b.tier).map(l=>['league',l.n]),...Object.values(CUPS).filter(c=>c.t===4).map(c=>['scup',c.n])];
  const AWARDS=[['bdo',"Ballon d'Or"],['bdo',"FIFA Ballon d'Or"],['kopa','Kopa Trophy'],['gboy','Golden Boy'],['yashin','Yashin Trophy'],['gboot','Golden Boot'],['potsn','Player of the Season']];
  // an award of a league is stored as "PL Golden Boot": the leagues share one tile, and each says when he won it there
  const split=t=>{const m=/^(.+) (Golden Boot|Player of the Season)$/.exec(t);return m?[m[2],(LGN.find(x=>x.s===m[1])||{n:m[1]}).n]:[t,null]};
  function trophies(){
    const list=(kind,order,won)=>{
      const by=new Map();for(const[name,league,s]of won){const t=by.get(name)||by.set(name,new Map()).get(name);t.set(league,(t.get(league)||[]).concat(s))}
      const at=n=>{const i=order.findIndex(x=>x[1]===n);return i<0?order.length:i};
      return[...by].sort((a,b)=>at(a[0])-at(b[0])).map(([name,t])=>{const w=[...t].map(([league,seasons])=>({league,seasons}));return{key:(order[at(name)]||[kind])[0],name,kind,count:w.reduce((n,x)=>n+x.seasons.length,0),won:w}});
    };
    return list('trophy',HONOURS,ST.me.hon.map(h=>[h.t,null,h.s])).concat(list('award',AWARDS,ST.me.aw.filter(a=>!/: #\d+$/.test(a.t)).map(a=>[...split(a.t),a.s])));   // a place on the Ballon d'Or list is not a prize
  }
  // every prize he has, with when and where, and an empty place for each one still within reach: those of his club's country, Europe,
  // his national team and himself. A prize won somewhere he has since left keeps its place
  function cabinet(){
    const me=ST.me,country=me.cl>=0?LGN[club(me.cl).lg].country:null,at=s=>(me.rows.find(r=>r.s===s)||{}).club||(me.cl>=0?club(me.cl).name:'');
    const wins=new Map(),add=(name,w)=>wins.set(name,(wins.get(name)||[]).concat(w));
    for(const h of me.hon)add(h.t,{season:h.s,club:h.c,note:null});
    for(const a of me.aw)if(!/: #\d+$/.test(a.t)){const[n,league]=split(a.t);add(n.replace(/^FIFA /,''),{season:a.s,club:at(a.s),note:league})}
    const cups=t=>Object.values(CUPS).filter(c=>c.c===country&&(c.t||0)===t&&!(c.last&&ST.season>c.last)).map(c=>[t===4?'scup':t?'lcup':'cup',c.n]);
    const team=[['ucl','Champions League'],['uel','Europa League'],['uecl','Conference League'],['wc','World Cup'],HONOURS.find(x=>x[1]===(CONF[confOf(me.nat)].cup||'European Championship')),
      ...LGN.filter(l=>l.country===country&&l.tier===1).map(l=>['league',l.n]),...cups(0),...cups(2),['scup','UEFA Super Cup'],...cups(4)];
    const young=me.age<21,own=[['bdo',"Ballon d'Or"],...(young?[['gboy','Golden Boy'],['kopa','Kopa Trophy']]:[]),...(keeper()?[['yashin','Yashin Trophy']]:[['gboot','Golden Boot']]),['potsn','Player of the Season']];
    const fill=(list,won)=>{
      for(const[name,key]of won)if(!list.some(x=>x[1]===name))list.push([key,name]);
      return list.map(([key,name])=>({key,name,wins:wins.get(name)||[]}));
    };
    const keyOf=(order,name,other)=>(order.find(x=>x[1]===name)||[other])[0];
    const mine=(list,order,other)=>[...new Set(list)].map(n=>[n,keyOf(order,n,other)]);
    return{team:fill(team,mine(me.hon.map(h=>h.t),HONOURS,'cup')),
      personal:fill(own,mine(me.aw.filter(a=>!/: #\d+$/.test(a.t)).map(a=>split(a.t)[0].replace(/^FIFA /,'')),AWARDS,'medal'))};
  }
  /* ---------- hidden records and feats: nothing about one is shown until it is earned ---------- */
  // worked out from what the save proves: the match log, the season rows, this season's figures and the tallies kept from now on
  function hidden(){
    const me=ST.me,T=me.tal||{cards:{},out:{},inj:{},debut:null},now=label(ST.season),out=[],keeper_=me.pos==='GK';
    const got=(key,title,value,detail)=>out.push({key,title,value,detail});
    const senior=me.rows.filter(r=>!r.youth&&r.ap),cur=me.cl>=0&&me.role!=='youth'&&ST.phase!=='youth'?club(me.cl).name:null,playing=!!(cur&&me.ss&&me.ss.lg);
    const log=(me.log||[]).map(l=>({s:label(l[0]),c:l[1],o:l[2],rt:l[6],g:l[7],a:l[8]})).filter(l=>l.rt!=null&&logKind(l)==='c');
    // the most of something in one season, once it has reached n
    const season=(key,title,counts,n,word)=>{const best=Object.entries(counts).sort((a,b)=>b[1]-a[1])[0];if(best&&best[1]>=n)got(key,title,best[1],best[1]+' '+word+' in '+best[0])};
    const proven=(k,x)=>{const o=Object.assign({},T[k]);if(x>(o[now]||0))o[now]=x;return o};
    const inbox={};for(const m of ST.inbox)if(m.title.startsWith('Injury: ')){const s=m.s.split(' ')[0];inbox[s]=(inbox[s]||0)+1}
    const injuries=Object.assign({},T.inj);for(const s in inbox)injuries[s]=Math.max(injuries[s]||0,inbox[s]);
    season('cards','Most cards in a season',proven('cards',playing?clubSS(me,'yc'):0),8,'cards');
    season('outside','Goals from outside the box',proven('out',playing?seasonSpots().L.filter(outBox).length:0),5,'from outside the box');
    season('injuries','Most injuries in a season',injuries,3,'injuries');
    const run=(key,title,ok,n,word,floor)=>{let now_=0,best=0,at=null;for(const l of log){now_=ok(l)?now_+1:0;if(now_>best){best=now_;at=l.s}}
      if(floor&&floor.n>best){best=floor.n;at=floor.s}if(best>=n)got(key,title,best,best+' games in a row '+word+', '+at)};
    if(!keeper_){
      run('scoring','Scoring run',l=>l.g>0,5,'with a goal',me.cst&&me.cst.rec.best);
      run('involved','Scoring or assisting run',l=>l.g>0||l.a>0,8,'with a goal or an assist');
      const deb=me.cst&&me.cst.rec.deb,first=deb&&log[0]&&log[0].s===deb.s&&log[0].o===deb.o?log[0]:null;
      const d=T.debut||(first&&first.g>=3?{s:deb.s,club:deb.t,o:deb.o,g:first.g}:null);
      if(d)got('debut','Hat-trick on debut',d.g,d.g+' goals on your debut for '+d.club+', against '+d.o+', '+d.s);
      const ex=log.find(l=>l.g>0&&senior.some(r=>r.club===l.o&&r.s<l.s));
      if(ex)got('former','Scored against a former club',ex.g,'Against '+ex.o+', '+ex.s);
      const scored=new Set(log.filter(l=>l.g>0).map(l=>l.o));
      const all=LGN.findIndex((_,i)=>{const L=ST.W.clubs.filter(c=>c.lg===i&&c.id!==me.cl);return L.length>1&&L.every(c=>scored.has(c.name))});
      if(all>=0)got('league','Scored against every club',ST.W.clubs.filter(c=>c.lg===all&&c.id!==me.cl).length,LGN[all].n+': every other club');
    }
    const clubs=new Set(senior.map(r=>r.club));if(playing&&my('ap'))clubs.add(cur);
    if(clubs.size>=5)got('clubs','Most clubs played for',clubs.size,[...clubs].join(', '));
    // once earned it stays, though a league changes its clubs and a save forgets old messages
    const kept=me.got=me.got||{};for(const x of out)kept[x.key]=x;
    return Object.values(kept);
  }
  const recordsOut=()=>({records:hidden()});
  // what is worth a screen of its own, each with an id that stays: the first game for his club and for his country, every trophy and every award
  function feats(){
    const me=ST.me,out=[],add=(id,kind,title,detail)=>out.push({id,kind,title,detail});
    if(me.cl>=0&&(me.rows.some(r=>!r.youth&&r.ap)||(me.ss&&clubSS(me,'ap'))))add('debut','debut','Your debut','Your first senior game');
    if(me.caps)add('cap','debut','First cap','You have played for '+me.nat);
    for(const h of me.hon)add('h|'+h.t+'|'+h.s,'trophy',h.t,h.s+' · '+h.c);
    for(const a of me.aw)if(!/: #\d+$/.test(a.t))add('a|'+a.t+'|'+a.s,'award',a.t,a.s);   // a place on a list is not a prize
    for(const x of hidden())add('r|'+x.key,'record',x.title,x.detail);
    return out;
  }
  const live=()=>ST.phase==='play'&&pend()!=='offers',keeper=()=>ST.me.pos==='GK';   // once the offers are in, the season has its row
  // this season's club games, or the U18 ones, in more detail. The game keeps none of it for older seasons
  function detail(u18){
    const me=ST.me,s=k=>(u18?me.ss.yth[k]:clubSS(me,k))||0,min=s('mn'),per=k=>min?(s(k)*90/min).toFixed(2):'–',base=[['Starts',s('st')],['Minutes',min.toLocaleString('en-US')]],pass=['Pass accuracy',s('pa')?Math.round(s('pc')/s('pa')*100)+'%':'–'];
    if(!keeper())return kv([...base,['Goals per 90',per('g')],['Assists per 90',per('a')],['Expected goals (xG)',s('xg').toFixed(1)],['Expected assists (xA)',s('xa').toFixed(1)],['Key passes',s('kp')],pass]);
    // shortcut: goals conceded are the team's in the games he played in, so one after he went off injured counts too. Only the match log has them
    const L=(ST.mineLog||[]).filter(l=>l.rt!=null&&logKind(l)===(u18?'y':'c')),ga=L.length===s('ap')?L.reduce((t,l)=>t+l.ga,0):null,shots=s('sv')+ga;
    return kv([...base,['Saves',s('sv')],['Saves per 90',per('sv')],['Goals conceded',ga===null?'–':ga],['Save percentage',ga!==null&&shots?Math.round(s('sv')/shots*100)+'%':'–'],pass]);
  }
  function seasons(T){
    const me=ST.me,won=s=>T.flatMap(t=>t.won.filter(w=>w.seasons.includes(s)).map(w=>({key:t.key,name:t.name,kind:t.kind,league:w.league})));
    const row=(r,u18,p)=>({trophies:r.rc?[]:won(r.s),stats:ST.phase==='play'&&!r.youth&&me.ss&&r.s===label(ST.season)?detail(u18):null,season:r.s,age:r.age,club:r.club+(u18?' U18':''),clubId:logo(r.club.replace(/ Academy$/,'')),apps:p.ap,goals:p.g,assists:p.a,cleanSheets:keeper()&&r.by?total(r.by[u18?'y':'c'])[4]:null,avg:r.avg?r2(r.avg):null,ovr:r.youth?null:r.ovr,youth:!!(r.youth||u18),loan:!!r.loan,groups:r.by?groupsOf(r.by,u18):null});
    const L=me.rows.map(r=>{const u18=!r.youth&&!r.ap&&!!r.y;return row(r,u18,u18?r.y:r)});
    if(live())L.push(row({s:label(ST.season),age:me.age,club:clubName(),loan:me.parent>=0,avg:avg(my('rs'),my('rn')),ovr:me.ovr,by:me.ss.by},me.role==='youth',{ap:my('ap'),g:my('g'),a:my('a')}));
    else if(ST.phase!=='youth'&&L.length)L[L.length-1].ovr=me.ovr;   // the newest point is his overall today: the summer has already changed it, and the Season screen shows that too
    return L.reverse();
  }
  // every move, newest first. While he is on loan the game notes the club he was lent to as the one he leaves: here it is the one that owns him. Another loan to the same club is not a move
  function moves(){
    let own=null;const L=[];
    for(const m of ST.me.moves){
      const back=m.k==='return',from=back?m.from:own||m.from,stays=m.k==='loan'&&m.from===m.to;own=m.k==='loan'?from:null;
      if(!stays)L.push({season:m.s,from,to:m.to,kind:m.k,fee:m.k!=='transfer'?null:m.fee?fmtM(m.fee,parseInt(m.s,10)-1):'Free'});   // the price of the summer it was made in
    }
    return L.reverse();
  }

  // this season's rivals. Chosen as the season begins; before that has happened (a mid-season promotion, an old save) they are worked out without being kept
  function rivals(){
    const rv=ST.me.rv;if(ST.phase!=='play')return[];
    return(rv&&rv.s===ST.season&&rv.n.length?rv.n:pickRivals(rv&&rv.n)).map(n=>ST.W.pl.find(p=>p&&p.cl>=0&&p.n===n)).filter(Boolean)
      .map(p=>({id:p.id,name:p.n,club:club(p.cl).name,clubId:logo(club(p.cl).name),age:p.age,ovr:p.ovr,apps:p.ap,goals:p.g,assists:p.a}));
  }
  // what he was worth at the end of each season and is now. A season played before this was kept has no point: nothing is made up
  function values(){
    const me=ST.me,L=me.rows.filter(r=>!r.youth&&r.v!=null).map(r=>({season:r.s,v:r.v}));
    if(ST.phase==='play'&&me.role!=='youth'){   // this season's point is always today's value, the one shown everywhere else
      const now={season:label(ST.season),v:worth(me)};
      if(L.length&&L[L.length-1].season===now.season)L[L.length-1]=now;else if(me.cl>=0)L.push(now);
    }
    return L.map(x=>{const y=parseInt(x.season,10);return{season:x.season,amount:Math.round(eraM(x.v,y)*100)/100,text:fmtM(x.v,y)}});
  }

  /* ---------- career stats, from the totals of src/41-career-stats.js ---------- */
  const NATC={Qualifier:'Qualifiers','World Cup qualifier':'Qualifiers','Euro qualifier':'Qualifiers','AFCON qualifier':'Qualifiers','Asian Cup qualifier':'Qualifiers','Gold Cup qualifier':'Qualifiers',Friendly:'Friendlies','International friendly':'Friendlies'},zero=()=>[0,0,0,0,0,0,0,0,0,0],plus=(a,b)=>a.map((x,i)=>x+b[i]),total=o=>Object.values(o).reduce(plus,zero());
  // x is a line. Without the detail (a season from before it was saved) only matches, goals, assists and the rating are known
  const lineOut=(name,x,detail=true)=>{const d=i=>detail?x[i]:null;return{name,apps:x[0],goals:x[2],assists:x[3],cleanSheets:keeper()?d(4):null,minutes:d(5),avg:avg(x[6],x[0]),won:d(7),drawn:d(8),lost:d(9)}};
  const most=(a,b)=>b[1][0]-a[1][0]||(a[0]<b[0]?-1:1),linesOf=(o,sort=most)=>Object.entries(o).sort(sort).map(([k,x])=>lineOut(k,x));
  const regroup=(L,f)=>{const o={};for(const by of L)for(const k in by)sumLine(o,f(k),by[k]);return o},natComp=k=>{const c=k.split('|')[0];return NATC[c]||c};
  // a season's competitions: those of the team he was in, then the country's, then the other team's when he was in both
  const groupsOf=(by,u18)=>[[null,u18?by.y:by.c],[ST.me.nat,regroup([by.n],natComp)],u18?['First team',by.c]:['Youth team, not in the totals',by.y]].map(([name,o])=>({name,rows:linesOf(o)})).filter(g=>g.rows.length);
  function clubStats(){
    const me=ST.me,S=me.cst,L=me.rows.filter(r=>!r.youth).map(r=>({s:r.s,club:r.club,by:r.by,x:r.by?total(r.by.c):[r.ap,0,r.g,r.a,0,0,(r.avg||0)*r.ap,0,0,0]}));
    if(live())L.push({s:label(ST.season),club:clubName(),by:me.ss.by,x:me.ss.by?total(me.ss.by.c):[clubSS(me,'ap'),0,clubSS(me,'g'),clubSS(me,'a'),0,0,clubSS(me,'rs'),0,0,0]});
    const full=L.filter(r=>r.by),bare=L.filter(r=>!r.by&&r.x[0]),since=bare.length?(full[0]||{s:label(ST.season+(live()?1:0))}).s:null;
    const gap=bare.reduce((t,r)=>plus(t,r.x),zero()),all=L.reduce((t,r)=>plus(t,r.x),zero()),known=!since||full.some(r=>r.x[0]),before=since?lineOut('Before '+since,gap,false):null;
    const clubs={},seen={};for(const r of L)if(r.x[0]){sumLine(clubs,r.club,r.x);if(r.by)seen[r.club]=1}
    const best=(a,b)=>(keeper()?b[1][4]-a[1][4]:b[1][2]+b[1][3]-a[1][2]-a[1][3])||most(a,b),part=(key,title,rows,b)=>({key,title,rows,before:b});
    return{keeper:keeper(),since,total:lineOut('Club career',all,known),sections:!all[0]?[]:[
      part('club','By club',Object.entries(clubs).sort(most).map(([k,x])=>lineOut(k,x,!!seen[k])),null),
      part('competition','By competition',linesOf(regroup(full.map(r=>r.by.c),k=>k)),before),
      part('manager','By manager',linesOf(S.mgr),before),
      part('opponent','By opponent',linesOf(S.opp,best),before),
      part('venue','Home and away',['Home','Away','Neutral ground'].filter(k=>S.ha[k]).map(k=>lineOut(k,S.ha[k])),before)],
      records:all[0]?records(since,L):[]};
  }
  function records(since,L){
    const r=ST.me.cst.rec,from=since?'Counted since '+since:null,row=(label,value,...text)=>({label,value:String(value),text:text.filter(Boolean).join(' · ')||null});
    const say=m=>(m.h?m.t+' '+m.gf+'–'+m.ga+' '+m.o:m.o+' '+m.ga+'–'+m.gf+' '+m.t)+' · '+m.c;
    // when the match is from before this was saved, the season totals still tell which season it was
    const first=(name,m,i)=>{const y=L.find(y=>y.x[i]);return m?row(name,m.s,say(m)):y?row(name,y.s,'For '+y.club+'. The match was not saved'):row(name,'None yet')};
    const debut=first('Debut',r.deb,0),stars=row('Player of the match',r.pm,from,r.pmGap&&'Some matches of the first season counted are missing');
    if(keeper())return[debut,stars];
    return[debut,first('First goal',r.goal,2),row('Hat-tricks',r.hat,from),row('Most goals in a match',r.most?r.most.n:0,r.most&&say(r.most),r.most&&r.most.s,from),
      stars];
  }
  function countryStats(){
    const me=ST.me,L=me.rows.filter(r=>r.by).map(r=>({s:r.s,by:r.by}));if(live()&&me.ss.by)L.push({s:label(ST.season),by:me.ss.by});
    const lists=L.map(r=>r.by.n),have=lists.reduce((t,o)=>plus(t,total(o)),zero()),all=[me.caps,0,me.ig,me.ina||0,have[4],have[5],me.natRs||0,have[7],have[8],have[9]],gap=all.map((x,i)=>x-have[i]);
    const since=gap[0]>0?(L[0]||{s:label(ST.season+(live()?1:0))}).s:null,before=since?Object.assign(lineOut('Before '+since,gap,false),{avg:avg(gap[6],(me.natRn||0)-have[0])}):null;
    return{keeper:keeper(),since,total:Object.assign(lineOut(me.nat,all,!since||have[0]>0),{avg:avg(me.natRs||0,me.natRn)}),sections:!all[0]?[]:[
      {key:'competition',title:'By competition',rows:linesOf(regroup(lists,natComp)),before},
      {key:'year',title:'By year',rows:linesOf(regroup(lists,k=>k.split('|')[1]),(a,b)=>b[0]-a[0]),before}],records:[]};
  }
  const stats=o=>o.of==='country'?countryStats():clubStats();
  // his playing style, or null until the coaches work it out (a career started with a random style)
  const style=me=>me.archHidden?null:Object.keys(ARX[me.pos]).find(n=>ARX[me.pos][n]===archOf(me))||null;
  // the ages at which each side of his game is within 1% of its best. These depend on his style and personal timing, never on how good he can get
  const peaks=me=>{const w=peakWindows(me);return[['ph','Physical'],['st','Output'],['te','Technical'],['iq','Football IQ']].map(([key,label])=>({key,label,from:w[key][0],to:w[key][1]}))};
  /* ---------- records and milestones to chase ---------- */
  // Real records as they stood on 1 August: [from season, goals, holder]. After 2026 the last one stands.
  // From Wikipedia's scorer lists and national team pages (read December 2026). Countries' totals are counted from the dated goal lists. A country whose history was not confirmed is left out,
  // and one whose holder is only known to stand since he stopped playing starts from that season
  const RECORDS={
    ucl:[[2013,71,'Raúl'],[2015,77,'Messi and Ronaldo'],[2016,93,'Cristiano Ronaldo'],[2017,105,'Cristiano Ronaldo'],[2018,120,'Cristiano Ronaldo'],[2019,126,'Cristiano Ronaldo'],[2020,130,'Cristiano Ronaldo'],[2021,134,'Cristiano Ronaldo'],[2022,140,'Cristiano Ronaldo']],
    uclSeason:[[2013,14,'Lionel Messi'],[2014,17,'Cristiano Ronaldo']],
    'Premier League':[[2013,260,'Alan Shearer']],'La Liga':[[2013,251,'Telmo Zarra'],[2015,286,'Lionel Messi'],[2016,312,'Lionel Messi'],[2017,349,'Lionel Messi'],[2018,383,'Lionel Messi'],[2019,419,'Lionel Messi'],[2020,444,'Lionel Messi'],[2021,474,'Lionel Messi']],
    'Serie A':[[2013,274,'Silvio Piola']],
    'Bundesliga':[[2013,365,'Gerd Müller']],'Ligue 1':[[2013,299,'Delio Onnis']],
    'Premier League season':[[2013,34,'Andy Cole and Alan Shearer'],[2023,36,'Erling Haaland']],'La Liga season':[[2013,50,'Lionel Messi']],
    'Bundesliga season':[[2013,40,'Gerd Müller'],[2021,41,'Robert Lewandowski']],'Serie A season':[[2013,35,'Gunnar Nordahl'],[2016,36,'Gonzalo Higuaín and Ciro Immobile']],'Ligue 1 season':[[2013,44,'Josip Skoblar']],
    England:[[2013,49,'Bobby Charlton'],[2016,53,'Wayne Rooney'],[2023,58,'Harry Kane'],[2024,66,'Harry Kane'],[2025,73,'Harry Kane'],[2026,85,'Harry Kane']],
    Brazil:[[2013,77,'Pelé'],[2024,79,'Neymar'],[2026,80,'Neymar']],Italy:[[2013,35,'Gigi Riva']],Croatia:[[2013,45,'Davor Šuker']],Scotland:[[2013,30,'Kenny Dalglish and Denis Law']],
    Germany:[[2015,71,'Miroslav Klose']],Spain:[[2018,59,'David Villa']],Uruguay:[[2025,69,'Luis Suárez']],
    France:[[2013,51,'Thierry Henry'],[2023,54,'Olivier Giroud'],[2024,57,'Olivier Giroud'],[2026,66,'Kylian Mbappé']],
    Portugal:[[2013,47,'Pauleta'],[2014,50,'Cristiano Ronaldo'],[2015,55,'Cristiano Ronaldo'],[2016,61,'Cristiano Ronaldo'],[2017,75,'Cristiano Ronaldo'],[2018,85,'Cristiano Ronaldo'],[2019,88,'Cristiano Ronaldo'],[2020,99,'Cristiano Ronaldo'],[2021,109,'Cristiano Ronaldo'],[2022,117,'Cristiano Ronaldo'],[2023,123,'Cristiano Ronaldo'],[2024,130,'Cristiano Ronaldo'],[2025,138,'Cristiano Ronaldo'],[2026,146,'Cristiano Ronaldo']],
    // Argentina's FA counts 54 for Batistuta (FIFA 56, with two against an under-21 side), and Messi passed him with 55
    Argentina:[[2013,54,'Gabriel Batistuta'],[2016,55,'Lionel Messi'],[2017,58,'Lionel Messi'],[2018,65,'Lionel Messi'],[2019,68,'Lionel Messi'],[2020,70,'Lionel Messi'],[2021,76,'Lionel Messi'],[2022,86,'Lionel Messi'],[2023,103,'Lionel Messi'],[2024,109,'Lionel Messi'],[2025,112,'Lionel Messi'],[2026,125,'Lionel Messi']],
    Netherlands:[[2013,40,'Patrick Kluivert'],[2014,47,'Robin van Persie'],[2015,49,'Robin van Persie'],[2016,50,'Robin van Persie'],[2026,55,'Memphis Depay']],
    Belgium:[[2013,30,'Paul Van Himst and Bernard Voorhoof'],[2018,40,'Romelu Lukaku'],[2019,48,'Romelu Lukaku'],[2020,52,'Romelu Lukaku'],[2021,64,'Romelu Lukaku'],[2022,68,'Romelu Lukaku'],[2023,75,'Romelu Lukaku'],[2024,85,'Romelu Lukaku'],[2025,89,'Romelu Lukaku'],[2026,93,'Romelu Lukaku']],
    Poland:[[2013,48,'Włodzimierz Lubański'],[2018,55,'Robert Lewandowski'],[2019,57,'Robert Lewandowski'],[2020,61,'Robert Lewandowski'],[2021,69,'Robert Lewandowski'],[2022,76,'Robert Lewandowski'],[2023,79,'Robert Lewandowski'],[2024,83,'Robert Lewandowski'],[2025,85,'Robert Lewandowski'],[2026,89,'Robert Lewandowski']]
  };
  // Real club records at the start of a season: [from season, figure, holder], an age as [years, days]. null: not confirmed from then on.
  // From each club's records page on Wikipedia (read December 2026), all competitions; only what the page itself establishes
  const CLUB_RECORDS={
    'Arsenal':{goals:[[2013,228,'Thierry Henry']],apps:[[2013,722,'David O’Leary']],season:[[2013,44,'Ted Drake']],young:[[2026,[16,73],'Max Dowman']],old:[[2013,[39,352],'Jock Rutherford']]},
    'Chelsea':{goals:[[2014,211,'Frank Lampard']],apps:[[2013,795,'Ron Harris']],season:[[2013,43,'Jimmy Greaves']],young:[[2013,[16,138],'Ian Hamilton']],old:[[2024,[39,198],'Thiago Silva']]},
    'Liverpool':{goals:[[2013,346,'Ian Rush']],apps:[[2013,857,'Ian Callaghan']],season:[[2013,47,'Ian Rush']],young:[[2025,[16,361],'Rio Ngumoha']],old:[[2013,[38,55],'Billy Liddell']]},
    'Manchester City':{goals:[[2021,260,'Sergio Agüero']],apps:[[2013,680,'Alan Oakes']],season:[[2023,52,'Erling Haaland']],young:[[2013,[17,8],'Rony Lopes']]},
    'Manchester United':{goals:[[2013,249,'Bobby Charlton'],[2017,null],[2018,253,'Wayne Rooney']],apps:[[2014,963,'Ryan Giggs']],assists:[[2014,270,'Ryan Giggs']],season:[[2013,46,'Denis Law']]},
    'Tottenham':{goals:[[2024,280,'Harry Kane']],season:[[2013,49,'Clive Allen']],young:[[2021,[16,163],'Alfie Devine']]},
    'Real Madrid':{goals:[[2013,323,'Raúl'],[2016,364,'Cristiano Ronaldo'],[2017,406,'Cristiano Ronaldo'],[2018,450,'Cristiano Ronaldo']],apps:[[2013,741,'Raúl']],season:[[2013,60,'Cristiano Ronaldo'],[2015,61,'Cristiano Ronaldo']],young:[[2013,[17,114],'Alberto Rivera']],old:[[2025,[39,167],'Luka Modrić']]},
    'Barcelona':{goals:[[2013,313,'Lionel Messi'],[2014,354,'Lionel Messi'],[2015,412,'Lionel Messi'],[2016,453,'Lionel Messi'],[2017,507,'Lionel Messi'],[2018,552,'Lionel Messi'],[2019,603,'Lionel Messi'],[2020,634,'Lionel Messi'],[2021,672,'Lionel Messi']],
      apps:[[2015,767,'Xavi'],[2021,778,'Lionel Messi']],assists:[[2021,292,'Lionel Messi']],season:[[2013,73,'Lionel Messi']]},
    'Bayern München':{goals:[[2013,565,'Gerd Müller']],apps:[[2013,709,'Sepp Maier'],[2025,756,'Thomas Müller']],season:[[2013,66,'Gerd Müller']]},
    'AC Milan':{apps:[[2013,902,'Paolo Maldini']]},
    'Inter':{goals:[[2013,284,'Giuseppe Meazza']],apps:[[2014,858,'Javier Zanetti']]}
  };
  // the records of each club I have played for: the real one where it is known and still stands, else the best in this save
  function clubRecords(){
    const me=ST.me,now=label(ST.season),rows=me.rows.filter(r=>!r.youth&&r.ap),cur=me.cl>=0&&me.role!=='youth'?club(me.cl).name:null;
    const names=[...new Set([...rows.map(r=>r.club),...(cur?[cur]:[])])].reverse(),past=ST.season>2026?', as in 2026':'';
    const real=(n,k)=>{const r=((CLUB_RECORDS[n]||{})[k]||[]).filter(x=>x[0]<=ST.season).pop();return r&&r[1]!=null?r:null};
    return{clubs:names.map(n=>{
      const K=(me.crec||{})[n],C=K?JSON.parse(JSON.stringify(K)):{p:{}},mine=rows.filter(r=>r.club===n).map(r=>({n:me.name,age:r.age,ap:r.ap,g:r.g,a:r.a,s:r.s}));
      if(n===cur&&C.last!==now){
        addClub(C,squadOf(me.cl),now);
        if(my('ap'))mine.push({n:me.name,age:me.age,ap:my('ap'),g:my('g'),a:my('a'),s:now});
      }
      for(const m of mine)addClub(C,[m],m.s);
      const who=x=>x===me.name?'You':x,own=i=>mine.reduce((t,m)=>t+[m.ap,m.g,m.a][i],0),row=(label,value,text)=>({label,value,text});
      const count=(label,key,best,you)=>{
        const r=real(n,key);
        if(r&&!(best&&best[0]>r[1]))return row(label,String(r[1]),r[2]+' · real record'+past+(you?' · you: '+you:''));
        return best&&best[0]?row(label,String(best[0]),who(best[1])+(r?' · past '+r[2]+'’s '+r[1]+', in your save':' · best in your save')):row(label,'–','None yet');
      };
      const leader=i=>Object.entries(C.p).map(([name,x])=>[x[i],name]).sort((a,b)=>b[0]-a[0])[0];
      // only whole years are kept in a save, so a real age is only beaten by a clear year
      const age=(label,key,best,beats)=>{
        const r=real(n,key);
        if(r&&!(best&&beats(best[0],r[1][0])))return row(label,r[1][0]+'y '+r[1][1]+'d',r[2]+' · real record'+past);
        return best?row(label,String(best[0]),who(best[1])+' · '+best[2]+(r?' · past '+r[2]+', in your save':' · in your save')):row(label,'–','None yet');
      };
      return{name:n,note:K?'Team-mates counted from '+K.from:null,rows:[
        count('Goals','goals',leader(1),own(1)),count('Appearances','apps',leader(0),own(0)),count('Assists','assists',leader(2),own(2)),
        count('Most goals in a season','season',C.top,Math.max(0,...mine.map(m=>m.g))),
        age('Youngest scorer','young',C.young,(a,b)=>a<b),age('Oldest scorer','old',C.old,(a,b)=>a>b)]};
    })};
  }
  const recordAt=(key,season)=>(RECORDS[key]||[]).filter(r=>r[0]<=season).pop()||null;
  const MARKS={apps:[1,50,100,200,300,400,500,600,700,800],goals:[1,10,25,50,100,150,200,250,300,400,500,600],assists:[1,10,25,50,100,150,200,300],caps:[1,10,25,50,75,100,150,200],sheets:[1,10,25,50,100,150,200,300]};
  function chase(tot){
    const me=ST.me,out=[],on=live(),lists=me.rows.map(r=>r.by).filter(Boolean);
    if(on&&me.ss.by)lists.push(me.ss.by);   // once the offers are in the season has its row, and a loaded save holds that row apart from me.ss
    const goals=(comp,ls=lists)=>ls.reduce((t,b)=>t+(b.c[comp]?b.c[comp][2]:0),0),now=on&&me.ss.by?[me.ss.by]:[];
    const record=(key,title,mine)=>{const r=recordAt(key,ST.season);if(!r)return;const[,n,who]=r,past=ST.season>2026?' in 2026':'';
      out.push({title,broken:mine>n,detail:mine>n?'Yours: you passed '+who+', '+n:mine===n?'Level with '+who:who+', '+n+past,mine,target:n})};
    if(!keeper()){
      const lg=me.cl>=0?LGN[club(me.cl).lg].n:null;
      if(lg){record(lg,lg+' all-time goals',goals(lg));if(on)record(lg+' season',lg+' goals in a season',goals(lg,now))}
      if(goals('Champions League')){record('ucl','Champions League all-time goals',goals('Champions League'));if(on)record('uclSeason','Champions League goals in a season',goals('Champions League',now))}
      if(me.caps)record(me.nat,me.nat+' all-time goals',me.ig);
    }
    const mark=(kind,mine,word)=>{const n=MARKS[kind].find(x=>x>mine);if(n)out.push({broken:false,title:n===1?'First '+word[0]:n+' '+word[1],detail:(n-mine)+' to go',mine,target:n})};
    mark('apps',tot.apps,['club appearance','club appearances']);
    if(keeper())mark('sheets',tot.cleanSheets||0,['clean sheet','clean sheets']);
    else{mark('goals',tot.goals,['club goal','club goals']);mark('assists',tot.assists,['club assist','club assists'])}
    mark('caps',me.caps,['cap for '+me.nat,'caps for '+me.nat]);
    return out;
  }
  function career(){
    const me=ST.me,T=trophies(),rows=seasons(T),cs=clubStats(),ns=countryStats(),A=me.gd||me.attr,ages=[];for(let a=16;a<=40;a++)ages.push([a,fOf(me,a)*archAge(me,a)]);const top=Math.max(...ages.map(x=>x[1]));
    // the seasons count from the U18 team on: before that he has no rating
    return{when:ST.phase==='play'?label(ST.season)+' · Season '+rows.filter(r=>r.ovr!==null).length:when(),name:me.name,position:pname(me),injured:ST.phase==='play'&&me.inj>0?'Injured, '+plural(me.inj,'matchday')+' out':null,about:[pname(me),style(me),'Age '+me.age].filter(Boolean).join(' · '),
      ovr:me.ovr,peak:me.peak,style:style(me),value:fmtM(worth(me)),peaks:peaks(me),   // peak is the best rating so far
      attributes:groups().map(([k,l])=>({key:k,label:KL[k],value:A[k],parts:l.map(j=>({key:j,label:SL[j],value:me.sub[j]}))})),
      curve:ages.map(([age,x])=>({age,ability:Math.round(x/top*100)})),   // per cent of his own best, so it does not give away his hidden potential
      contract:{until:me.ct?me.ct.exp:null,wage:me.ct?me.ct.w:null,free:pend()==='offers'&&!!me.ct&&me.ct.exp<=ST.season+1},moves:moves(),values:values(),rivals:rivals(),   // free: the contract has run out this summer
      trophies:T,feats:hidden().length,keeper:keeper(),chase:chase(cs.total),club:Object.assign({since:cs.since},cs.total),country:{name:me.nat,badge:logo(me.nat),caps:me.caps,goals:me.ig,assists:me.ina||0,cleanSheets:ns.total.cleanSheets,avg:ns.total.avg,since:ns.since,
        status:ST.phase!=='play'?null:me.nr==='starter'?'First choice':me.nr==='squad'?'In the squad':me.age<16?'Not eligible yet':'Not selected'},seasons:rows};
  }

  /* ---------- search, and the pages behind it ---------- */
  const active=()=>ST.me.cl>=0&&ST.phase!=='retired';
  const kv=a=>a.map(([label,v])=>({label,value:String(v)}));
  const clubOut=(c,text)=>({id:c.id,name:c.name,clubId:logo(c.name),text});
  const place1=(i,t)=>played(t)?ordE(i+1)+' · '+plural(t.p,'point'):'Pre-season';   // "3rd · 25 points"
  function search(o){
    const q=norm0(o.q==null?'':o.q).trim(),me=ST.me;if(!q)return{players:[],clubs:[]};
    const hit=n=>norm0(n).includes(q),L=ST.W.pl.filter(p=>p&&p.cl>=0&&hit(p.n)).map(p=>({id:p.id,p,name:p.n,cl:p.cl}));
    if(active()&&hit(me.name))L.push({id:null,p:me,name:me.name,cl:me.cl,me:1});
    return{players:L.sort((a,b)=>b.p.ovr-a.p.ovr).slice(0,20).map(x=>{const c=club(x.cl).name,pos=plab(x.p);return{id:x.id,name:x.name,pos,job:pname(x.p),age:x.p.age,club:c,clubId:logo(c),ovr:x.p.ovr,text:pos+' · '+c+' · Age '+x.p.age,me:!!x.me}}),
      clubs:ST.W.clubs.concat(xClubs()).filter(c=>hit(c.name)).sort((a,b)=>b.base-a.base).slice(0,20).map(c=>Object.assign(clubOut(c,LGN[c.lg].n+(isX(c.id)?'':' · '+plural(c.t.p,'point'))),{league:LGN[c.lg].n,pts:c.t.p}))};
  }
  function browse(){
    const say=n=>{const L=[...new Set(LGN.filter(l=>l.country===n).sort((a,b)=>a.tier-b.tier).map(l=>l.n.replace(/ G\d$/,'')))];return L.length>3?L[0]+' down to '+L[L.length-1]:L.join(', ')};
    return{summary:ST.W.clubs.length+' clubs across '+LGN.length+' divisions',countries:CO.map(n=>({key:n,name:n,text:say(n)})),
      europe:ST.eu?euKeys().map(k=>({key:k,name:EUN[k],text:euStage(k)})):[]};
  }
  // the clubs of a country, a division at a time, or of a European competition, in the order of the table
  function place({key}){
    const row=(c,i,t)=>Object.assign(clubOut(c,place1(i,t)),{me:c.id===ST.me.cl});
    if(CO.includes(key))return{name:key,groups:LGN.map((l,lg)=>({l,lg})).filter(x=>x.l.country===key).sort((a,b)=>a.l.tier-b.l.tier).map(({l,lg})=>({name:l.n,clubs:table(lg).map((c,i)=>row(c,i,c.t))}))};
    const e=ST.eu&&Object.keys(EUN).includes(key)?ST.eu[key]:null;
    return e?{name:EUN[key],groups:(e.grp?euGroups(key):[e.rank||euRank(key)]).map((L,g)=>({name:e.grp?'Group '+String.fromCharCode(65+g):null,clubs:L.map((id,i)=>row(club(id),i,e.lp.tab[id]))}))}:null;
  }
  // without an id it is me. name guards an open page: the engine gives the number of a player who stops to a new one
  function player(o){
    const self=o.id==null,me=ST.me,p=self?me:ST.W.pl[+o.id];if(!p||p.cl<0)return null;   // once I retire I am still in that season's lists
    const name=self?me.name:p.n;if(o.name!=null&&o.name!==name)return null;
    const c=club(p.cl),gk=p.pos==='GK',k=x=>self?my(x):p[x]||0,mean=avg(k('rs'),k(self?'rn':'ap'));
    // attributes and value lean on the hidden potential for the young: without it (null), or with his rating in its place, they do not
    const a=self?{gd:me.gd||me.attr,arch:style(me)||'Not known yet',ht:me.ht}:attrsFor(Object.assign({},p,{pa:null})),A=a.gd||a.A;
    return{id:self?null:p.id,name,me:self,summary:pname(p)+' · Age '+p.age+' · '+p.nat,club:clubOut(c,LGN[c.lg].n),
      stats:isX(p.cl)?kv([['Goals in Europe',p.eg]]):kv([['Apps',k('ap')]].concat(gk?[['Clean sheets',k('cs')]]:[['Goals',k('g')],['Assists',k('a')]],[['Rating',mean?mean.toFixed(2):'–']])),more:isX(p.cl)?[]:kv([['Starts',k('st')],['Minutes',Math.round(k('mn'))]]),
      facts:kv([['Overall',p.ovr],['Market value',fmtM(self?worth(me):valueFor(p.ovr,p.age,p.ovr,c))],['Playing style',a.arch],['Height',a.ht+' cm']]),
      attributes:kv((gk?GKK:OUTK).map(x=>[KL[x],Math.round(A[x])]))};
  }
  // league matches only: the engine keeps no other results for clubs that are not mine
  function clubView(o){
    const c=o.id==null?null:club(+o.id);if(!c)return null;
    const man=(p,self)=>({id:self?null:p.id,name:self?p.name:p.n,pos:plab(p),job:pname(p),ovr:p.ovr,text:'Age '+p.age,me:self}),men=()=>c.sq.map(id=>man(ST.W.pl[id],false));
    if(isX(c.id)){   // a club from another country: only its European games are played, so those are its record
      const k=euKeys().find(k=>ST.eu[k].teams.includes(c.id)),t=k?ST.eu[k].lp.tab[c.id]:c.t;
      return{id:c.id,name:c.name,clubId:logo(c.name),summary:LGN[c.lg].n+' · '+(k?EUN[k]:'Not in Europe this season'),me:false,stats:kv([['Won',t.w],['Drawn',t.d],['Lost',t.l],['Points',t.p]]),facts:kv([['Manager',mgr(c)],['Ground',c.gd||'–']]),next:[],results:[],squad:men().sort((a,b)=>b.ovr-a.ovr)};
    }
    const me=ST.me,t=c.t,own=c.id===me.cl&&active(),res=(ST.res&&ST.res[c.lg])||{},fx=fixtures(c.lg),done=Object.keys(res).length,find=(L,w)=>L.find(x=>x[0]===c.id||x[1]===c.id);
    const line=(m,w)=>{const home=m[0]===c.id;return Object.assign(clubOut(club(home?m[1]:m[0]),(home?'Home':'Away')+' · Matchday '+w),{home})},next=[],results=[];
    for(let w=done+1;w<=LGN[c.lg].md&&next.length<3;w++)next.push(line(find(fx[w-1],w),w));
    for(let w=done;w>0&&results.length<5;w--){const m=find(res[w],w),l=line(m,w),gf=l.home?m[2]:m[3],ga=l.home?m[3]:m[2];results.push(Object.assign(l,{gf,ga,result:wdl(gf,ga)}))}
    return{id:c.id,name:c.name,clubId:logo(c.name),summary:LGN[c.lg].n+' · '+place1(posOf(c)-1,t),me:own,
      stats:kv([['Won',t.w],['Drawn',t.d],['Lost',t.l],['Points',t.p]]),facts:kv([['Manager',mgr(c)],['Ground',c.gd||'–'],['Board expects',boardGoal(c).t],...(played(t)?[['Last 5',[...lastFive(c.f,played(t))].join(' ')]]:[])]),next,results,
      squad:men().concat(own&&inSquad()?[man(me,true)]:[]).sort((a,b)=>b.ovr-a.ovr)};
  }

  /* ---------- whatever is waiting for a choice ---------- */
  function training(){const me=ST.me;return{focus:me.focus||null,options:groups().flatMap(([g,l])=>(l.length?l:[g]).map(k=>({key:k,group:KL[g],title:fLabel(k),value:l.length?me.sub[k]:gval(me,k),text:fDir(k)})))}}
  const statList=a=>a.map(([label,v])=>({label,value:String(v)}));
  // what is behind an offer: the wage against his own, his place among what the club pays, and the money for a transfer
  function offerMore(o){
    const me=ST.me,I=offerInfo(o),own=me.ct?me.ct.w:null,by=own?r2(o.w-own):0,out=[];
    if(own&&!o.cur)out.push(['Change in wage',by?(by>0?'+':'−')+'€'+Math.round(Math.abs(by)*10)/10+'k a week ('+(by>0?'+':'−')+Math.abs(Math.round((o.w/own-1)*100))+'%)':'None']);
    out.push(['Rank among their earners',ordE(I.rank)+' of '+I.of]);
    if(o.bids)out.push(['Bids so far',o.bids.slice(0,o.bi+1).map(fmtM).join(', ')+(o.maxed||o.bi>=o.bids.length-1?' (their limit)':'')]);
    if(o.k==='transfer')out.push(['They can spend','About '+fmtM(clubMeans(club(o.c)))]);
    return kv(out);
  }
  function offerOut(o,index){
    const me=ST.me,base={index,kind:o.k};
    if(o.k==='retire')return Object.assign(base,{title:'Retire from football',text:'Hang up your boots at '+me.age+'.',club:null,clubId:null,league:null,role:null,wage:null,years:null,fee:null,more:[],canAccept:true,canReject:false,canCounter:false,canPush:false,canAsk:false});
    const c=club(o.c),move=o.k==='transfer',talk=ST.bud>=1,ok=!o.sell||o.sell==='ok'||!move&&!o.ext,from=club(me.parent>=0?me.parent:me.cl).name;
    const title=(o.ext?'Another loan season at ':o.k==='loan'?'Loan to ':move?(o.free?'Free transfer to ':'Transfer to '):o.k==='return'?'Return to ':o.k==='keep'?'Stay on your deal at ':'New contract at ')+c.name;
    let text=ROLEN[o.role]+' · €'+o.w+'k a week · '+plural(o.y,'year')+(o.cur?' left':'')+'.';
    const head=text.length;
    if(move&&o.free)text+=' Your contract has run out, so there is no fee.';
    else if(move)text+=' Bid: '+fmtM(o.fee)+'. '+(ok?from+' have agreed to sell you':o.sell==='ask'?from+' are reluctant to sell':from+' say you are not for sale')+': '+sellWhy(o,worth(me))+'.';
    else if(o.k==='keep'&&o.y===1)text+=' Next summer you can leave for free.';
    if(o.k==='loan'||o.k==='return'){const L=loanOutlook(o.c);text+=' Likely: about '+L.starts+' league starts of '+L.games+', '+L.mins+' minutes.'}
    if(o.ext&&!ok)text+=o.asked?' The extension was turned down.':' '+from+' and '+c.name+' must both agree.';
    // a free agent can run out of offers, and the career could not go on: the last one he can take cannot be turned down or put at risk
    const spare=ST.pend.opts.some(x=>x!==o&&!x.rej&&(!x.sell||x.sell==='ok'||x.k!=='transfer'&&!x.ext));
    // the part of the text that the card's columns do not already say, and why Accept is not there
    const stance=text.slice(head).replace(/^ Bid: [^ ]+\./,'').trim()||null,blocked=ok?null:o.ext?'Not agreed. Ask to extend'+(talk?'.':' once you have a decision left.'):'Not yet: '+from+' must agree to sell. Push the bid or ask to leave'+(talk?'.':', once you have a decision left.');
    return Object.assign(base,{title,text,stance,blocked,club:c.name,clubId:logo(c.name),league:LGN[c.lg].n,role:ROLEN[o.role],wage:o.w,years:o.y,fee:o.fee?fmtM(o.fee):null,more:offerMore(o),
      canAccept:ok,canReject:(move||o.k==='loan')&&spare,canCounter:talk&&!o.cnt&&!o.cur&&(!move||spare),canPush:!!(talk&&move&&spare&&o.bids&&!o.maxed&&o.bi<o.bids.length-1),canAsk:talk&&(move||!!o.ext)&&!ok&&!o.asked});
  }
  // the season that has just ended, set against the one before, and what the rest of football did in it
  function recap(p){
    const me=ST.me,r=p.row,at=me.rows.map(x=>x.s).lastIndexOf(p.s),all=me.rows.slice(0,Math.max(0,at)).filter(x=>!x.youth),before=all.filter(x=>x.s!==p.s),prev=before[before.length-1],y=parseInt(p.s,10);
    const u18=!r.ap&&r.y,g=u18?r.y:r,line=(x,k)=>x&&x.by&&x.by.c?Object.values(x.by.c).reduce((a,l)=>a+l[k],0):null;
    const tile=(label,now,was,rating=null)=>{const d=was==null||now==null?null:Math.round((now-was)*100)/100;return{label,value:now==null?'–':rating!=null?now.toFixed(2):String(now),change:d==null?null:d===0?'Same':(d>0?'+':'−')+(rating!=null?Math.abs(d).toFixed(2):Math.abs(d)),up:!d?null:d>0,rating}};
    const tiles=u18?[tile('Apps',g.ap),tile('Goals',g.g),tile('Assists',g.a),tile('Average rating',r.avg||null,null,r.avg||null)]
      :[tile('Apps',r.ap,prev&&prev.ap),tile('Starts',line(r,1),line(prev,1)),tile('Minutes',line(r,5),line(prev,5)),tile('Goals',r.g,prev&&prev.g),tile('Assists',r.a,prev&&prev.a),tile('Average rating',r.avg||null,prev&&prev.avg||null,r.avg||null)];
    const headline=p.rank===1?'The best in the world':p.hon.length?'Champions: '+p.hon[0]:!g.ap?'A season on the sidelines':u18?'A year in the U18s':r.avg>=7.4?'A season to remember':g.g>=20?g.g+' goals':r.avg>=6.9?'A strong season':'A season of work';
    const table_=!u18&&me.cl>=0?table(club(me.cl).lg):null,pos=table_?table_.findIndex(c=>c.id===me.cl)+1:0,standing=[];
    if(pos)standing.push({label:LGN[club(me.cl).lg].n,value:ordE(pos)});
    standing.push({label:'Overall',value:prev&&prev.ovr&&prev.ovr!==r.ovr?prev.ovr+' → '+r.ovr:String(r.ovr)});
    if(r.v!=null)standing.push({label:'Market value',value:prev&&prev.v!=null?fmtM(prev.v,y-1)+' → '+fmtM(r.v,y):fmtM(r.v,y)});
    const milestones=[],passed=(k,marks,one,many)=>{const was=all.reduce((a,x)=>a+x[k],0),now=was+(u18?0:r[k]);for(const m of marks)if(was<m&&now>=m)milestones.push(m===1?one:m+' '+many)};
    passed('ap',[1,50,100,200,300,400,500,600],'First senior game','senior games');passed('g',[1,50,100,200,300,400,500],'First senior goal','senior goals');passed('a',[50,100,200,300],null,'senior assists');
    const young=(ST.won||[]).filter(w=>(w.k==='gboy'||w.k==='kopa')&&w.s===p.s).map(w=>({name:w.t,winner:w.n,club:w.c,clubId:logo(w.c),mine:w.r==null?null:w.r?'You: finished '+ordE(w.r):'You: not shortlisted'}));
    const mg=u18||!me.ss?0:me.ss.lg.g,my=me.cl>=0?club(me.cl).lg:-1;
    const scorers=p.H.boots.slice(0,NTOP).map((b,lg)=>({league:LGN[lg].n,name:b.n,goals:b.g,mine:lg===my&&mg?'You: '+plural(mg,'goal'):null}));
    return{headline,tiles,standing,milestones,young,scorers,vote:p.rank?'You: finished '+ordE(p.rank):'You: not shortlisted'};
  }
  function pending(){
    const p=ST.pend,me=ST.me,type=pend();if(!type)return null;
    if(type==='academy')return{type,title:'Academy placement',text:plural(p.opts.length,'club')+' want you in their academy. Pick one to join at 12.',selected:p.sel||0,
      options:p.opts.map((id,index)=>{const c=club(id);return{index,title:c.name+' Academy',text:LGN[c.lg].n+' · Senior path: '+(c.base>=80?'competitive':'faster'),club:c.name,clubId:logo(c.name)}})};
    if(type==='training')return Object.assign({type,title:label(ST.season)+' season',text:clubName()+' · '+ROLEN[me.role]+'. Choose what to work on.'},training());
    const r=p.row,u18=!r.ap&&r.y,g=u18?r.y:r,n=p.rein,agent=ST.inbox.find(m=>m.t==='agent'&&m.s.startsWith(p.s));
    return{type,title:p.s+' season review',text:p.rank?"You finished "+ordE(p.rank)+" in the "+(p.bdoName||"Ballon d'Or")+'. Choose what happens next.':'The season is over. Choose what happens next.',
      stats:statList([['Apps',g.ap],['Goals',g.g],['Assists',g.a],['Rating',r.avg?r.avg.toFixed(2):'–']]),honours:p.hon.slice(),awards:p.aw.slice(),
      recap:recap(p),champions:LGN.slice(0,NTOP).map((l,i)=>({name:l.n,club:p.H.champs[i]})).concat([{name:'Champions League',club:p.H.ucl},{name:'Europa League',club:p.H.uel}]).concat(p.H.uecl?[{name:'Conference League',club:p.H.uecl}]:[]).map(x=>Object.assign(x,{clubId:logo(x.club)})),
      ballonDorName:p.bdoName||"Ballon d'Or",ballonDor:p.bdo.map(x=>({name:x.n,club:x.c,me:!!x.me})),decisionsLeft:ST.bud,canAdvise:ST.bud>=1,agent:agent?agent.body:null,
      reinvention:n?{title:n.title,text:n.body,options:n.opts.map((o,index)=>({index,title:o.arch+' ('+plab({pos:o.pos,sd:me.sd})+')',text:'Overall now '+o.ovr+', about '+o.p3+' in three years (about '+n.stay+' if you stay as you are). '+o.why}))}:null,
      options:p.opts.map((o,i)=>o.rej?null:offerOut(o,i)).filter(Boolean)};
  }

  const about=()=>({text:CREDITS});
  // the past winners of one competition or prize, or without a name the list of those there are
  function winnersView(o){
    const names=LGN.filter(l=>!l.eu).map(l=>l.n).concat(['Champions League','Europa League','Conference League'],Object.values(CUPS).map(c=>c.n),AWARD_NAMES);
    if(o.name==null)return{names:names.concat(LGN.filter(l=>!l.eu&&l.tier===1).map(l=>l.n+' top scorer')),rows:[],cup:null};
    const name=ownName(String(o.name)),k=cupByName(name),award=AWARD_NAMES.includes(name);
    // title is the name the prize had that year, where it was another one
    return{names:[],rows:pastWinners(name).map(r=>{const c=award?r.club:r.winner,y=parseInt(r.season,10);return Object.assign(r,{clubId:c?logo(c):null,title:name==="Ballon d'Or"&&y>=2010&&y<=2015?"FIFA Ballon d'Or":null})}),
      cup:k&&ST.cups&&ST.cups[k]?cupCard(k):null};
  }
  // what he trains and which attributes moved: over the last month (the snapshot four weeks back) and since August
  function progress(){
    const me=ST&&ST.me;if(!me||ST.phase!=='play'||!me.attr)return null;
    const now=trainVals(me),gk=me.pos==='GK'||!me.sub,name=k=>gk?KL[k]:SL[k];
    const rows=was=>Object.keys(now).filter(k=>was[k]!=null&&was[k]!==now[k]).map(k=>({label:name(k),from:was[k],to:now[k],change:now[k]-was[k]})).sort((a,b)=>Math.abs(b.change)-Math.abs(a.change));
    const t=me.trk||[],back=t.length>4?t[t.length-5]:t[0],start=gk?me.a0:me.s0;
    const note=me.inj>0?'You are injured: training only moves on with minutes played.':me.skillHit===ST.season?'An injury this season has set some attributes back.':null;
    return{focus:me.focus?fLabel(me.focus):null,
      month:back?{rows:rows(back.v),note:t.length>4?null:back.w?'Tracked since matchday '+back.w+'.':null}:{rows:[],note:'Tracking starts now.'},
      season:{rows:start?rows(start):[],note:start?null:'Tracking starts now.'},note};
  }
  // every match, newest season first, and the record against each senior club
  function matches(){
    const me=ST.me,kept=new Set((ST.hist||[]).map(matchKey)),S=[],C=new Map(),H=me.log||[];
    for(let i=H.length-1;i>=0;i--){
      const[y,c,o,gf,ga,h,rating,goals,assists,minutes,key,nt]=H[i],nat=c.startsWith(me.nat+' · ')||TOURRE.test(c),senior=!nat&&!/ U(18|21)$/.test(o),season=label(y),result=wdl(gf,ga);
      if(!S.length||S[S.length-1].season!==season)S.push({season,matches:[]});
      S[S.length-1].matches.push({opp:o,oppId:logo(o),comp:comp(c),home:!!h,neutral:!!nt,club:senior,gf,ga,result,rating,goals,assists,minutes,report:key&&kept.has(key)?key:null});
      if(!senior)continue;   // youth games and countries are in the history, not in the record against a club
      const x=C.get(o)||{opp:o,oppId:logo(o),played:0,won:0,drawn:0,lost:0,gf:0,ga:0,goals:0,assists:0};C.set(o,x);
      x.played++;x[{W:'won',D:'drawn',L:'lost'}[result]]++;x.gf+=gf;x.ga+=ga;x.goals+=goals;x.assists+=assists;
    }
    return{from:me.logFrom||null,seasons:S,against:[...C.values()].sort((a,b)=>b.played-a.played||a.opp.localeCompare(b.opp))};
  }

  /* ---------- all-time leaderboards ---------- */
  // data/boards.json: each list as Wikipedia had it on 1 August of that year, never worked out. A season with no list of its own shows none;
  // after the last year, that year's figures stand, and say so
  const BOARD_YEARS=2026,BOARD_KINDS=[['goals','Goals',2],['assists','Assists',3],['apps','Appearances',0]];
  function boards(){
    if(!ST)return null;
    const me=ST.me,y=Math.min(ST.season,BOARD_YEARS),lists=me.rows.map(r=>r.by).filter(Boolean),out=[];
    if(live()&&me.ss&&me.ss.by)lists.push(me.ss.by);
    for(const[comp,kinds]of Object.entries(REAL.boards||{}))for(const[kind,title,col]of BOARD_KINDS){
      const real=(kinds[kind]||{})[y];if(!real)continue;
      const mine=lists.reduce((t,b)=>t+(b.c[comp]?b.c[comp][col]:0),0);
      const rows=real.map(([name,total])=>({name,total,me:false}));
      // level with someone, he stands below: they got there first
      let at=rows.findIndex(r=>mine>r.total);if(at<0)at=rows.length;
      if(mine>0)rows.splice(at,0,{name:me.name,total:mine,me:true});
      out.push({id:comp+' '+kind,comp,title,asOf:ST.season>BOARD_YEARS?'As they stood in '+BOARD_YEARS:'As they stood on 1 August '+y,
        rows:rows.map((r,i)=>Object.assign(r,{rank:!r.me||at<real.length?i+1:null})),
        gap:mine>0&&at===rows.length-1&&at===real.length?plural(real[real.length-1].total-mine+1,title==='Appearances'?'appearance':title.toLowerCase().replace(/s$/,''))+' to get into the top '+real.length:null});
    }
    return{boards:out};
  }
  /* ---------- money and life ---------- */
  const euros=k=>k>=1000?'€'+(k/1000).toFixed(k<10000?1:0)+'M':'€'+Math.round(k)+'k';
  function lifeOut(){
    const me=ST.me,l=life(),d=dealNow(),p=l.last,pro=ST.phase==='play'&&me.age>=18;
    return{bank:l.bank?euros(l.bank):'€0',since:l.since==null?null:'Counted from '+label(l.since)+'.',wage:me.ct?'€'+me.ct.w+'k a week':null,
      deal:d?{name:d.name,text:euros(d.fee)+' a season, until '+d.until}:null,
      offers:offersFor().map((o,index)=>({index,name:o.name,text:euros(o.fee)+' a season for '+o.years+' years. '+(o.trust<0?'Filming days: your manager trusts you a little less.':'Home-town work: your manager likes it.')})),
      styles:pro?Object.entries(STYLES).map(([key,s])=>({key,label:s.label,text:s.text,on:l.style===key})):[],
      staff:pro?Object.entries(STAFF).map(([key,s])=>({key,label:s.label,text:s.text+' '+euros(staffCost(key))+' a season.',on:!!l[key]})):[],
      last:p?kv([['Season',label(p.season)],['Wages',euros(p.wages)],['Sponsors',euros(p.sponsor)],['Tax',euros(p.tax)],['Living',euros(p.living)],['Staff',euros(p.staff)],['Saved',(p.net<0?'−':'')+euros(Math.abs(p.net))]]):[]};
  }
  const VIEWS={records:recordsOut,clubRecords,cabinet,life:lifeOut,boards,progress,matches,about,season,match,inbox,message,team,league,career,stats,search,browse,place,player,club:clubView,pending,choices,winners:winnersView};
  function view(name,params){
    if(!Object.prototype.hasOwnProperty.call(VIEWS,name))throw new Error('Unknown view: '+name);
    return ST?renamed(VIEWS[name](params||{}),ST.season):name==='choices'||name==='about'?VIEWS[name](params||{}):null;
  }
  // competitions by the names of the season on show: a row of a past season uses that season's. Keys the app hands back stay as they are
  // the names people use for clubs, on screen only: saves, logos and lookups keep the data's own
  const EVERYDAY={'1899 Hoffenheim':'Hoffenheim','1. FC Heidenheim':'Heidenheim','1. FC Kaiserslautern':'Kaiserslautern','1. FC Köln':'Köln','1. FC Magdeburg':'Magdeburg','1. FC Nürnberg':'Nürnberg','FSV Mainz 05':'Mainz','FC Schalke 04':'Schalke','SC Freiburg':'Freiburg','VfB Stuttgart':'Stuttgart','VfL Wolfsburg':'Wolfsburg','VfL Bochum':'Bochum','VfL Osnabrück':'Osnabrück','FC Augsburg':'Augsburg','FC St. Pauli':'St. Pauli','SV Darmstadt 98':'Darmstadt','SC Paderborn 07':'Paderborn','Hannover 96':'Hannover','FC Ingolstadt 04':'Ingolstadt','Karlsruher SC':'Karlsruhe','SV Elversberg':'Elversberg','SV Meppen':'Meppen','SV Wehen':'Wehen','FC Saarbrücken':'Saarbrücken','SpVgg Greuther Fürth':'Greuther Fürth','FC Viktoria Köln':'Viktoria Köln','Bayern München':'Bayern Munich','AS Roma':'Roma','Stade Brestois 29':'Brest','Granada CF':'Granada','FC Cartagena':'Cartagena','RED Star FC 93':'Red Star','Bourg-en-bresse 01':'Bourg-en-Bresse'};
  const LONG=new RegExp(Object.keys(EVERYDAY).map(k=>k.replace(/\./g,'\\.')).join('|'),'g'),everyday=t=>t.replace(LONG,k=>EVERYDAY[k]);
  function renamed(v,s){
    if(typeof v==='string')return everyday(namesIn(v,s));
    if(!v||typeof v!=='object')return v;
    if(Array.isArray(v))return v.map(x=>renamed(x,s));
    const own=/^(\d{4})\/\d\d/.exec(v.season||v.when||''),o={};for(const k in v)o[k]=k==='key'||k==='report'?v[k]:renamed(v[k],own?+own[1]:s);return o;
  }
  function start(o){note=null;newCareer(Object.assign({},o,{name:String((o&&o.name)||'').trim()||'Player'}));return state()}
  const save=()=>ST?packSave(JSON.stringify(ST,trimNum)):null;
  function load(text){
    const old=ST;
    try{
      const s=migrate(JSON.parse(text.startsWith('Z1:')?unpackSave(text):text));if(!s)return false;
      ST=s;upgradeSave();checkIn();return true;
    }catch(e){ST=old;return false}
  }
  return{start,act,view,save,load};
})();
