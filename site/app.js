// SPDX-License-Identifier: MIT
import { building } from './state.js'
import { createBuilding } from './building.js'

const $=id=>document.getElementById(id)
const reduced=matchMedia('(prefers-reduced-motion: reduce)')
const canvas=$('building')
let samples, sample, sim, scene, selected=0, index=0, mode=true, timer, expanded=false
const set=(id,text)=>{$(id).textContent=text}
const pressed=(id,on)=>$(id).setAttribute('aria-pressed',String(on))
const name=i=>sample.original.split('\n')[sample.ranges[i].start-1].trim().split(/[ .]/)[0].toUpperCase()
const demand=(ok,message)=>{if(!ok)throw Error(message)}

async function fetchBytes(path,max) {
  const r=await fetch(path,{cache:'no-cache'})
  demand(r.ok,'Missing '+path)
  const reader=r.body.getReader(), chunks=[]
  let length=0
  for (;;) {
    const {value,done}=await reader.read()
    if(done)break
    length+=value.length
    if(length>max){await reader.cancel();throw Error('Asset too large: '+path)}
    chunks.push(value)
  }
  return new Uint8Array(await new Blob(chunks).arrayBuffer())
}
const text=b=>new TextDecoder('utf-8',{fatal:true}).decode(b)
async function load() {
  const m=JSON.parse(text(await fetchBytes('manifest.json',16384)))
  demand(m.version===1&&m.project==='cobinstrument'&&m.synthetic===true&&m.assets.length===3&&
    [m.sdk,m.producer].every(v=>/^[a-f0-9]{40}$/.test(v)),'Invalid provenance')
  let remaining=4*1024*1024
  const data=[]
  for(const [i,base] of ['sorter','postage','dispatch'].entries()){
    const asset=m.assets[i],path='data/'+base+'.json'
    demand(asset.path===path&&Number.isInteger(asset.bytes)&&asset.bytes>0&&asset.bytes<=remaining,'Invalid fixture entry '+base)
    remaining-=asset.bytes
    const bytes=await fetchBytes(path,asset.bytes)
    const hash=new Uint8Array(await crypto.subtle.digest('SHA-256',bytes))
    demand(bytes.length===asset.bytes&&Array.from(hash,b=>b.toString(16).padStart(2,'0')).join('')===asset.sha256,'Digest mismatch for '+base)
    const f=JSON.parse(text(bytes))
    demand(f.name===base&&f.format===(i===1?'free':'fixed')&&typeof f.stdout==='string'&&
      typeof f.original==='string'&&f.original.endsWith('\n')&&Array.isArray(f.ranges)&&f.ranges.length>0&&f.ranges.length<=256&&
      f.ranges.every(r=>Number.isInteger(r.start)&&Number.isInteger(r.end)&&r.start>0&&r.start<=r.end&&r.end<f.original.split('\n').length)&&
      Array.isArray(f.path)&&f.path.length>0&&f.path.length<=512&&f.path.every(n=>f.ranges.some(r=>r.start===n)),'Bad ranges for '+base)
    if(i===2){
      demand(f.diagnostic==='CI-05 line=6'&&!f.instrumented&&!f.mapping&&!f.otlp,'Unexpected structural output')
    } else {
      const map=JSON.parse(f.mapping),lines=f.instrumented.split('\n')
      let n=1
      demand(map.version===1&&map.format===f.format&&map.program===base.toUpperCase()&&map.lines.length===lines.length-1&&
        map.lines.every((r,j)=>r.out===j+1&&r.in===n&&['entry','exit','declarations','source'].includes(r.kind)&&
          (r.kind!=='source'||++n))&&map.lines.filter(r=>r.kind==='source').map(r=>lines[r.out-1]+'\n').join('')===f.original,'Broken line map')
      const spans=f.otlp.resourceSpans.flatMap(r=>r.scopeSpans.flatMap(scope=>scope.spans))
      demand(spans.length===1&&spans[0].name===map.program,'Unexpected span data')
      f.map=map.lines
    }
    data.push(f)
  }
  set('provenance','Producer '+m.producer.slice(0,10)+' · cobotel '+m.sdk.slice(0,10)+'. See the fixture manifest for the full revisions.')
  return data
}

