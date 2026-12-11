'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const crypto = require('node:crypto');
const { createRequire } = require('node:module');
const sharp = createRequire('C:/Users/Ban/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/_pixivo_icon_tests.cjs')('sharp');
const { iosEntries, foregroundSvg } = require('../../tool/launcher_icons.cjs');
const root = path.resolve(__dirname, '../../..');
const res = 'pixivo/android/app/src/main/res';
const ios = 'pixivo/ios/Runner/Assets.xcassets/AppIcon.appiconset';
const evidence = 'artifacts/ui-implementation';
const read = name => fs.readFile(path.join(root, name));
const text = async name => (await read(name)).toString('utf8');
const hash = data => crypto.createHash('sha256').update(data).digest('hex').toUpperCase();
async function pixels(name) {
  const data = await read(name);
  return sharp(data).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
}
function pixel(r, x, y) { return [...r.data.subarray((y * r.info.width + x) * 4, (y * r.info.width + x) * 4 + 4)]; }
const imagePaths = async kind => (JSON.parse(await text(`${evidence}/app-icon-resource-manifest.json`))).outputs.filter(x => x.kind === kind);

test('iOS existing 19 catalog slots resolve to 15 correctly sized opaque public images', async () => {
  const catalog = JSON.parse(await text(`${ios}/Contents.json`));
  assert.equal(catalog.images.length, 19);
  assert.equal(iosEntries(catalog).length, 15);
  for (const e of catalog.images) {
    const png = await read(`${ios}/${e.filename}`);
    const m = await sharp(png).metadata();
    const expected = parseFloat(e.size) * parseInt(e.scale);
    assert.equal(m.width, expected); assert.equal(m.height, expected);
    assert.equal(m.hasAlpha, false, e.filename);
    assert.equal(png[25], 2, 'PNG RGB, no alpha channel');
  }
});

test('iOS marketing icon preserves full square blue corners without a baked system mask', async () => {
  const r = await pixels(`${ios}/Icon-App-1024x1024@1x.png`);
  assert.deepEqual([r.info.width,r.info.height], [1024,1024]);
  for (const [x,y] of [[0,0],[1023,0],[0,1023],[1023,1023],[608,472]]) assert.deepEqual(pixel(r,x,y),[47,107,255,255]);
  assert.notDeepEqual(pixel(r,280,520),[47,107,255,255]);
});

test('iOS small icons preserve a distinct stem, ring hole and gap at 20 through 180 pixels', async () => {
  for(const e of await imagePaths('ios_icon')) {
    if(e.pixels>180) continue;
    const r=await pixels(e.path),s=e.pixels/512;
    const hole=pixel(r,Math.floor(304*s),Math.floor(236*s));
    assert.ok(Math.abs(hole[0]-47)<12 && hole[2]>240,`${e.pixels} hole remains background`);
    const stem=pixel(r,Math.floor(140*s),Math.floor(260*s));
    assert.ok(stem[0]>170 && stem[1]>180,`${e.pixels} stem remains visible`);
    const gap=pixel(r,Math.round(183*s),Math.round(236*s));
    assert.ok(gap[0]<180,`${e.pixels} P/O gap remains open`);
  }
});

test('Android legacy densities remain 48dp and contain opaque unmasked B+ artwork', async () => {
  for(const [d,n] of Object.entries({mdpi:48,hdpi:72,xhdpi:96,xxhdpi:144,xxxhdpi:192})) {
    const r=await pixels(`${res}/mipmap-${d}/ic_launcher.png`);
    assert.equal(r.info.width,n);assert.equal(r.info.height,n);
    assert.deepEqual(pixel(r,0,0),[47,107,255,255]);
    assert.deepEqual(pixel(r,n-1,n-1),[47,107,255,255]);
    const m=await sharp(await read(`${res}/mipmap-${d}/ic_launcher.png`)).metadata();assert.equal(m.hasAlpha,false);
  }
});

