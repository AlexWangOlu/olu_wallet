// Validate the actual shipped resource, including CEF-relative and dynamic asset paths.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(process.env.WALLET_RESOURCE || path.join(__dirname, '..'));
const read = name => fs.readFileSync(path.join(root, name), 'utf8');
const manifest = read('fxmanifest.lua');
function entries(group) {
  const block = manifest.match(new RegExp(`^${group}\\s*\\{([^}]*)\\}`, 'm'));
  assert.ok(block, group); return [...block[1].matchAll(/'([^']+)'/g)].map(m => m[1]);
}
const assets = new Set();
for (const spec of entries('files')) {
  const dir = path.posix.dirname(spec), name = path.posix.basename(spec);
  const matches = fs.readdirSync(path.join(root,dir)).filter(file => name.startsWith('*.') ? file.endsWith(name.slice(1)) : file===name);
  assert.ok(matches.length, `Empty manifest pattern: ${spec}`);
  matches.forEach(file => assets.add(`${dir}/${file}`));
}
test('scripts load once, in the correct realm, from one level below the root', () => {
  const declared = new Set();
  for(const realm of ['shared','client','server']) for(const file of entries(realm+'_scripts')) {
    if(file.startsWith('@'))continue;
    assert.match(file,new RegExp(`^(?:${realm}|config)/[^/]+$`));
    assert.ok(fs.statSync(path.join(root,file)).isFile());assert.ok(!declared.has(file));declared.add(file);
  }
  for(const dir of ['client','server','shared','config']) for(const file of fs.readdirSync(path.join(root,dir))) {
    if (/\.(lua|js)$/.test(file))assert.ok(declared.has(`${dir}/${file}`),file);
  }
  assert.ok(![...assets].some(p=>p.startsWith('server/')));
});
test('all NUI entry points, local scripts and styles are in the client pack', () => {
  assert.ok(assets.has(manifest.match(/^ui_page '([^']+)'/m)[1]));
  for(const file of [...assets].filter(f=>f.endsWith('.html'))) {
    const html=read(file),base=path.posix.join(path.posix.dirname(file),html.match(/<base href="([^"]+)"/i)?.[1]||'');
    for(const m of html.matchAll(/<(?:script|link)\b[^>]*(?:src|href)="([^"]+)"/gi))assert.ok(assets.has(path.posix.join(base,m[1])),`${file}: ${m[1]}`);
  }
  for(const file of ['web/peer.html','web/cover.html','web/press.html','docs/index.html'])assert.ok(assets.has(file));
});
test('every style and stock sticker resolves without a network request',()=>{
  const styles=JSON.parse(read('shared/styles.json')),palette=Object.values(JSON.parse(read('shared/palette.json')));
  assert.equal(Object.keys(styles).length,8);
  for(const [key,s] of Object.entries(styles)){
    for(const f of [`images/${key}.png`,`web/meshes/${key}.mesh`,`web/textures/${key}.webp`,`web/textures/${key}-grain.png`,`web/textures/${key}-trim.png`])assert.ok(assets.has(f),f);
    palette.push(s.color,s.lining);
  }
  for(const color of new Set(palette))assert.ok(assets.has(`web/textures/dye-${color}.png`),color);
  for(const sticker of JSON.parse(read('shared/street.json')))assert.ok(assets.has(`web/stickers/${sticker.id}.png`),sticker.id);
});
