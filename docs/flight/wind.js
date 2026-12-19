// Same-origin static shell, with a separate lazy cache for the six-chapter game.
// A revision can install alongside the active version. Do not take over an
// already running game from another release until all its clients have closed.
const base=self.registration.scope
const scope='leap-six:'+base+':'
const current=scope+'ebc6a44cfee175ea42'
const absolute=path=>new URL(path,base).href
const shell=new Set(["index.js", "index.audio.worklet.js", "index.audio.position.worklet.js", "icon.png", "large.png", "touch.png", "app.webmanifest", "H.webp", "V.webp", "Notices.txt", "Guide.txt", "launch.js", "index.html"].map(absolute))
const packs=new Set(["engine-2c8d214b99fa.bin", "air0-832518b0f435.bin", "air1-37a450c86225.bin", "air2-fca677b5653f.bin", "air3-fc2609e746bf.bin", "air4-4353141ec306.bin", "air5-e8b97843bd4e.bin"].map(absolute))
self.addEventListener('install',event=>{
  event.waitUntil(caches.open(current).then(c=>c.addAll([...shell].map(u=>new Request(u,{cache:'reload'})))))
})
self.addEventListener('activate',event=>{
  event.waitUntil((async()=>{
    const old=(await caches.keys()).filter(k=>k.startsWith(scope)&&k!==current)
    await Promise.all(old.map(k=>caches.delete(k)))
    await self.clients.claim()
  })())
})
self.addEventListener('fetch',event=>{
  if(event.request.method!=='GET')return
  const src=event.request.url===base?absolute('index.html'):event.request.url
  if(!shell.has(src)&&!packs.has(src))return
  const bank=caches.open(current)
  const resolved=bank.then(c=>c.match(src)).catch(()=>null).then(hit=>{
    if(hit&&event.request.cache!=='reload')return {hit}
    return fetch(event.request).then(net=>({net,copy:net.ok?net.clone():null}))
  })
  event.respondWith(resolved.then(r=>r.hit||r.net))
  event.waitUntil(resolved.then(async r=>{
    if(r.copy)await (await bank).put(src,r.copy)
  }).catch(()=>{}))
})
self.addEventListener('message',event=>{
  if(event.data==='check'&&event.ports[0]){
    event.waitUntil((async()=>{
      const bank=await caches.open(current)
      const cached=new Set((await bank.keys()).map(x=>x.url))
      const ready=[...shell,...packs].every(u=>cached.has(u))
      event.ports[0].postMessage({ready,revision:current.slice(scope.length)})
    })())
  }
})
