// Scope all fetches and cache maintenance to this installation only.
const root=self.registration.scope
const prefix='wind-flights:'+root+':'
const store=prefix+'0f4a8456e87586218262'
const files=["index.html", "sky.html", "breeze.html", "sky.webp", "breeze.webp", "app.webmanifest", "icon.png", "large.png", "touch.png"]
const allowed=new Set(files.map(name=>new URL(name,root).href))
self.addEventListener('install',event=>{
  event.waitUntil(caches.open(store).then(c=>c.addAll([...allowed].map(href=>new Request(href,{cache:'reload'})))))
})
self.addEventListener('activate',event=>{
  event.waitUntil((async()=>{
    const old=(await caches.keys()).filter(k=>k.startsWith(prefix)&&k!==store)
    await Promise.all(old.map(k=>caches.delete(k)))
    await self.clients.claim()
  })())
})
self.addEventListener('fetch',event=>{
  if(event.request.method!=='GET')return
  const href=event.request.url===root?new URL('index.html',root).href:event.request.url
  if(!allowed.has(href))return
  event.respondWith((async()=>{
    const bank=await caches.open(store)
    const local=await bank.match(href)
    if(local)return local
    const fresh=await fetch(href)
    if(fresh.ok)await bank.put(href,fresh.clone())
    return fresh
  })())
})
