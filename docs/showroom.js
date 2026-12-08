// The showroom uses the shipped meshes, cover painter and picking code. Nothing is saved.
const $ = id => document.getElementById(id);
const order = ['saddle', 'nocturne', 'fern', 'relay', 'facet', 'letter', 'lune', 'loom'];
let catalogue, finish, opened, armed, heading;
const notice = message => { $('status').textContent = message; };
function arm(on) {
  armed = on;
  $('sticker').setAttribute('aria-pressed', String(on));
}
function flip() {
  PressView.flip(); opened = !opened;
  $('flip').textContent = opened ? 'Close wallet' : 'Open wallet';
}
function projectSticker() {
  if (!armed) return null;
  return { index: 0, size: 29, angle: -8, commit(part, grid, moving) {
    finish.layers[0] = { id: 'sp274693', part, grid };
    if (!moving) { arm(false); notice('Kickflip Kid applied. Drag to see it from the side.'); }
  }};
}
async function load() {
  const key = $('styles').value, style = catalogue[key];
  $('controls').disabled = $('styles').disabled = true;
  arm(false); opened = false; heading = -1.24;
  $('flip').textContent = 'Open wallet'; $('foil').setAttribute('aria-pressed', 'false');
  $('plate').textContent = `STUDY ${String(order.indexOf(key) + 1).padStart(2, '0')} / 08`;
  finish = { _style: { ...style, key }, outer: style.color, inner: style.lining,
    text: '', x: 67, y: 89, size: 8, font: 'serif', ink: 'gold', stickers: [], layers: [] };
  try {
    await PressView.open($('model'), key, finish, projectSticker, notice, { armed: () => armed });
    $('controls').disabled = false; notice('Finish studies are local to this preview.');
  } catch { notice('3D preview unavailable. The motion catalogue below shows every mechanism.'); }
  finally { $('styles').disabled = false; }
}
$('flip').onclick = () => { arm(false); flip(); };
$('turn').onclick = () => PressView.angle(heading += Math.PI / 4, .9);
$('cover').onclick = () => { if (opened) flip(); PressView.faceCover(); };
$('foil').onclick = () => {
  $('cover').click(); finish.text = finish.text ? '' : 'olu wallet'; PressView.refresh();
  $('foil').setAttribute('aria-pressed', String(Boolean(finish.text)));
  notice(finish.text ? 'Gold foil applied to the outer cover.' : 'Foil removed.');
};
$('sticker').onclick = () => {
  $('cover').click(); arm(!armed); notice(armed ? 'Click or tap a panel to place the Kickflip Kid sticker.' : 'Placement cancelled.');
};
$('reset').onclick = load;
$('styles').onchange = load;
(async () => {
  try {
    const response = await fetch('../shared/styles.json');
    if (!response.ok) throw Error(); catalogue = await response.json();
    for (const key of order) $('styles').add(new Option(catalogue[key].label, key));
    await load();
  } catch { notice('Catalogue unavailable. Use the motion catalogue below.'); }
})();
