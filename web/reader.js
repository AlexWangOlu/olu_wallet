const Q = (s) => document.querySelector(s),
  params = new URLSearchParams(location.search);
if (params.has("surface")) document.body.className = "surface";
let state = {},
  slot = 0,
  mode = "aim";
const host = typeof GetParentResourceName === "function" ? GetParentResourceName() : "olu_wallet";
const act = (op) =>
  fetch(
    `https://${host}/readerAction`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ op, mode, slot: Number(slot) }),
    },
  );
for (const k of [
  "F1",
  "↶",
  "≡",
  "↵",
  "F2",
  "Tab",
  "1",
  "2 ABC",
  "3 DEF",
  "*",
  "Menu",
  "4 GHI",
  "5 JKL",
  "6 MNO",
  "#",
  "↧",
  "7 PQRS",
  "8 TUV",
  "9 WXYZ",
  "0",
]) {
  const e = document.createElement("span");
  e.textContent = k;
  Q("#keys").append(e);
}
function paint() {
  const t = WalletUI.text,
    r = state.result || {},
    cards = Array.isArray(state.cards) ? state.cards : [],
    type = (k) =>
      ({
        driver: t("reader_driver_license"),
        state: t("reader_state_id"),
        social: t("reader_social_register"),
      })[k] || "—";
  document.documentElement.lang=state.zh?'zh-CN':'en';
  Q('header span').textContent=t("reader_sa_civil_index");Q('#ageLabel').textContent=t("reader_age");Q('#link b').textContent=t("reader_link");Q('#match b').textContent=t("reader_reg");
  Q("time").textContent =
    new Date().toLocaleDateString(state.zh?"zh-CN":"en-US", {
      month: "numeric",
      day: "numeric",
    }) +
    "  " +
    new Date().toTimeString().slice(0, 5);
  const photo=Q('#photo');const src=r.kind!=='social' && typeof r.portrait==='string' && r.portrait.length<=70000 && /^data:image\/jpeg;base64,[A-Za-z0-9+/=]+$/.test(r.portrait)?r.portrait:null;
  if(src){if(photo.getAttribute('src')!==src)photo.src=src;photo.hidden=false}else{photo.hidden=true;photo.removeAttribute('src')}
  const lcd = Q('#lcd'); lcd.dataset.status = r.status || 'idle';
  const instruction = mode === 'aim' ? t("reader_hold_right_mouse") : t("reader_select_a_document");
  const detail = mode === 'aim' ? t("reader_centre_the_card_in_the_frame") : t("reader_choose_a_card_below_then_scan");
  Q('#ledger').dataset.prompt=instruction;Q('#ledger').dataset.detail=detail;
  Q('[data-act=scan]').textContent=t("reader_scan");
  Q('#ledger').replaceChildren();
  for (const [k, v] of [
    [t("reader_holder"), r.name],
    [t("reader_document"), type(r.kind)],
    [t("reader_number"), r.number],
    [t("reader_dob"), r.birth],
    [t("reader_issued"), r.issued],
    [t("reader_index"), "SAN ANDREAS"],
  ]) {
    let l = document.createElement("div"),
      a = document.createElement("small"),
      b = document.createElement("b");
    l.className = "line";
    a.textContent = k;
    b.textContent = v || "—";
    l.append(a, b);
    if (k === t("reader_dob")) {
      const title = document.createElement("small"),
        expiry = document.createElement("b");
      title.className = "split";
      title.textContent = t("reader_exp");
      expiry.textContent = r.expiry || "—";
      l.append(title, expiry);
    }
    Q("#ledger").append(l);
  }
  let year = r.birth && /^(\d{4})-(\d\d)-(\d\d)$/.exec(r.birth),
    now = new Date(),
    age = year
      ? now.getFullYear() -
        Number(year[1]) -
        (now.toISOString().slice(5, 10) < r.birth.slice(5) ? 1 : 0)
      : null;
  Q("#age").textContent = age >= 0 && age !== null && age < 130 ? age : "—";
  Q("#band").textContent =
    {
      valid: t("reader_record_matched"),
      reject: t("reader_record_mismatch"),
      unknown: t("reader_no_registry_entry"),
      lost: t("reader_card_not_available"),
      reading: t("reader_reading_document"),
    }[r.status] || t("reader_reader_ready");
  Q("#match").className = { valid: "yes", reject: "no" }[r.status] || "";
  Q("#match").firstChild.nodeValue =
    { valid: "✓", reject: "×", unknown: "?" }[r.status] || "–";
  for (const [k, label] of Object.entries({
    aim: t("reader_presented_card"),
    inventory: t("reader_carried_card"),
    clear: t("reader_clear"),
    exit: t("reader_back"),
  })) {
    const b = Q(`[data-act=${k}]`);
    b.textContent = label;
    b.setAttribute("aria-pressed", mode === k);
  }
  Q("[data-act=aim]").disabled = state.presented === false;
  const list = Q("#list");
  list.replaceChildren();
  if (mode === "inventory" && cards.length) {
    const s = document.createElement("select");
    for (const c of cards)
      s.add(new Option(`#${c.slot}   ${type(c.kind)}`, c.slot));
    if (!cards.some((c) => c.slot == slot)) slot = cards[0].slot;
    s.value = slot;
    s.onchange = () => (slot = +s.value);
    list.append(s);
  } else
    list.textContent =
      mode === "aim"
        ? t("reader_hold_rmb_to_raise_release_to_lower")
        : t("reader_no_loose_documents");
  Q("[data-act=scan]").disabled = mode === "inventory" && !cards.length;
  Q("[data-act=scan]").ariaLabel = t("reader_scan");
}
window.addEventListener("message", ({ data: m }) => {
  if(m?.touch && params.has('surface')){const el=document.elementFromPoint(m.touch.u*innerWidth,m.touch.v*innerHeight);if(el?.tagName==='SELECT'){el.selectedIndex=(el.selectedIndex+1)%el.options.length;slot=+el.value}else el?.closest('button')?.click();return}
  if (m?.readerState) {
    state = m.readerState;
    if (state.mode) mode = state.mode;
    WalletUI.language(state.zh?"zh":"en").then(paint);paint();
  }
});
document.onclick = (e) => {
  const k = e.target.closest("button")?.dataset.act;
  if (!k) return;
  if (k === "inventory" || k === "aim") {
    mode = k;
    paint();
  } else act(k);
};
document.onkeydown = (e) => {
  if (params.has("surface") || e.repeat) return;
  if (e.key === "Escape") act("exit");
  if (e.key === "F1" || e.key === "F2") {
    e.preventDefault();
    mode = e.key === "F1" && state.presented !== false ? "aim" : "inventory";
    paint();
  }
  if (
    e.key === "Enter" &&
    !["SELECT", "BUTTON"].includes(e.target.tagName) &&
    !Q("[data-act=scan]").disabled
  )
    act("scan");
};
WalletUI.language('en').then(paint);
if (!params.has("surface") && window.parent !== window)
  parent.postMessage({ readerLoaded: true }, location.origin);

if (params.has("surface")) requestAnimationFrame(() => fetch(`https://${host}/readerReady`, { method: "POST", body: "{}" }).catch(() => {}));