function stop(){
  clearInterval(timer);timer=null
  set('play','Play')
  $('play').disabled=reduced.matches
  $('play').title=reduced.matches?'Use Step with reduced motion':'Play the transcript'
}
function tab(before){
  $('sources').className=before?'before':'after'
  pressed('before',before);pressed('after',!before)
}
function listings() {
  $('workspace').className=sample.diagnostic?'disconnected':''
  for(const [target,src,records] of [['leftcode',sample.original],['rightcode',sample.instrumented,sample.map]]) {
    const list=$(target)
    list.replaceChildren()
    if(!src){list.textContent='Read-only structural sample. Select Program to check support.';continue}
    src.split('\n').slice(0,-1).forEach((line,i)=>{
      const r=records?.[i]||{out:i+1,in:i+1,kind:'source'}
      const b=document.createElement('button')
      const no=document.createElement('b')
      no.textContent=(r.kind==='source'?'':'+')+r.out
      b.append(no,document.createTextNode(line))
      b.dataset.line=r.in
      b.tabIndex=-1
      if(r.kind!=='source')b.className='added'
      b.onclick=()=>{
        stop()
        const j=sample.ranges.findIndex(v=>v.start===r.in)
        if(j>=0) choose(j)
        if(records&&r.kind!=='source') setMode(true)
        highlight(r.in,r.out,!!records)
        set('lookup',records?'Map record  '+JSON.stringify(r)+'  ·  original line '+r.in:'Original line '+r.in)
      }
      list.append(b)
    })
    list.firstElementChild.tabIndex=0
    list.onkeydown=e=>{
      if(!['ArrowUp','ArrowDown','Home','End'].includes(e.key))return
      e.preventDefault()
      const next=({ArrowDown:e.target.nextElementSibling,ArrowUp:e.target.previousElementSibling,Home:list.firstElementChild,End:list.lastElementChild})[e.key]
      if(next){e.target.tabIndex=-1;next.tabIndex=0;next.focus()}
    }
  }
}
function highlight(line,output,fromOutput=false){
  const r=sample.ranges[selected]
  for(const id of ['leftcode','rightcode']){
    const list=$(id)
    for(const [i,b] of Array.from(list.children).entries()){
      const original=Number(b.dataset.line)
      const active=id==='rightcode'&&fromOutput?i+1===output:original===line&&!b.classList.contains('added')
      b.classList.toggle('current',active)
      b.classList.toggle('range',!active&&expanded&&original>=r.start&&original<=r.end)
      if(active)list.scrollTop=Math.max(0,b.offsetTop-list.offsetTop-list.clientHeight/3)
    }
  }
}
function choose(id) {
  stop()
  const step=sample.path.indexOf(sample.ranges[id].start)
  if(step>=0)transition(2,step+1)
}
function render(){
  const r=sample.ranges[selected], label=name(selected), traced=mode&&!sample.diagnostic
  pressed('original',!mode);pressed('program',mode)
  set('span',traced?'●  1 measured span':'○  0 spans')
  set('room',sample.diagnostic?'ROUTING → RECEIVING':sample.name.toUpperCase()+'  /  '+(sample.name==='sorter'?'SORT-PACKS':'PRICE-PACK'))
  set('focus',r.program+'　/　LINE '+r.start+(r.end===r.start?'':'–'+r.end))
  set('verb',r.kind==='bridge'?'CALL → DOCK':label)
  const loops=sample.ranges.filter(p=>p.kind==='loop'&&p.start<=r.start&&p.end>=r.end)
  set('detail',sample.diagnostic?'Static bridge from HANDOFF to DOCK / CHECK-IN.':loops.length?
    'Loop scope '+loops.map(p=>p.start+'–'+p.end).join(' › '):'One open floor · '+(r.kind==='exit'?'Normal program exit':'Statement in the main paragraph'))
  set('stdout',sample.stdout.trim())
  $('trace').hidden=!traced
  $('trace').querySelector('pre').textContent=traced?JSON.stringify(sample.otlp,null,2):''
  $('expand').hidden=r.kind!=='loop'
  $('bounds').hidden=!expanded
  set('bounds',expanded?sample.original.split('\n').slice(r.start-1,r.end).map(l=>l.trim()).join(' · '):'')
  set('expand',expanded?'Collapse loop':'Expand loop')
  $('expand').setAttribute('aria-expanded',String(expanded))
  set('counter',(index+1)+' / '+sample.path.length)
  $('progress').max=sample.path.length
  $('progress').value=index+1
  for(const id of ['rooms','fallback']){
    const list=$(id)
    if(list.childElementCount!==sample.ranges.length){
      list.replaceChildren()
      sample.ranges.forEach((v,j)=>{
        const b=document.createElement('button')
        b.onclick=()=>choose(j)
        list.append(b)
      })
    }
    Array.from(list.children).forEach((b,j)=>{
      b.textContent=sample.ranges[j].start+' · '+name(j)
      b.setAttribute('aria-pressed',String(j===selected))
    })
  }
  const row=sample.map?.find(v=>v.in===r.start&&v.kind==='source')
  set('lookup',sample.diagnostic?(mode?sample.diagnostic+' · no instrumented output':'Static example · no instrumented output'):
      'Original '+r.start+'  →  output '+row.out+'　·　Select a + line to see its anchor')
  if(sample.diagnostic)set('rightcode',mode?sample.diagnostic+' · no generated source':'Read-only structural example.')
  highlight(r.start)
  scene?.draw(sample,selected,traced)
}
function transition(action,selection=1) {
  index=sim(action,sample.path.length,selection)[0]-1
  selected=sample.ranges.findIndex(r=>r.start===sample.path[index])
  expanded=false
  render()
}
function setMode(value) {
  mode=value;tab(!mode);render()
}
function reset(){
  stop();sample=samples[Number($('sample').value)];mode=!sample.diagnostic
  listings();tab(!mode);transition(0);scene?.rotate(0)
}
function offline(){
  scene=null;canvas.hidden=true
  $('fallback').hidden=false;$('pin').hidden=true
  $('left').parentElement.hidden=true
  set('renderer','Text mode · WebGL unavailable')
}
async function boot(){
  $('workspace').hidden=true;$('error').hidden=true
  try{
    samples=await load()
    sim=building(text(await fetchBytes('BUILDING.cob',10000)))
  }catch(e){
    $('error').hidden=false
    $('error').querySelector('p').textContent='Could not load verified fixtures. '+e.message
    return
  }
  $('workspace').hidden=false
  reset()
  try{
    if(!document.createElement('canvas').getContext('webgl2'))return offline()
    scene=await createBuilding(canvas,sim,choose)
    set('renderer','cob3d · static model')
    render()
    window.sceneReady=true
  }catch(e){console.warn('3D scene unavailable',e);offline()}
}
$('sample').onchange=reset
$('program').onclick=()=>setMode(true)
$('original').onclick=()=>setMode(false)
$('before').onclick=()=>tab(true)
$('after').onclick=()=>tab(false)
$('step').onclick=()=>{stop();transition(1)}
$('expand').onclick=()=>{expanded=!expanded;render()}
$('play').onclick=()=>{
  if(timer||reduced.matches)return stop()
  set('play','Pause')
  timer=setInterval(()=>{transition(1);if(index===sample.path.length-1)stop()},900)
}
$('reset').onclick=reset
$('retry').onclick=boot
$('left').onclick=()=>scene?.rotate(-18)
$('right').onclick=()=>scene?.rotate(18)
reduced.addEventListener('change',stop)
canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();offline()})
new ResizeObserver(()=>{if(scene)render()}).observe(canvas)
boot()
