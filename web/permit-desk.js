"use strict";
const $ = (id) => document.getElementById(id),
  el = (tag, text) =>
    Object.assign(document.createElement(tag), { textContent: text ?? "" });
const T = (k) => words["permit_" + k] || k,
  F = ["name", "birth", "serial", "issued", "expires", "title"];
let words = {},
  lang,
  viewer,
  players = [],
  types = [],
  mine = [],
  d,
  meta,
  sel = -1,
  dirty = false,
  busy = false,
  history = [];
const images = new Map(),
  art = new Map(),
  card = $("card");
const rpc = async (op, args = {}) => {
  const r = await fetch(
    `https://${typeof GetParentResourceName === "function" ? GetParentResourceName() : "olu_wallet"}/permitDesk`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ op, ...args }),
    },
  );
  const v = await r.json();
  if (!v?.ok) throw Error(T(v?.error || "service"));
  return v;
};
function msg(s) {
  $("message").textContent = s;
}
function action(fn) {
  return async (...args) => {
    if (busy) return;
    busy = true;
    document.body.classList.add("pending");
    try {
      await fn(...args);
    } catch (e) {
      msg(e.message);
    } finally {
      busy = false;
      document.body.classList.remove("pending");
    }
  };
}
function confirmAction(title, detail) {
  const c = $("confirm");
  c.querySelector("h3").textContent = title;
  c.querySelector("p").textContent = detail;
  c.returnValue = "cancel";
  return new Promise((ok) => {
    c.addEventListener("close", () => ok(c.returnValue === "yes"), {
      once: true,
    });
    c.showModal();
  });
}
function options(s, choices, value) {
  s.replaceChildren(...choices.map(([v, n]) => new Option(n, v)));
  if (value !== undefined) s.value = value;
}
const values = () =>
  viewer
    ? d?.record || {}
    : {
        name: "Mara Vega",
        birth: "1998-04-12",
        serial: "LS-00002164",
        issued: "2026-05-08",
        expires: "2027-05-08",
        title: d.title,
      };
