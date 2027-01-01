// SPDX-License-Identifier: MIT
import {createEngine, createCast, loadSources} from './engine/src/cob3d.js'

// Each module has a six-sided shell. Its positive faces face our camera.
function box(material) {
  const faces = []
  const point = i => [1,2,4].map(mask => (mask&i ? .5 : -.5))
  for (const [a,b,c,d] of [[1,3,7,5],[4,6,2,0],[2,6,7,3],
                           [4,0,1,5],[5,7,6,4],[0,2,3,1]]) {
    for (const side of [[a,b,c],[a,c,d]]) faces.push([...side.map(point),material,1])
  }
  return faces
}
const deep=[.025,.055,.16], blue=[.09,.23,.68], trim=[.18,.41,.96]
const mint=[.31,1,.77], wire=[.14,.71,1], petal=[1,.45,.24]
export async function createBuilding(canvas,sim,choose) {
  const sources=await loadSources()
  const engine=await createEngine(canvas,{sources, ground:false, sky:false, antialias:true, pixelRatio:1.5})
  const cast=createCast({1:box(1),2:box(4)},[{name:'FLOOR',shape:0,cap:280}],{forms:true})
  engine.stage.hold(cast.held())
  engine.build(cast.passes(sources))
  let camera=31,current,point=null
  const add=(id,x,y,z,w,h,d,tint,shape=1)=>{
    if (!cast.put('FLOOR',[x,y,z],{id,stretch:[w,h,d],shape,tint})) throw Error('Room limit')
  }
  function draw(sample,selected,instrumented) {
    current=[sample,selected,instrumented]
    const split=!!sample.diagnostic, n=sample.ranges.length
    const centers=[]
    cast.clear()
    add(-1,0,-1.4,0,140,.1,140,[.019,.031,.085])
    for(let i=-12;i<=12;i++) {
      add(-1,i*1.6,-1.335,0,.02,.02,44,[.05,.105,.205])
      add(-1,0,-1.335,i*1.6,44,.02,.02,[.05,.105,.205])
    }
    const floor=(x,width,id)=>{
      add(id,x,-.43,0,width,1,6.5,deep)
      add(id,x,-.59,0,width+.08,.055,6.58,trim,2)
      add(id,x,.04,0,width+.12,.18,6.6,blue)
      add(id,x,.14,0,width,.04,6.5,[.10,.19,.46])
      add(id,x,1.28,-3.17,width,2.25,.14,blue)
      add(id,x,2.42,-3.17,width+.08,.09,.22,wire,2)
      for(let i=-width/2+.3;i<width/2;i+=.53) {
        add(id,x+i,1.3,-3.06,.31,1.46,.04,[.065,.128,.42])
        add(id,x+i,.42,-3.04,.31,.035,.05,trim,2)
      }
      for(const side of [-1,1]) {
        add(id,x+side*(width/2-.09),.4,3.1,.06,.6,.07,trim)
        add(id,x+side*(width/2-.09),.79,0,.12,1.3,6.38,blue)
        add(id,x+side*(width/2-.09),1.47,0,.1,.08,6.4,wire,2)
      }
      if(instrumented) {
        for (const z of [-2.84,2.84]) add(id,x,.225,z,width-.4,.055,.065,mint,2)
        for (const dx of [-1,1]) add(id,x+dx*(width*.5-.2),.225,0,.065,.055,5.68,mint,2)
      }
    }
    if(split) {
      floor(-3.55,4.1,0);floor(3.55,4.1,2)
      add(0,0,1,0,3.5,.18,1.1,blue)
      for(const z of [-.45,.45]) add(0,0,1.18,z,3.5,.11,.08,mint,2)
    } else floor(0,10.6,0)
    sample.ranges.forEach((r,i)=>{
      const depth=sample.ranges.filter(p=>p.start<r.start&&p.end>=r.end).length
      const [,px,pz,level]=sim(3,sample.path.length,1,i+1,depth)
      const x=split?(i<2?-3.55:3.55):px/10
      const z=split?(i%2?1.28:-1.28):pz/10
      const h=.28+level/10, lit=i===selected
      const color=lit?mint:(r.kind==='exit'?petal:r.kind==='loop'?wire:trim)
      add(i,x,.18+h/2,z,1.9,h,1.85,lit?[.05,.52,.49]:deep)
      add(i,x,.2+h,z,1.96,.1,1.92,color,lit?2:1)
      add(i,x,.27+h,z,1.73,.08,1.66,lit?[.05,.24,.23]:blue)
      for(let j=0;j<3;j++) {
        add(i,x-.72+j*.21,.25+h*.5,z+.94,.11,h*.52,.035,color,j===0?2:1)
        add(i,x-.15+j*.12,.32+h,z-.46+j*.32,1.08-j*.18,.04,.11,color,2)
      }
      if(lit) {
        for(const dz of [-1,1]) add(i,x,h+.37,z+dz*.95,1.95,.055,.06,mint,2)
        for(const dx of [-1,1]) add(i,x+dx*.95,h+.37,z,.06,.055,1.94,mint,2)
      }
      centers.push([x,h+.33,z])
    })
    engine.camera({lookAt:[0,.61,0],distance:canvas.clientWidth<500?20:15.7,
      yaw:camera,pitch:32,fov:42,drift:0,near:.2,far:150,now:true})
    engine.setLights([{kind:'sun',at:[.4,1,.58],tint:[.83,.93,1],power:2.6},
      {kind:'point',at:[-4,4,0],tint:[.27,.57,1],power:30,reach:14}])
    engine.begin(0)
    const pin=engine.pin(centers[selected])
    const hit=point?engine.pick(cast,...point,{slack:3}):null
    point=null
    engine.end(cast.values())
    const label=document.querySelector('#pin')
    label.style.left=pin.x+'px'
    label.style.top=pin.y+'px'
    label.hidden=!pin.inside
    label.textContent='L'+sample.ranges[selected].start
    if(hit&&hit.id>=0) choose(hit.id)
  }
  canvas.onclick=e=>{point=[e.offsetX,e.offsetY];draw(...current)}
  return { draw, rotate(d){camera=d?camera+d:31;if(current)draw(...current)} }
}
