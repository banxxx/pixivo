'use strict';

// Offline, explicit inputs only. Never load project configuration, environment
// files, signing material, account state or arbitrary module paths.
const fs = require('node:fs/promises');
const path = require('node:path');
const crypto = require('node:crypto');
const { createRequire } = require('node:module');
const runtimeRequire = createRequire('C:/Users/Ban/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/_pixivo_icons.cjs');
const sharp = runtimeRequire('sharp');
const root = path.resolve(__dirname, '../..');
const res = 'pixivo/android/app/src/main/res';
const ios = 'pixivo/ios/Runner/Assets.xcassets/AppIcon.appiconset';
const artifact = 'artifacts/ui-implementation';
const densities = Object.freeze({ mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 });
const adaptive = Object.freeze({ layerDp: 108, artworkDp: 84, insetDp: 12, safeRadiusDp: 33 });
const background = '#2F6BFF';
const stemPath = 'M140 132 A34 34 0 0 1 174 166 V370 A34 34 0 0 1 106 370 V166 A34 34 0 0 1 140 132 Z';
const ringPath = 'M416 236 A112 112 0 1 1 192 236 A112 112 0 1 1 416 236 Z M364 236 A60 60 0 1 0 244 236 A60 60 0 1 0 364 236 Z';
const digest = data => crypto.createHash('sha256').update(data).digest('hex').toUpperCase();

function iosEntries(catalog) {
  if (!Array.isArray(catalog.images)) throw new Error('Missing public icon catalog images');
  const files = new Map();
  for (const image of catalog.images) {
    if (!['iphone', 'ipad', 'ios-marketing'].includes(image.idiom)) throw new Error('Unsupported icon idiom');
    if (!/^Icon-App-[0-9.]+x[0-9.]+@[123]x\.png$/.test(image.filename ?? '')) throw new Error('Non-icon or unsafe output filename');
    const size = /^(\d+(?:\.\d+)?)x\1$/.exec(image.size ?? '');
    const scale = /^([123])x$/.exec(image.scale ?? '');
    if (!size || !scale) throw new Error('Invalid square icon size');
    const pixels = Number(size[1]) * Number(scale[1]);
    if (!Number.isInteger(pixels) || pixels < 16 || pixels > 1024) throw new Error('Invalid pixel size');
    if (image.filename !== `Icon-App-${image.size}@${image.scale}.png`) throw new Error('Filename/size mismatch');
    if (files.has(image.filename) && files.get(image.filename) !== pixels) throw new Error('Conflicting catalog entry');
    files.set(image.filename, pixels);
  }
  return [...files].map(([filename, pixels]) => ({ filename, pixels }));
}

function foregroundSvg(svg) {
  const backgroundRect = '<rect width="512" height="512" fill="#2F6BFF"/>';
  if (!svg.includes('viewBox="0 0 512 512"') || svg.split(backgroundRect).length !== 2 ||
      !svg.includes('data-part="p-stem" x="106" y="132" width="68" height="272" rx="34"') ||
      !svg.includes('fill-rule="evenodd"')) throw new Error('Unexpected approved B+ source');
  if (/<(?:image|script|foreignObject)\b|(?:href|src)\s*=|<!ENTITY|<!DOCTYPE/i.test(svg)) throw new Error('Non-self-contained icon source');
  const body = svg.replace(/^<svg[^>]*>/, '').replace(/<\/svg>\s*$/, '').replace(backgroundRect, '');
  return `<svg xmlns="http://www.w3.org/2000/svg" width="108" height="108" viewBox="0 0 108 108"><g transform="translate(12 12) scale(${84 / 512})">${body}</g></svg>\n`;
}

