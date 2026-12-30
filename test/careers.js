// many whole careers, plainest choices: what strikers score, and how often a real all-time record falls
// node test/careers.js [from] [to] prints one line of JSON a career
const{world,play}=require('./lib');
const[from,to]=[+process.argv[2]||0,+process.argv[3]||1];
const NATS=['England','Spain','France','Germany','Italy','Portugal','Brazil','Argentina','Netherlands','Belgium'];
for(let i=from;i<to;i++){
  const e=world({seed:'c'+i,tier:i%4,pos:['ST','ST','W','AM','CM'][i%5],nat:NATS[i%NATS.length],arch:'random'});
  play(e,()=>false);
  const me=e.st().me,rows=me.rows.filter(r=>!r.youth),sum=k=>rows.reduce((t,r)=>t+r[k],0),lists={};
  for(const r of rows)for(const c in (r.by&&r.by.c)||{})lists[c]=(lists[c]||0)+r.by.c[c][2];
  console.log(JSON.stringify({i,pos:me.pos,peak:me.peak,ap:sum('ap'),g:sum('g'),a:sum('a'),seasons:rows.length,best:Math.max(0,...rows.map(r=>r.g)),lists,caps:me.caps,ig:me.ig,nat:me.nat,
    by:rows.map(r=>[r.ovr,r.ap,r.g,r.age])}));
}