test('Android foreground densities map to 108dp transparent layers with no background', async () => {
  for(const [d,n] of Object.entries({mdpi:108,hdpi:162,xhdpi:216,xxhdpi:324,xxxhdpi:432})) {
    const r=await pixels(`${res}/mipmap-${d}/ic_launcher_foreground.png`),s=n/108;
    assert.equal(r.info.width,n);assert.equal(r.info.height,n);
    for(const [x,y] of [[0,0],[n-1,n-1],[Math.floor((12+304*84/512)*s),Math.floor((12+236*84/512)*s)]]) assert.equal(pixel(r,x,y)[3],0);
    assert.ok(pixel(r,Math.floor((12+140*84/512)*s),Math.floor((12+260*84/512)*s))[3]>245);
  }
});

test('Adaptive foreground fits the 66dp safe circle at every supplied density', async () => {
  for(const e of await imagePaths('android_foreground')) {
    const r=await pixels(e.path),s=r.info.width/108;
    let count=0,max=0;
    for(let y=0;y<r.info.height;y++)for(let x=0;x<r.info.width;x++){
      if(pixel(r,x,y)[3]<128)continue;
      const radius=Math.hypot((x+.5)/s-54,(y+.5)/s-54);max=Math.max(radius,max);count++;
    }
    assert.ok(count>100);assert.ok(max<=33,`content radius ${max} dp`);
  }
});

test('Circle, rounded square and square 72dp OEM masks retain all visible logo pixels', async () => {
  const r=await pixels(`${res}/mipmap-xxxhdpi/ic_launcher_foreground.png`);
  for(const shape of ['circle','rounded-square','square']) {
    let clipped=0;
    for(let y=0;y<432;y++)for(let x=0;x<432;x++) {
      if(pixel(r,x,y)[3]<128)continue;
      const dx=Math.abs((x+.5)/4-54),dy=Math.abs((y+.5)/4-54);
      const inside=shape==='circle'?Math.hypot(dx,dy)<=36:shape==='square'?Math.max(dx,dy)<=36:
        Math.hypot(Math.max(0,dx-20),Math.max(0,dy-20))<=16;
      if(!inside)clipped++;
    }
    assert.equal(clipped,0,shape);
  }
});