function paint() {
  if (!d) return;
  PermitRender(card, d, values(), images, paint);
  const l = d.layers[sel],
    s = $("selection");
  s.hidden = !l || viewer;
  if (l)
    Object.assign(s.style, {
      left: l.x / 10 + "%",
      top: l.y / 6.25 + "%",
      width: l.w / 10 + "%",
      height: l.h / 6.25 + "%",
    });
}
function remember() {
  history.push(JSON.stringify(d));
  if (history.length > 40) history.shift();
  dirty = true;
  msg(T("unsaved"));
}
function listLayers() {
  const root = $("layers");
  root.replaceChildren();
  d.layers.forEach((l, i) => {
    const b = el(
      "button",
      { text: "T", photo: "◩", image: "▧", field: "ƒ", rect: "■" }[l.type] +
        "  " +
        String(i + 1).padStart(2, "0") +
        "   " +
        (l.type === "text"
          ? l.value
          : l.type === "field"
            ? T(l.value)
            : T(l.type)),
    );
    b.setAttribute("aria-pressed", i === sel);
    b.onclick = () => choose(i);
    root.prepend(b);
  });
}
function choose(i) {
  sel = i;
  listLayers();
  inspector();
  paint();
}
function inspector() {
  const root = $("props");
  root.replaceChildren();
  const l = d.layers[sel];
  if (!l) {
    root.textContent = T("pick");
    return;
  }
  const field = (key, input, apply, container = root) => {
    const label = el("label");
    label.append(el("span", T(key)), input);
    container.append(label);
    input.onfocus = () => {
      input._captured = false;
    };
    input.oninput = () => {
      if (!input._captured) {
        remember();
        input._captured = true;
      }
      apply();
      paint();
      listLayers();
    };
    return input;
  };
  if (l.type === "text") {
    const e = el("input");
    e.value = l.value;
    e.maxLength = 64;
    field("text", e, () => (l.value = e.value));
  }
  if (l.type === "field") {
    const e = el("select");
    options(
      e,
      F.map((k) => [k, T(k)]),
      l.value,
    );
    field("field", e, () => (l.value = e.value));
  }
  const coords = el("div");
  coords.className = "metrics";
  root.append(coords);
  for (const k of ["x", "y", "w", "h"]) {
    const e = el("input");
    e.type = "number";
    e.value = l[k];
    e.id = "metric-" + k;
    field(
      k,
      e,
      () => {
        const limit = {
          x: 1000 - l.w,
          y: 604 - l.h,
          w: 1000 - l.x,
          h: 604 - l.y,
        };
        l[k] = Math.max(
          k === "w" || k === "h" ? 10 : 0,
          Math.min(limit[k], Math.round(+e.value || 0)),
        );
      },
      coords,
    );
    e.onblur = () => (e.value = l[k]);
  }
  if (l.type === "text" || l.type === "field") {
    const f = el("select");
    options(
      f,
      ["sans", "serif", "mono"].map((k) => [k, T(k)]),
      l.font,
    );
    field("font", f, () => (l.font = f.value));
    const e = el("input");
    e.type = "number";
    e.min = 8;
    e.max = 110;
    e.value = l.size;
    field(
      "size",
      e,
      () => (l.size = Math.min(110, Math.max(8, Math.round(+e.value || 8)))),
    );
    const bold = el("input");
    bold.type = "checkbox";
    bold.checked = l.bold;
    field("bold", bold, () => (l.bold = bold.checked));
  }
  if (!["image", "photo"].includes(l.type)) {
    const e = el("input");
    e.type = "color";
    e.value = l.color;
    field("ink", e, () => (l.color = e.value));
  }
  if (l.type === "photo" || l.type === "image") {
    const v = el("input");
    v.type = "range";
    v.min = 40;
    v.max = 160;
    v.value = l.light ?? 100;
    field("light", v, () => (l.light = +v.value));
  }
  const e = el("input");
  e.type = "range";
  e.min = 0;
  e.max = 100;
  e.value = l.opacity;
  field("opacity", e, () => (l.opacity = +e.value));
}
function reflect() {
  for (const k of ["key", "title", "days", "stock"]) $(k).value = d[k];
  $("key").disabled = !!meta.version;
  choose(-1);
}
function fresh() {
  meta = { version: 0, live: 0 };
  d = {
    key: "",
    title: T("untitled"),
    days: 365,
    stock: "licence",
    layers: [],
  };
  history = [];
  dirty = false;
  reflect();
  $("templates").value = "";
  msg(T("blank"));
}
function add(type, value) {
  if (d.layers.length >= 24) throw Error(T("limit"));
  remember();
  const offset = Math.min(95, d.layers.length * 9);
  d.layers.push({
    type,
    x: 45 + offset,
    y: 110 + offset,
    w: type === "photo" ? 195 : 380,
    h: type === "photo" ? 240 : type === "image" ? 160 : 48,
    color: type === "rect" ? "#354b47" : "#222a31",
    size: 28,
    opacity: 100,
    font: "sans",
    bold: false,
    value: value ?? (type === "field" ? "name" : T("text")),
  });
  choose(d.layers.length - 1);
}
// A municipal permit layout is optional; the default licence starter remains stock only.
$("arrange").onclick = action(async () => {
  if (d.layers.length && !(await confirmAction(T("arrange"), T("replace"))))
    return;
  remember();
  d.stock = "paper";
  d.layers = [];
  const put = (type, value, x, y, w, h, size, color, bold = false) =>
    d.layers.push({
      type,
      value,
      x,
      y,
      w,
      h,
      size,
      color,
      bold,
      font: "sans",
      opacity: 100,
    });
  put("rect", "", 0, 0, 1000, 89, 20, "#344940");
  put("field", "title", 28, 12, 936, 63, 40, "#fff9ed", true);
  put("rect", "", 0, 89, 1000, 53, 20, "#be9851");
  put(
    "text",
    "LOS SANTOS  /  COUNTY SERVICES",
    28,
    91,
    944,
    47,
    23,
    "#282822",
    true,
  );
  put("photo", "", 29, 164, 228, 298, 20, "#d7d7d2");
  const field = (key, y) => {
    put("text", T(key), 283, y, 170, 36, 20, "#455952", true);
    put("field", key, 464, y, 503, 36, 27, "#222a28");
  };
  field("serial", 178);
  field("name", 238);
  field("birth", 298);
  field("issued", 358);
  field("expires", 418);
  put("rect", "", 29, 490, 941, 2 + 8, 10, "#a89c7e");
  put("text", T("issuer"), 29, 515, 930, 53, 22, "#344940");
  reflect();
  msg(T("unsaved"));
});
const pt = (e) => {
  const b = card.getBoundingClientRect();
  return {
    x: ((e.clientX - b.left) * 1000) / b.width,
    y: ((e.clientY - b.top) * 625) / b.height,
  };
};
let drag;
function hitLayer(layers, p) {
  for (let i = layers.length - 1; i >= 0; i--) {
    const l = layers[i];
    if (p.x >= l.x && p.x <= l.x + l.w && p.y >= l.y && p.y <= l.y + l.h)
      return i;
  }
  return -1;
}
card.onpointerdown = (e) => {
  if (viewer || busy || !d || e.button !== 0) return;
  const p = pt(e);
  const selected = d.layers[sel];
  const resize =
    selected &&
    Math.abs(selected.x + selected.w - p.x) < 16 &&
    Math.abs(selected.y + selected.h - p.y) < 16;
  const i = resize ? sel : hitLayer(d.layers, p);
  choose(i);
  if (i >= 0) {
    drag = { id: e.pointerId, p, resize, l: { ...d.layers[i] } };
    card.setPointerCapture(e.pointerId);
  }
};
card.onpointermove = (e) => {
  if (!drag || drag.id !== e.pointerId) return;
  const p = pt(e),
    x = Math.round(p.x - drag.p.x),
    y = Math.round(p.y - drag.p.y);
  if (!drag.changed) {
    if (!x && !y) return;
    remember();
    drag.changed = true;
  }
  const l = d.layers[sel],
    o = drag.l;
  if (drag.resize) {
    l.w = Math.max(10, Math.min(1000 - o.x, o.w + x));
    l.h = Math.max(10, Math.min(604 - o.y, o.h + y));
  } else {
    l.x = Math.max(0, Math.min(1000 - o.w, o.x + x));
    l.y = Math.max(0, Math.min(604 - o.h, o.y + y));
  }
  for (const k of ["x", "y", "w", "h"]) $("metric-" + k).value = l[k];
  paint();
};
card.onlostpointercapture = () => (drag = null);
async function blob(id, op, args) {
  let raw = "",
    n;
  do {
    const r = await rpc(op, { ...args, id, offset: raw.length + 1 });
    if (!r.part || r.length > 70000 || (n && n !== r.length))
      throw Error(T("image_error"));
    n = r.length;
    raw += r.part;
  } while (raw.length < n);
  const img = new Image();
  img.src = raw;
  await img.decode();
  return img;
}
async function loadImages(op, args, photo) {
  images.clear();
  for (const id of new Set(
    d.layers.filter((l) => l.type === "image").map((l) => l.value),
  )) {
    if (!art.has(id)) art.set(id, await blob(id, op, args));
    images.set(id, art.get(id));
  }
  if (photo) images.set("photo", await blob("photo", op, args));
  paint();
}
async function load(key) {
  if (!key) {
    fresh();
    return;
  }
  if (viewer) {
    const rec = mine.find((r) => r.key === key);
    const args = { key, serial: rec.serial };
    const result = await rpc("view", args);
    d = result.layout;
    d.layers = Object.values(d.layers || {});
    d.record = {
      ...rec,
      issued: new Date(rec.issuedAt * 1000).toISOString().slice(0, 10),
      expires: new Date(rec.expiresAt * 1000).toISOString().slice(0, 10),
    };
    sel = -1;
    msg(T(rec.status));
    await loadImages("blob", args, result.photo);
    return;
  }
  const result = await rpc("load", { key });
  d = result.layout;
  d.layers = Object.values(d.layers || {});
  meta = result.meta;
  history = [];
  dirty = false;
  images.clear();
  reflect();
  msg(meta.live ? T("live") + " " + meta.live : T("draft"));
  await loadImages("art", {}, false);
}
async function refresh(key) {
  if (viewer) {
    mine = Object.values((await rpc("mine")).records || {});
    options(
      $("templates"),
      mine.map((r) => [r.key, r.title]),
    );
    if (mine.length) await load(mine[0].key);
    else {
      card.hidden = true;
      msg(T("none"));
    }
    return;
  }
  types = Object.values((await rpc("list")).templates || {});
  options(
    $("templates"),
    [["", T("new")], ...types.map((m) => [m.key, m.title])],
    key || "",
  );
}
async function store(op) {
  if (!/^[a-z][a-z0-9_]{1,31}$/.test(d.key)) throw Error(T("key_error"));
  if (!d.title.trim()) throw Error(T("name"));
  if (
    op === "publish" &&
    !(await confirmAction(T("publish"), d.title + " · " + d.key))
  )
    return;
  const r = await rpc(op, { key: d.key, base: meta.version, layout: d });
  meta = r.meta;
  dirty = false;
  await refresh(d.key);
  $("key").disabled = true;
  msg(op === "publish" ? T("live") + " " + meta.live : T("saved"));
}
async function manage(op) {
  if (!meta.live || dirty) throw Error(T("publish_first"));
  const p = players.find((v) => String(v.id) === $("holder").value);
  if (!p) throw Error(T("holder"));
  const args = { key: d.key, target: p.id, cid: p.cid, live: meta.live };
  const r = await rpc("status", args);
  if (op === "revoke" && !r.record) throw Error(T("missing"));
  if (!(await confirmAction(T(op), `${p.name} · ${d.title}`))) return;
  const v = await rpc(op, { ...args, serial: r.record?.serial });
  msg(T(v.record.status) + "  /  " + v.record.serial);
}
async function importFile(f) {
  if (!f) return;
  if (d.layers.length >= 24) throw Error(T("limit"));
  if (
    !["image/png", "image/jpeg", "image/webp"].includes(f.type) ||
    f.size > 4e6
  )
    throw Error(T("image_error"));
  const bm = await createImageBitmap(f);
  let raw;
  try {
    for (const max of [640, 480, 320, 200]) {
      const c = document.createElement("canvas"),
        s = Math.min(1, max / Math.max(bm.width, bm.height));
      c.width = Math.max(1, Math.round(bm.width * s));
      c.height = Math.max(1, Math.round(bm.height * s));
      const g = c.getContext("2d");
      g.drawImage(bm, 0, 0, c.width, c.height);
      raw =
        f.type === "image/jpeg"
          ? c.toDataURL("image/jpeg", 0.76)
          : c.toDataURL("image/png");
      if (raw.length <= 65536) break;
    }
  } finally {
    bm.close();
  }
  if (raw.length > 65536) throw Error(T("image_error"));
  let id;
  for (let i = 0; i < raw.length; i += 4096) {
    const r = await rpc("upload", {
      part: raw.slice(i, i + 4096),
      offset: i + 1,
      done: i + 4096 >= raw.length,
    });
    id = r.id;
  }
  const img = new Image();
  img.src = raw;
  await img.decode();
  images.set(id, img);
  art.set(id, img);
  add("image", id);
  const l = d.layers[sel];
  l.h = Math.min(
    604 - l.y,
    Math.max(10, Math.round((l.w * img.height) / img.width)),
  );
  choose(sel);
}
const exit = action(async () => {
  if (dirty && !(await confirmAction(T("discard"), d.title))) return;
  parent.postMessage({ permitExit: true }, location.origin);
});
$("exit").onclick = exit;
window.onkeydown = (e) => {
  if (e.key === "Escape" && !$("confirm").open) {
    e.preventDefault();
    exit();
  }
};
$("add").onclick = action(() => add($("addType").value));
$("import").onclick = () => $("file").click();
$("file").onchange = action(async () => {
  const f = $("file").files[0];
  $("file").value = "";
  await importFile(f);
});
for (const op of ["save", "publish"]) $(op).onclick = action(() => store(op));
for (const op of ["issue", "revoke"]) $(op).onclick = action(() => manage(op));
for (const k of ["key", "title", "days", "stock"])
  $(k).oninput = () => {
    if (busy || !d) return;
    remember();
    d[k] =
      k === "days"
        ? Math.max(1, Math.min(3650, Math.round(+$(k).value || 1)))
        : $(k).value;
    paint();
  };
