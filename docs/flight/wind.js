// Same-origin static shell, with a separate lazy cache for the six-chapter game.
// A revision can install alongside the active version. Do not take over an
// already running game from another release until all its clients have closed.
const base=self.registration.scope
const scope='leap-six:'+base+':'
const current=scope+'2a9b9d140f20c59af5'
const absolute=path=>new URL(path,base).href
const shell=new Set(["index.js", "index.audio.worklet.js", "index.audio.position.worklet.js", "icon.png", "large.png", "touch.png", "app.webmanifest", "H.webp", "V.webp", "Notices.txt", "Guide.txt", "launch.js", "index.html"].map(absolute))
const packs=new Set(["engine-2c8d214b99fa.bin", "air0-78f41ce697ca.bin", "air1-6d0b26c1397a.bin", "air2-1b7306f81cbf.bin", "air3-e53e4a23756f.bin", "air4-d1f0613774fc.bin", "air5-911a06b3853f.bin", "air6-46c148550d29.bin"].map(absolute))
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
