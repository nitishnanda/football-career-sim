// The national scoring records as they stood each August: figures from the dated goal lists, and nothing from later. Usage: node test/records.js
const assert=require('assert/strict'),{engine}=require('./lib');
const src=require('fs').readFileSync(require('path').join(__dirname,'../src/56-bridge.js'),'utf8'),RECORDS=eval('('+/const RECORDS=(\{[\s\S]*?\n  \});/.exec(src)[1]+')');
const at=(k,y)=>RECORDS[k].filter(r=>r[0]<=y).pop().slice(1).join(' ');
for(const[k,L]of Object.entries(RECORDS))for(let i=1;i<L.length;i++)assert.ok(L[i][0]>L[i-1][0]&&L[i][1]>=L[i-1][1],k+' goes backwards at '+L[i][0]);
assert.equal(at('France',2015),'51 Thierry Henry');assert.equal(at('France',2022),'51 Thierry Henry');assert.equal(at('France',2023),'54 Olivier Giroud');
assert.equal(at('Portugal',2013),'47 Pauleta');assert.equal(at('Portugal',2015),'55 Cristiano Ronaldo');
assert.equal(at('Argentina',2015),'54 Gabriel Batistuta');assert.equal(at('Netherlands',2013),'40 Patrick Kluivert');assert.equal(at('Netherlands',2025),'50 Robin van Persie');
assert.equal(at('Belgium',2017),'30 Paul Van Himst and Bernard Voorhoof');assert.equal(at('Poland',2017),'48 Włodzimierz Lubański');
for(const k of['France','Portugal','Argentina','Netherlands','Belgium'])assert.ok(engine().run('NATS').some(n=>n[0]===k),k+' is not a nationality');
console.log('records ok');