test('Themed monochrome vector retains a transparent hole and the same optical placement', async () => {
  const xml=await text(`${res}/drawable/ic_launcher_monochrome.xml`);
  assert.match(xml,/android:width="108dp"/);assert.match(xml,/android:height="108dp"/);
  const tx=Number(/android:translateX="([^"]+)"/.exec(xml)[1]),ty=Number(/android:translateY="([^"]+)"/.exec(xml)[1]);
  const sx=Number(/android:scaleX="([^"]+)"/.exec(xml)[1]),sy=Number(/android:scaleY="([^"]+)"/.exec(xml)[1]);
  const paths=[...xml.matchAll(/<path\b([^>]+)\/>/g)].map(m=>{
    const d=/android:pathData="([^"]+)"/.exec(m[1])[1];
    return `<path d="${d}" fill="white" fill-rule="${m[1].includes('evenOdd')?'evenodd':'nonzero'}"/>`;
  }).join('');
  const mono=await sharp(Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="432" height="432" viewBox="0 0 108 108"><g transform="translate(${tx} ${ty}) scale(${sx} ${sy})">${paths}</g></svg>`)).ensureAlpha().raw().toBuffer();
  const fg=(await pixels(`${res}/mipmap-xxxhdpi/ic_launcher_foreground.png`)).data;
  let maxDelta=0,solidDifference=0,union=0;
  for(let i=3;i<mono.length;i+=4){
    maxDelta=Math.max(maxDelta,Math.abs(mono[i]-fg[i]));
    if(mono[i]>=128 || fg[i]>=128)union++;
    if((mono[i]>=128)!==(fg[i]>=128))solidDifference++;
  }
  assert.ok(maxDelta<=16,`material edge compositing alpha delta ${maxDelta}`);
  assert.ok(solidDifference/union<.001,`solid silhouette mismatch ${solidDifference}/${union}`);
  assert.equal(tx+261*sx,54+5*84/512);assert.equal(ty+264*sy,54+8*84/512);
});

test('API26 and API33 definitions resolve colored layers and restrict theme layer to API33', async () => {
  const old=await text(`${res}/mipmap-anydpi-v26/ic_launcher.xml`),modern=await text(`${res}/mipmap-anydpi-v33/ic_launcher.xml`);
  for(const xml of [old,modern]){
    assert.match(xml,/<background android:drawable="@color\/ic_launcher_background"/);
    assert.match(xml,/<foreground android:drawable="@mipmap\/ic_launcher_foreground"/);
  }
  assert.doesNotMatch(old,/<monochrome/);
  assert.match(modern,/<monochrome android:drawable="@drawable\/ic_launcher_monochrome"/);
  assert.match(await text(`${res}/values/launcher_icon_colors.xml`),/>#2F6BFF<\/color>/);
});

test('Catalog parser rejects traversal and non-icon output paths using synthetic input', () => {
  for(const filename of ['../../private.png','C:/elsewhere/icon.png','icon.png','Icon-App-20x20@2x.png/else']){
    assert.throws(()=>iosEntries({images:[{size:'20x20',scale:'2x',idiom:'iphone',filename}]}));
  }
});

test('Catalog parser rejects non-square, fractional pixel and unrecognized variant requests', () => {
  for(const e of [
    {size:'20x24',scale:'2x',idiom:'iphone',filename:'Icon-App-20x24@2x.png'},
    {size:'83.5x83.5',scale:'1x',idiom:'ipad',filename:'Icon-App-83.5x83.5@1x.png'},
    {size:'20x20',scale:'2x',idiom:'unexpected',filename:'Icon-App-20x20@2x.png'},
    {size:'20x20',scale:'3x',idiom:'iphone',filename:'Icon-App-20x20@2x.png'},
  ])assert.throws(()=>iosEntries({images:[e]}));
});

test('Foreground derivation refuses unknown geometry or external image/script references', async () => {
  const source=await text('design-refs/app-icons/3c-v12/pixivo-3c-finish-blue.svg');
  assert.throws(()=>foregroundSvg(source.replace('x="106"','x="107"')));
  assert.throws(()=>foregroundSvg(source.replace('</svg>','<image href="https://example.invalid/synthetic.png"/></svg>')));
  assert.throws(()=>foregroundSvg(source.replace('</svg>','<script>synthetic</script></svg>')));
});

test('Approved source and original iOS catalog remain byte-identical to generation inputs', async () => {
  const manifest=JSON.parse(await text(`${evidence}/app-icon-resource-manifest.json`));
  assert.equal(hash(await read(manifest.source)),manifest.sourceSha256);
  assert.equal(hash(await read(`${ios}/Contents.json`)),manifest.catalogSha256);
  const regenerated=foregroundSvg(await text(manifest.source));
  assert.equal(await text(`${evidence}/app-icon-adaptive-foreground.svg`),regenerated);
});

test('Twenty overwritten public icons have exact recoverable originals and 29 resources are intact', async () => {
  const manifest=JSON.parse(await text(`${evidence}/app-icon-resource-manifest.json`));
  assert.equal(manifest.outputs.length,29);
  let originals=0;
  for(const e of manifest.outputs){
    assert.equal(hash(await read(e.path)),e.sha256);
    if(e.priorSha256){assert.equal(hash(await read(`${evidence}/app-icon-originals/${e.path}`)),e.priorSha256);originals++;}
  }
  assert.equal(originals,20);
});

test('Existing Android launcher reference and Pixivo label remain connected without alternate identity', async () => {
  const manifest=await text('pixivo/android/app/src/main/AndroidManifest.xml');
  assert.match(manifest,/android:icon="@mipmap\/ic_launcher"/);
  assert.match(manifest,/android:label="Pixivo"/);
  assert.doesNotMatch(manifest,/Povori|android:roundIcon/);
});
