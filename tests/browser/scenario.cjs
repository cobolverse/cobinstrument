// SPDX-License-Identifier: MIT
// TC-PAGE-001 TC-PAGE-002 TC-PAGE-003 TC-PAGE-004 TC-PAGE-005
// TC-PAGE-006 TC-PAGE-007 TC-PAGE-008 TC-PAGE-009 TC-PAGE-010 TC-PAGE-011
module.exports=async({page,gpu,width,assert})=>{
  const text=s=>page.locator(s).innerText()
  assert(await page.locator('#play').isDisabled())
  assert.equal(await text('#stdout'),'PACKS 06')
  assert.match(await text('#span'),/1 measured/)
  await page.click('#original')
  assert.match(await text('#span'),/0 spans/)
  await page.click('#program')
  await page.click('#step');await page.click('#step')
  assert.match(await text('#focus'),/12–15/)
  await page.click('#expand')
  assert.match(await text('#bounds'),/ADD 1 TO PACKS/)
  await page.locator('#rightcode .added').first().click()
  assert.match(await text('#lookup'),/declarations/)
  await page.selectOption('#sample','1')
  assert.equal(await text('#stdout'),'FEE 11')
  assert.equal(await text('#counter'),'1 / 5')
  await page.selectOption('#sample','2')
  await page.click('#program')
  assert.match(await text('#lookup'),/CI-05 line=6/)
  assert.match(await text('#verb'),/DOCK/)
  await page.selectOption('#sample','0')
  if(gpu){
    const initial=await page.locator('#pin').boundingBox()
    const view=page.locator('#building')
    const bounds=await view.boundingBox()
    const center={x:initial.x+initial.width/2-bounds.x,
                  y:initial.y+initial.height*1.5-bounds.y}
    const rgb=async()=>page.evaluate(async encoded=>{
      const bitmap=await createImageBitmap(await (await fetch('data:image/png;base64,'+encoded)).blob())
      const canvas=document.createElement('canvas')
      canvas.width=bitmap.width;canvas.height=bitmap.height
      const ctx=canvas.getContext('2d')
      ctx.drawImage(bitmap,0,0)
      return [[2,2],[12,12],[.5*canvas.width,.5*canvas.height]].map(([x,y])=>
        Array.from(ctx.getImageData(x,y,1,1).data).slice(0,3))
    },(await view.screenshot()).toString('base64'))
    const swatches=await rgb()
    // Captured in-tree comparison points from the fixed SwiftShader
    // layout on Windows Chrome. Other platforms may use different fonts.
    const references={
      1440:{center:[348.77,149.47],rgb:[45,60,114,44,59,114,25,40,90]},
      390:{center:[133.77,125.14],rgb:[43,59,113,42,58,112,61,92,138]},
    }
    const ref=references[width]
    if(process.platform==='win32'){
      assert(Math.abs(center.x-ref.center[0])<=1&&Math.abs(center.y-ref.center[1])<=1)
      assert(swatches.flat().every((v,i)=>Math.abs(v-ref.rgb[i])<=4))
    }
    await page.click('#step')
    await view.click({position:center})
    assert.match(await text('#focus'),/10–17/)
    await page.evaluate(()=>window.scrollTo(0,0))
    await page.click('#right');await page.click('#reset')
    const reset=await page.locator('#pin').boundingBox()
    const again=await view.boundingBox()
    assert(Math.abs(initial.x-bounds.x-reset.x+again.x)<=1&&Math.abs(initial.y-bounds.y-reset.y+again.y)<=1)
    const now=await rgb()
    assert(now.flat().every((c,k)=>Math.abs(c-swatches.flat()[k])<=4))
    await page.evaluate(()=>document.querySelector('canvas').getContext('webgl2').getExtension('WEBGL_lose_context').loseContext())
  }
  await page.locator('#fallback').waitFor({state:'visible'})
  await page.locator('#fallback button').nth(2).click()
  assert.match(await text('#focus'),/12–15/)
  if(width===1440){
    await page.route('**/data/sorter.json',r=>r.fulfill({body:'{}'}))
    await page.reload()
    await page.waitForSelector('#error:not([hidden])')
    assert.match(await text('#error'),/Digest mismatch/)
    await page.unroute('**/data/sorter.json')
    await page.click('#retry')
    await page.waitForSelector('#workspace:not([hidden])')
    await page.emulateMedia({reducedMotion:'no-preference'})
    await page.click('#play')
    assert.equal(await text('#play'),'Pause')
    await page.emulateMedia({reducedMotion:'reduce'})
    await page.waitForSelector('#play:disabled')
  }
}
