/* Keeps a copy of the game on the device, so it opens with no internet. The build copies this file next to index.html. */
const CACHE='career-1',PAGE=registration.scope,FONTS='https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700;800&family=Space+Grotesk:wght@500;600;700&display=swap';

async function keepFonts(c){
  if(await c.match(FONTS))return;
  const r=await fetch(FONTS);if(!r.ok)return;
  const urls=[...new Set((await r.clone().text()).match(/https:\/\/fonts\.gstatic\.com\/[^)'"]+/g)||[])];
  await c.addAll(urls);await c.put(FONTS,r);   // the stylesheet last: once it is there, so is every font in it
}
self.addEventListener('install',e=>{
  skipWaiting();
  e.waitUntil(caches.open(CACHE).then(async c=>{await c.add(new Request(PAGE,{cache:'reload'}));await keepFonts(c).catch(()=>{})}));
});
self.addEventListener('activate',e=>e.waitUntil(clients.claim()));

// The newest version when there is internet. The kept copy when there is none, or when it is too slow (plane wifi that never answers).
async function page(e){
  const c=await caches.open(CACHE);
  const net=fetch(e.request).then(async r=>{if(r.ok)e.waitUntil(c.put(PAGE,r.clone()).catch(()=>{}));return r});
  e.waitUntil(net.catch(()=>{}));
  const kept=await c.match(PAGE);if(!kept)return net;
  const slow=new Promise(done=>setTimeout(()=>done(kept),3000));
  return Promise.race([net.then(r=>r.ok?r:kept,()=>kept),slow]);
}
self.addEventListener('fetch',e=>{
  const u=new URL(e.request.url);
  if(e.request.mode==='navigate'){if(u.origin+u.pathname===PAGE||u.origin+u.pathname===PAGE+'index.html')e.respondWith(page(e))}
  else if(/^fonts\.(googleapis|gstatic)\.com$/.test(u.hostname))e.respondWith(caches.match(e.request.url).then(r=>r||fetch(e.request)));
});
