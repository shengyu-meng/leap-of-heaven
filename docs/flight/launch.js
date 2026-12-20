'use strict'
;(()=>{
const $=s=>document.querySelector(s)
const body=document.body
const cover=$('#cover'),button=$('#launch'),canvas=$('#game'),charge=$('#charging'),note=$('#note')
const [wasm,...pack]=JSON.parse($('#payload').textContent)
const parts=[wasm,...pack],total=parts.reduce((n,p)=>n+p[1],0),mb=Math.ceil(total/1000000)
const savedKey='heaven:lang:'+new URL('./',location.href).pathname
const labels={
  title:['天堂之跃','Leap of Heaven','天への跳躍'],
  series:['Leap of Heaven','天堂之跃','Leap of Heaven'],
  stamp:['风的回信','A Letter from the Wind','風からの返事'],
  begin:['登上秋千','Take flight','ブランコへ'],
  verse:['那年夏天，云那么低。\n我常想，再近一点，我就能飞了。','That summer, the clouds hung so low.\nA little closer and I could fly.','あの夏、雲は低かった。\nもう少し近づけば、飛べる気がした。'],
  listen:['戴上耳机，听风从哪里来','Best with headphones','ヘッドホンで風を聴く'],
  how:['玩法与署名 ↗','Guide & credits ↗','遊び方・制作 ↗'],
  note:[`六章旅程　·　首次约 ${mb} MB　·　横屏游玩`,`Six chapters  ·  ${mb} MB  ·  Landscape`,`全六章　·　初回 約 ${mb} MB　·　横向きでプレイ`],
  playing:['正在准备云海','Gathering clouds','雲を集めています'],
  warming:['等待风起','Waiting for the wind','風を待っています'],
  cache:['已可离线游玩','Ready to play offline','オフラインで遊べます'],
  start:['初次绘制天空需要一些时间。','The first sky takes a moment to draw.','最初の空を描くのに少し時間がかかります。'],
  turn:['请把屏幕横过来，让云海展开。','Turn your screen sideways to see the horizon.','画面を横向きにして、雲の海を眺めてください。'],
  keep:['继续竖屏游玩','Continue in portrait','縦のまま続ける'],
  retry:['重新打开','Try again','もう一度'],
  local:['解压后请通过本地服务器或 HTTPS 站点打开。','Use a local server or an HTTPS site. See the guide.','ローカルサーバーか HTTPS から開いてください。'],
  bad:['需要支持 WebGL 2 和解压缩的新版浏览器。','A browser with WebGL 2 and DecompressionStream is required.','WebGL 2 と DecompressionStream が必要です。'],
  interrupted:['加载中断了。请检查网络或关闭其他页面再试。','Loading stopped. Check the connection or close other tabs and retry.','読み込みに失敗しました。接続を確認して再度お試しください。'],
  chapters:[['天堂秋千','海上列车','风之峡谷','镜海','星河','午后的风'],['Heaven’s Swing','The Sea Train','Valley of the Wind','Sea of Mirrors','River of Stars','Afternoon Breeze'],['天国のブランコ','海上列車','風の峡谷','鏡の海','星の河','午後の風']],
  credits:['关于与版权','Credits','クレジット'],menu:['章节','Chapters','章を選ぶ'],options:['选项与操作','Options & controls','設定と操作'],paused:['暂停','Paused','一時停止']
}
const supported=['zh','en','ja']
let lang,offline=false,progress=0,started=false,active=false,reason='',timer
window.flightLanguage='auto'
window.allowPortrait=false
try{const pref=localStorage.getItem(savedKey);if(supported.includes(pref))window.flightLanguage=pref}catch{}
const word=key=>labels[key][lang]
function state(){
  const [n,where]=String(window.flightStage||'1-menu').split('-')
  const sub=['credits','options','paused','menu'].includes(where)?word(where):word('chapters')[n-1]
  canvas.setAttribute('aria-label',word('title')+' · '+sub)
}
function describe(){
  $('#phase').textContent=word(progress>=1?'warming':'playing')
  note.textContent=word(reason||(started&&progress>=1?'start':offline?'cache':'note'))
  $('#percent').textContent=Math.floor(progress*100)+'%'
  $('#ink').style.transform='scaleX('+progress+')'
  if(reason)button.querySelector('span').textContent=word('retry')
}
function localize(){
  const system=navigator.language.slice(0,2).toLowerCase()
  const term=window.flightLanguage==='auto'?system:window.flightLanguage
  lang=supported.includes(term)?supported.indexOf(term):1
  document.documentElement.lang=['zh-Hans','en','ja'][lang]
  document.title=word('title')+' · '+word('stamp')
  for(const b of document.querySelectorAll('[data-l]'))b.setAttribute('aria-pressed',b.dataset.l===supported[lang])
  for(const t of document.querySelectorAll('[data-words]'))t.textContent=word(t.dataset.words)
  state();describe()
}
function remember(){
  try{localStorage.setItem(savedKey,window.flightLanguage)}catch{}
  localize()
}
for(const b of document.querySelectorAll('[data-l]'))b.onclick=()=>{
  if(!started){window.flightLanguage=b.dataset.l;remember()}
}
addEventListener('flightlanguage',remember)
addEventListener('flightstage',state)
localize()
const pause=t=>new Promise(resolve=>setTimeout(resolve,t))
async function cacheStatus(){
  if(!('serviceWorker' in navigator)||!isSecureContext)return
  try{
    if(!navigator.serviceWorker.controller)return
    const c=new MessageChannel()
    c.port1.onmessage=({data})=>{
      offline=data.ready===true
      body.dataset.offline=String(offline)
      c.port1.close()
      describe()
    }
    navigator.serviceWorker.controller.postMessage('check',[c.port2])
    setTimeout(()=>c.port1.close(),4000)
  }catch{}
}
async function provision(){
  if(!('serviceWorker' in navigator)||!isSecureContext)return
  try{
    if(navigator.serviceWorker.controller)cacheStatus()
    await navigator.serviceWorker.register('./wind.js',{scope:'./',updateViaCache:'none'})
    await navigator.serviceWorker.ready
    if(!navigator.serviceWorker.controller)await new Promise(resolve=>navigator.serviceWorker.addEventListener('controllerchange',resolve,{once:true}))
    cacheStatus()
  }catch{} // Online gameplay also works in private browsing without storage.
}
const installer=provision()
const counts=new Map()
function track(name,value){
  counts.set(name,value)
  const p=[...counts.values()].reduce((n,v)=>n+v,0)/total
  if(p>=1||p-progress>.001){progress=Math.min(p,1);describe()}
}
async function block([file,compressed,length,sha]){
  for(let i=0;i<3;i++){
    try{
      const abort=new AbortController()
      let alarm
      const clock=()=>{clearTimeout(alarm);alarm=setTimeout(()=>abort.abort(),65000)}
      clock()
      try{
        const response=await fetch(file,{cache:i?'reload':'default',signal:abort.signal})
        if(!response.ok)throw Error('Data unavailable')
        const bytes=new Uint8Array(compressed)
        const input=response.body.getReader()
        let n=0
        for(;;){
          const {value,done}=await input.read()
          if(done)break
          clock()
          bytes.set(value,n)
          n+=value.length
          track(file,n)
        }
        if(n!==compressed)throw Error('Incomplete download')
        if(globalThis.crypto?.subtle){
          const actual=[...new Uint8Array(await crypto.subtle.digest('SHA-256',bytes))].map(b=>b.toString(16).padStart(2,'0')).join('')
          if(actual!==sha)throw Error('Incomplete or stale game data')
        }
        return new Response(bytes).body.pipeThrough(new DecompressionStream('gzip'))
      }finally{clearTimeout(alarm)}
    }catch(e){if(i===2)throw e;await pause(500*(i+1))}
  }
}
async function readPack(){
  const bytes=new Uint8Array(pack.reduce((n,x)=>n+x[2],0))
  let at=0
  for(const entry of pack){
    const reader=(await block(entry)).getReader()
    const start=at
    for(;;){
      const {value,done}=await reader.read()
      if(done)break
      bytes.set(value,at)
      at+=value.byteLength
    }
    if(at-start!==entry[2])throw Error('Invalid length')
  }
  return bytes
}
window.heavenWasm=async()=>new Response(await block(wasm),{headers:{'Content-Type':'application/wasm'}})
const loadEngine=()=>new Promise((resolve,reject)=>{
  const js=document.createElement('script')
  js.src='index.js';js.onload=resolve;js.onerror=reject
  document.head.append(js)
})
function stop(why){
  clearTimeout(timer)
  reason=why;charge.hidden=true;button.hidden=false;cover.hidden=false
  body.classList.remove('playing')
  $('#turn').hidden=true
  describe()
}
button.onclick=async()=>{
  if(reason){location.reload();return}
  if(started)return
  if(location.protocol==='file:')return stop('local')
  if(!globalThis.DecompressionStream||!globalThis.WebAssembly)return stop('bad')
  started=true
  for(const b of document.querySelectorAll('[data-l]'))b.disabled=true
  button.hidden=true;charge.hidden=false
  try{
    await Promise.race([installer,pause(3200)])
    await loadEngine()
    if(Engine.getMissingFeatures({threads:false}).length)return stop('bad')
    const game=new Engine({executable:'index',args:['--main-pack','index.pck'],canvas,canvasResizePolicy:2,
      fileSizes:{'index.wasm':wasm[2]},focusCanvas:true,experimentalVK:false,
      onExit:()=>location.reload()})
    const ready=game.init('index')
    let [data]=await Promise.all([readPack(),ready])
    await game.preloadFile(data,'index.pck')
    data=null
    cacheStatus()
    await pause(80)
    timer=setTimeout(()=>{if(!active)stop('interrupted')},180000)
    await game.start()
  }catch{stop('interrupted')}
}
addEventListener('flightready',()=>{
  clearTimeout(timer)
  active=true
  body.classList.add('playing')
  $('#turn').hidden=false;canvas.focus({preventScroll:true})
  setTimeout(()=>{if(!reason)cover.hidden=true;cacheStatus()},700)
},{once:true})
$('#turn button').onclick=()=>{window.allowPortrait=true;$('#turn').hidden=true;canvas.focus()}
canvas.addEventListener('webglcontextlost',()=>stop('interrupted'))
})()