$("templates").onchange = action(async () => {
  const key = $("templates").value;
  if (dirty && !(await confirmAction(T("discard"), d.title))) {
    $("templates").value = meta.version ? d.key : "";
    return;
  }
  await load(key);
});
$("new").onclick = action(async () => {
  if (!dirty || (await confirmAction(T("discard"), d.title))) fresh();
});
for (const [id, dir] of [
  ["up", 1],
  ["down", -1],
])
  $(id).onclick = () => {
    const j = sel + dir;
    if (sel < 0 || j < 0 || j >= d.layers.length) return;
    remember();
    [d.layers[sel], d.layers[j]] = [d.layers[j], d.layers[sel]];
    choose(j);
  };
$("remove").onclick = () => {
  if (sel >= 0) {
    remember();
    d.layers.splice(sel, 1);
    choose(-1);
  }
};
$("undo").onclick = () => {
  if (history.length) {
    d = JSON.parse(history.pop());
    dirty = true;
    reflect();
  }
};
window.addEventListener("message", async ({ origin, source, data: m }) => {
  if (origin !== location.origin || source !== parent || !m?.permitStart)
    return;
  lang = m.lang?.startsWith("zh") ? "zh" : "en";
  viewer = m.viewer === true;
  players = Object.values(m.players || {});
  document.documentElement.lang = lang;
  document.body.classList.toggle("viewer", viewer);
  try {
    words = await (await fetch(`../locales/${lang}.json`)).json();
    for (const n of document.querySelectorAll("[data-i]"))
      n.textContent = T(n.dataset.i);
    $("up").title = T("up");
    $("down").title = T("down");
    options(
      $("stock"),
      ["licence", "paper"].map((k) => [k, T(k === "paper" ? "plain" : k)]),
    );
    options(
      $("addType"),
      ["text", "field", "photo", "rect"].map((k) => [k, T(k)]),
    );
    options(
      $("holder"),
      players.map((p) => [p.id, p.name + " · " + p.id]),
    );
    if (!viewer) fresh();
    await refresh();
  } catch (e) {
    msg(e.message);
  }
});
