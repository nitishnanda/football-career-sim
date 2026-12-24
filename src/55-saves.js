/* Multi-slot saves: autosave to the current slot, resume the last one on load, export/import files. */
let SLOT=null,SAVEOK=true,SAVEMSG='',SAVET=0;
const SIDX='fcs_idx',SLAST='fcs_last',SPRE='fcs_s_';
const replacer=(k,v)=>k[0]==='_'?undefined:v;
function sIdx(){try{return JSON.parse(localStorage.getItem(SIDX))||[]}catch(e){return[]}}
function sSetIdx(a){localStorage.setItem(SIDX,JSON.stringify(a))}
function sMeta(id){
  const m=ST.me,c=m.cl>=0?ST.W.clubs[m.cl]:null;
  return{id,name:m.name,club:c?c.name:'Academy',age:m.age,season:ST.season,ovr:m.ovr,phase:ST.phase,t:Date.now(),v:ST.v,seasons:m.rows.length};
}
function save(){
  if(!ST)return;
  try{
    if(!SLOT)SLOT='s'+Date.now().toString(36);
    localStorage.setItem(SPRE+SLOT,packSave(JSON.stringify(ST,trimNum)));   // about 8x smaller than plain JSON
    const ix=sIdx().filter(x=>x.id!==SLOT);ix.unshift(sMeta(SLOT));sSetIdx(ix);
    localStorage.setItem(SLAST,SLOT);SAVEOK=true;SAVEMSG='';SAVET=Date.now();
  }catch(e){SAVEOK=false;SAVEMSG=(e&&e.name==='QuotaExceededError')?'Browser storage is full. Delete an old save or export this one.':'Your browser is blocking saves. Export your career as a file, or open the game from http://localhost:8765 instead of a file.'}
}
function loadSlot(id){
  try{
    const raw=localStorage.getItem(SPRE+id);if(!raw)return false;
    const s=migrate(JSON.parse(raw.startsWith('Z1:')?unpackSave(raw):raw));
    if(!s){SAVEMSG='That save is from an older version of the game and cannot be opened.';return false}
    ST=s;SLOT=id;localStorage.setItem(SLAST,id);upgradeSave();return true;
  }catch(e){SAVEMSG='That save could not be read.';return false}
}
function load(){
  try{
    const old=localStorage.getItem('fcs1');
    if(old&&!sIdx().length){ // bring the single legacy save across
      const s=migrate(JSON.parse(old));
      if(s){ST=s;SLOT=null;upgradeSave();save();localStorage.removeItem('fcs1');return}
    }
  }catch(e){}
  const last=localStorage.getItem(SLAST),ix=sIdx();
  if(last&&loadSlot(last))return;
  for(const x of ix)if(loadSlot(x.id))return;
  ST=null;
}
function deleteSlot(id){
  try{localStorage.removeItem(SPRE+id);sSetIdx(sIdx().filter(x=>x.id!==id));if(SLOT===id){SLOT=null;ST=null}if(localStorage.getItem(SLAST)===id)localStorage.removeItem(SLAST)}catch(e){}
}
function importSave(text){
  try{
    const s=migrate(JSON.parse(text.startsWith('Z1:')?unpackSave(text):text));if(!s||!s.me||!s.W)throw 0;   // Z1: is the iPhone app's export
    ST=s;SLOT=null;upgradeSave();save();UIM=null;TAB='home';return true;
  }catch(e){alert('That file is not a valid career save for this version of the game.');return false}
}
const agoT=t=>{const m=Math.round((Date.now()-t)/60000);return m<1?'just now':m<60?m+' min ago':m<1440?Math.round(m/60)+' h ago':Math.round(m/1440)+' d ago'};
function savedPill(){return SAVEOK?`<span class="m">${SAVET?'Saved '+agoT(SAVET):'Autosave on'}</span>`:'<span style="color:var(--badc)">Not saving!</span>'}
function vSaves(){
  const ix=sIdx();
  return`<h3>Saved careers</h3>${ix.length?ix.map(x=>`<div class="res ${x.id===SLOT?'cur':''}"><div class="g1"><div class="t">${esc(x.name)}</div>${kk(esc(x.club)+' · age '+x.age+' · '+label(x.season)+' · OVR '+x.ovr+' · '+agoT(x.t))}</div>${x.id===SLOT?'<span class="pill hot">Current</span>':`<button class="btn sm" data-a="sload" data-v="${x.id}">Load</button>`}<button class="btn alt sm" data-a="sdel" data-v="${x.id}">Delete</button></div>`).join(''):'<div class="m sm">Nothing saved yet. Your career saves by itself after every action.</div>'}
  <div class="row wr mt">${ST?'<button class="btn alt sm" data-a="export">Download this career</button>':''}<label class="btn alt sm" style="cursor:pointer">Import a career file<input id="imp" type="file" accept=".json,.txt,application/json,text/plain" style="display:none"></label></div>
  ${SAVEOK?'':`<div class="warn">${esc(SAVEMSG)}</div>`}`;
}
function vSaveBanner(){return SAVEOK?'':`<div class="banner glass pad"><b>Not saving.</b> <span class="m">${esc(SAVEMSG)}</span> <button class="btn sm" data-a="export">Download save</button></div>`}
window.addEventListener('pagehide',()=>{if(ST)save()});
document.addEventListener('visibilitychange',()=>{if(document.hidden&&ST)save()});