function monochromeSvg() {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="108" height="108" viewBox="0 0 108 108"><g transform="translate(12 12) scale(${84 / 512})" fill="#FFFFFF"><path d="${stemPath}"/><path d="${ringPath}" fill-rule="evenodd"/></g></svg>\n`;
}

function adaptiveXml(monochrome = false) {
  return `<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n    <background android:drawable="@color/ic_launcher_background" />\n    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n${monochrome ? '    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />\n' : ''}</adaptive-icon>\n`;
}

function monochromeXml() {
  return `<?xml version="1.0" encoding="utf-8"?>\n<vector xmlns:android="http://schemas.android.com/apk/res/android"\n    android:width="108dp" android:height="108dp"\n    android:viewportWidth="108" android:viewportHeight="108">\n    <group android:translateX="12" android:translateY="12"\n        android:scaleX="${84 / 512}" android:scaleY="${84 / 512}">\n        <path android:fillColor="#FFFFFFFF" android:pathData="${stemPath}" />\n        <path android:fillColor="#FFFFFFFF" android:fillType="evenOdd"\n            android:pathData="${ringPath}" />\n    </group>\n</vector>\n`;
}

async function generate() {
  const source = 'design-refs/app-icons/3c-v12/pixivo-3c-finish-blue.svg';
  const sourceBytes = await fs.readFile(path.join(root, source));
  const catalogPath = `${ios}/Contents.json`;
  const catalogBytes = await fs.readFile(path.join(root, catalogPath));
  const icons = iosEntries(JSON.parse(catalogBytes));
  const foreground = foregroundSvg(sourceBytes.toString('utf8'));
  const outputs = [];
  const baselinePath = path.join(root, artifact, 'app-icon-original-state.json');
  let baseline = null;
  try { baseline = JSON.parse(await fs.readFile(baselinePath, 'utf8')); }
  catch (error) { if (error.code !== 'ENOENT') throw error; }
  async function stage(relative, data, kind, pixels) {
    const target = path.join(root, relative);
    let before = null;
    try { before = await fs.readFile(target); } catch (error) { if (error.code !== 'ENOENT') throw error; }
    const originalRecord = baseline?.files.find(file => file.path === relative);
    if (baseline && !originalRecord) throw new Error('Output missing from saved public-resource baseline');
    if (before !== null && baseline === null) {
      const original = path.join(root, artifact, 'app-icon-originals', relative);
      await fs.mkdir(path.dirname(original), { recursive: true });
      try { await fs.writeFile(original, before, { flag: 'wx' }); } catch (error) { if (error.code !== 'EEXIST') throw error; }
    }
    await fs.mkdir(path.dirname(target), { recursive: true });
    if (before === null || !before.equals(data)) await fs.writeFile(target, data);
    outputs.push({ path: relative, kind, pixels: pixels ?? null, bytes: data.length, sha256: digest(data),
      priorSha256: originalRecord ? originalRecord.priorSha256 : before && digest(before) });
  }
  for (const [density, scale] of Object.entries(densities)) {
    const legacySize = 48 * scale;
    const legacy = await sharp(sourceBytes).resize(legacySize, legacySize).removeAlpha().png().toBuffer();
    await stage(`${res}/mipmap-${density}/ic_launcher.png`, legacy, 'android_legacy', legacySize);
    const foregroundSize = 108 * scale;
    const layer = await sharp(Buffer.from(foreground)).resize(foregroundSize, foregroundSize).png().toBuffer();
    await stage(`${res}/mipmap-${density}/ic_launcher_foreground.png`, layer, 'android_foreground', foregroundSize);
  }
  for (const icon of icons) {
    const data = await sharp(sourceBytes).resize(icon.pixels, icon.pixels).removeAlpha().png().toBuffer();
    await stage(`${ios}/${icon.filename}`, data, 'ios_icon', icon.pixels);
  }
  await stage(`${res}/values/launcher_icon_colors.xml`, Buffer.from(`<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">${background}</color>\n</resources>\n`), 'android_colors');
  await stage(`${res}/mipmap-anydpi-v26/ic_launcher.xml`, Buffer.from(adaptiveXml()), 'android_adaptive_api26');
  await stage(`${res}/mipmap-anydpi-v33/ic_launcher.xml`, Buffer.from(adaptiveXml(true)), 'android_adaptive_api33');
  await stage(`${res}/drawable/ic_launcher_monochrome.xml`, Buffer.from(monochromeXml()), 'android_monochrome');
  await fs.writeFile(path.join(root, artifact, 'app-icon-adaptive-foreground.svg'), foreground);
  await fs.writeFile(path.join(root, artifact, 'app-icon-adaptive-monochrome.svg'), monochromeSvg());
  const report = { schemaVersion: 1, source, sourceSha256: digest(sourceBytes), catalogPath, catalogSha256: digest(catalogBytes),
    artwork: { stem: [106, 132, 68, 272, 34], ring: [304, 236, 112, 60], opticalBoundsCenter: [261, 264] },
    adaptive, outputs, boundary: 'Resources only. Public catalog/manifest preserved. No signing, native build, production main, private config or account data.' };
  if (baseline === null) await fs.writeFile(baselinePath, JSON.stringify({ schemaVersion: 1,
    files: outputs.map(({ path, priorSha256 }) => ({ path, priorSha256 })) }, null, 2) + '\n', { flag: 'wx' });
  await fs.writeFile(path.join(root, artifact, 'app-icon-resource-manifest.json'), JSON.stringify(report, null, 2) + '\n');
  return report;
}

module.exports = { iosEntries, foregroundSvg, monochromeSvg, adaptiveXml, monochromeXml, adaptive, densities, generate };
if (require.main === module) {
  generate().then(r => console.log(JSON.stringify({ outputs: r.outputs.length, adaptive: r.adaptive })))
    .catch(error => { console.error(error); process.exitCode = 1; });
}
