// loans: a choice of clubs with likely minutes, the contract stays, another season has to be agreed, and a recall splits the season
const assert=require('assert'),{world,play,step}=require('./lib.js');
let lent=0,choice=0,recalled=0,refused=0,extended=0,asked=0;
for(let seed=0;seed<40&&!(recalled&&refused&&extended&&choice);seed++){
  const e=world({seed:'loan'+seed,tier:2}),{GAME,st}=e;
  for(let i=0;i<60;i++){
    // one block at a time while on loan: a whole-season sim goes straight past the card
    let n=GAME.view('season');for(let k=0;k<40&&!(n.pending==='offers'||n.ask&&n.ask.title==='Your loan'||n.phase==='retired');k++){
      if(st().me.parent>=0&&!n.pending&&n.phase==='play')GAME.act('blk');else step(e);n=GAME.view('season')}
    if(n.phase==='retired'||st().me.age>24)break;
    if(!n.pending){
      const me=st().me,from=me.cl,owner=me.parent,ap=me.ss.lg.ap+me.ss.cup.ap+me.ss.eu.ap;GAME.act('say',{v:0});
      assert.notEqual((GAME.view('season').ask||{}).title,'Your loan','asked twice in a season');
      if(st().me.parent<0){recalled++;assert.equal(st().me.cl,owner);const last=st().me.rows[st().me.rows.length-1];if(ap){assert.ok(last.loan&&last.rc);assert.equal(last.ap,ap)}
        play(e,n=>n.pending==='offers');GAME.view('pending');GAME.view('career')}
      else{refused++;assert.equal(st().me.cl,from)}
      continue;
    }
    const opts=GAME.view('pending').options,loans=opts.filter(o=>o.kind==='loan');
    const fresh=loans.filter(o=>!o.title.startsWith('Another'));if(fresh.length>2)choice++;
    for(const o of loans)assert.match(o.text,/Likely: about \d+ league starts of \d+, \d+ minutes\./);
    const ext=loans.find(o=>o.title.startsWith('Another'));
    if(ext&&ext.canAsk){asked++;assert.equal(ext.canAccept,false);GAME.act('ask',{v:ext.index});const now=GAME.view('pending').options[ext.index];
      if(now.canAccept){extended++;GAME.act('acc',{v:ext.index});assert.ok(st().me.parent>=0);continue}}
    const go=fresh.find(o=>o.canAccept);
    if(go){const owner=st().me.parent>=0?st().me.parent:st().me.cl,w=st().me.ct&&st().me.ct.w;GAME.act('acc',{v:go.index});lent++;assert.equal(st().me.parent,owner);if(w){assert.equal(st().me.ct.w,w);assert.ok(st().me.ct.exp>=st().season+2)}}
    else step(e);
  }
}
assert.ok(lent&&choice&&recalled&&refused&&asked&&extended,JSON.stringify({lent,choice,recalled,refused,asked,extended}));
console.log('loans ok',JSON.stringify({lent,choice,recalled,refused,asked,extended}));
