'use strict';
const $ = (id) => document.getElementById(id),
  kinds = { state: 'State ID', driver: 'Driver license', social: 'Social Security card' },
  tabs = { desk: 'Overview', stations: 'Locations', journal: 'Activity' };
const enc = (s) =>
  String(s ?? '').replace(
    /[&<>"']/g,
    (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c],
  );
const stamp = (t) =>
  new Date(t * 1000).toLocaleString('en-US', {
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    hour12: false,
  });
let db,
  tab = 'desk',
  mode = '',
  epoch = 0,
  busy = false,
  toastTimer;
async function call(route, body = {}) {
  const ctrl = new AbortController(),
    timer = setTimeout(() => ctrl.abort(), 12000);
  try {
    const r = await fetch(`https://${GetParentResourceName()}/${route}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
      signal: ctrl.signal,
    });
    if (!r.ok) throw Error('Service unavailable.');
    return await r.json();
  } finally {
    clearTimeout(timer);
  }
}
function toast(s) {
  $('status').textContent = s;
  $('status').hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => ($('status').hidden = true), 3600);
}
function close() {
  epoch++;
  booth.reset();
  mode = '';
  db = null;
  busy = false;
  $('view').replaceChildren();
  $('console').hidden = $('status').hidden = true;
  if ($('siteEditor').open) $('siteEditor').close('cancel');
  if ($('confirm').open) $('confirm').close('cancel');
}
function ask(title, detail, value) {
  const d = $('confirm'),
    input = $('entry');
  $('question').textContent = title;
  $('detail').textContent = detail;
  input.hidden = value === undefined;
  input.required = !input.hidden;
  input.value = value ?? '';
  d.returnValue = 'cancel';
  d.showModal();
  (input.hidden ? $('yes') : input).focus();
  return new Promise((resolve) =>
    d.addEventListener(
      'close',
      () => resolve(d.returnValue === 'yes' ? (input.hidden ? true : input.value.trim()) : false),
      { once: true },
    ),
  );
}
async function admin(a) {
  const ticket = epoch;
  busy = true;
  try {
    const r = await call('studioAdmin', { revision: db.revision, ...a });
    if (epoch !== ticket) return;
    if (!r?.ok) {
      toast(r?.error || 'Action incomplete.');
      return;
    }
    db = r;
    renderStudio(db, tab);
    if (a.op !== 'read') toast('Completed');
  } finally {
    if (epoch === ticket) busy = false;
  }
}
async function action(a, key) {
  if (a === 'close') {
    await call('studioClose');
    return;
  }
  if (busy) return;
  if (mode !== 'admin') return;
  if (a === 'refresh') return admin({ op: 'read' });
  const st = [db.shop, ...Array.from(db.stations || [])].find(s => s?.id===key);
  if (a==='configure' && st) {
    const dialog=$('siteEditor'), f=$('siteForm').elements, blip=st.blip;
    f.siteName.value=st.name;
    for(const k of ['x','y','z','h']) f[k].value=st.pos[k];
    for(const k of ['enabled','shortRange']) f[k].checked=blip[k];
    for(const k of ['label','sprite','colour','scale']) f[k].value=blip[k];
    dialog.returnValue='cancel';dialog.showModal();$('cancelSite').onclick=()=>dialog.close('cancel');
    await new Promise(resolve=>dialog.addEventListener('close',resolve,{once:true}));
    if(dialog.returnValue!=='yes' || !db) return;
    const pos=Object.fromEntries(['x','y','z','h'].map(k=>[k,f[k].valueAsNumber]));
    return admin({op:a,station:key,name:f.siteName.value.trim(),pos,blip:{enabled:f.enabled.checked,shortRange:f.shortRange.checked,label:f.label.value.trim(),sprite:f.sprite.valueAsNumber,colour:f.colour.valueAsNumber,scale:f.scale.valueAsNumber}});
  }
  if (a==='issue') {
    const p=Array.from(db.players||[]).find(p=>p.id===Number($('who').value)),kind=$('kind').value;
    if (!p) return;
    if (await ask('Confirm issue', `${p.name} · ${kinds[kind]}`))
      return admin({ op: 'issue', cid: p.cid, target: p.id, kind });
    return;
  }
  if (a === 'create' || a === 'rename') {
    const name = await ask(
      a === 'create' ? 'Add office' : 'Rename office',
      a === 'create' ? 'Set the registrar to your position and heading.' : 'Enter a new location name.',
      st?.name || '',
    );
    if (name) return admin({ op: a, station: key, name });
    return;
  }
  if (st && ['move', 'toggle', 'delete'].includes(a)) {
    const verb =
      a === 'move'
        ? 'Move here'
        : a === 'toggle'
          ? st.active
            ? 'Pause service'
            : 'Resume service'
          : 'Remove office';
    if (await ask(verb, st.name)) return admin({ op: a, station: key });
  }
}
const navigation = mountWalletNavigation(document.querySelector('header nav'),id=>{
  if(!db||busy)return;
  tab=id;renderStudio(db,tab);
});
window.addEventListener('pagehide',()=>navigation.destroy(),{once:true});
document.addEventListener('click', (e) => {
  const b = e.target.closest('button');
  if (!b) return;
  if (b.dataset.tab && !b.closest('nav') && db && !busy) {
    tab = b.dataset.tab;
    renderStudio(db, tab);
  }
  if (b.dataset.act)
    action(b.dataset.act, b.dataset.key).catch(() => toast('Service unavailable, try again.'));
});
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && mode && !document.querySelector('dialog[open]')) {
    e.preventDefault();
    call('studioClose').catch(() => {});
  }
});
window.addEventListener('message', ({ data }) => {
  if (!['admin','dialogue','live','proof','exposing','developing','close'].includes(data?.studio)) return;
  close();
  mode = data.studio;
  if (mode === 'admin') {
    db = data.data;
    tab = 'desk';
    $('console').hidden = false;
    renderStudio(db, tab);
  } else if (mode !== 'close') booth.show(mode,data.data); else mode='';
});
