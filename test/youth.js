// nobody good enough for the squad, or too old for the U18s, is left in the youth team
const assert=require('assert'),{world,play,step}=require('./lib');
let seasons=0,youth=0;
for(const seed of['news','a','b','c','d','e','f','g']){
  const e=world({nat:'England',seed,tier:3});
  for(let i=0;i<80&&e.st().phase!=='retired';i++){
    const s=e.st(),m=s.me;
    if(s.phase==='play'&&s.pend&&s.pend.t==='train'&&s.si===0){seasons++;
      if(m.role==='youth'){youth++;const base=e.run('club(ST.me.cl).base');
        assert.ok(m.age<19,seed+': '+m.age+' and still in the U18s');
        assert.ok(m.age<16||m.ovr<base-8,seed+': '+m.ovr+' at '+m.age+' in the U18s of a club of '+base)}}
    step(e);
  }
}
assert.ok(youth>0,'the youth team is never used');
console.log('youth ok',youth,'of',seasons,'season starts in the U18s');
