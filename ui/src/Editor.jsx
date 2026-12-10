import { StudioStock, Leather } from "./StudioStock.jsx";
import React, { useEffect, useLayoutEffect, useRef, useState } from "react";
import { send, tr } from "./api.js";
import { Scene } from "./scene.js";
import { recover, packed } from "./finish.js";
import { LetterPlate } from "./LetterPlate.jsx";
export function Editor({ data: m }) {
  const t = (a, b) => tr(m, a, b),
    style = { ...m.style, key: m.kind };
  const [f] = useState(() => {
    const v = structuredClone(m.finish);
    v.layers = Array.isArray(v.layers) ? v.layers : [];
    v.layers.forEach(recover);
    v._style = style;
    return v;
  });
  const [step, stage] = useState("stick"),
    [idx, select] = useState(-1),
    [asset, arm] = useState(null),
    [group, filter] = useState(""),
    [orbit, spin] = useState(false),
    [opened, flipState] = useState(false),
    [ok, loaded] = useState(false),
    [busy, wait] = useState(false),
    [confirming, setConfirming] = useState(false),
    [msg, note] = useState(""),
    [, tick] = useState(0);
  const refresh = () => tick((x) => x + 1),
    host = useRef(),
    outline = useRef(),
    knob = useRef(),
    watch = useRef(),
    drag = useRef(),
    lock = useRef(false),
    past = useRef([]),
    future = useRef([]),
    before = useRef(null),
    confirm = useRef();
  const b = f.layers[idx],
    types = [
      ["color", t("Leather", "配色")],
      ["stick", t("Stickers", "贴纸")],
      ["text", t("Lettering", "刻字")],
      ...(Object.keys(m.charms || {}).length
        ? [["charm", t("Charms", "挂饰")]]
        : []),
      ["finish", t("Preview", "预览")],
    ],
    names = m.street || [],
    name = (id) =>
      names.find((a) => a.id === id)?.name ||
      { thread: t("Stitch", "刺绣"), bitmap: t("Artwork", "自制图案") }[id] ||
      id;
  const serial = () => JSON.stringify(packed(f)),
    initial = useRef(serial());
  const hintRevision = useRef(0);
  let hintStep = "loaded";
  if (busy || confirming) hintStep = "hidden";
  else if (step === "text") hintStep = f.text ? "lettering" : "empty";
  else if (ok && (step !== "stick" || orbit)) hintStep = "orbit";
  else if (ok && asset) hintStep = "place";
  else if (ok && b?.pose) hintStep = "selected";
  else if (ok && f.layers.length) hintStep = "layer";
  else if (ok) hintStep = "stickers";
  useEffect(() => {
    send("atelierHints", { session: m.session, step: hintStep, revision: ++hintRevision.current }).catch(() => {});
  }, [hintStep, m.session]);
  function begin() {
    before.current ??= serial();
  }
  function end() {
    const old = before.current;
    before.current = null;
    if (old !== null && old !== serial()) {
      past.current.push(old);
      if (past.current.length > 35) past.current.shift();
      future.current = [];
      refresh();
    }
  }
  function history(stack, other) {
    end();
    if (!stack.length) return;
    other.push(serial());
    delete f.charm;
    Object.assign(f, JSON.parse(stack.pop()));
    f.layers.forEach(recover);
    select(-1);
    arm(null);
    Scene.layers();
    Scene.refresh();
    refresh();
  }
  function update(p) {
    Object.assign(f, p);
    Scene.refresh();
    refresh();
  }
  function single(p) {
    begin();
    update(p);
    end();
  }
  function nav(s) {
    end();
    arm(null);
    note("");
    stage(s);
    spin(false);
    if (opened) {
      Scene.flip();
      flipState(false);
    }
    if (ok) Scene.home();
  }
  function restore() {
    begin();
    Object.assign(f, {
      outer: style.color,
      inner: style.lining,
      text: "",
      font: "serif",
      ink: "blind",
      x: 50,
      y: 72,
      size: 10,
      stickers: [],
      layers: [],
    });
    delete f.charm;
    select(-1);
    arm(null);
    Scene.layers();
    Scene.refresh();
    end();
    refresh();
    note(t("Original finish restored.", "已恢复原款，可撤销。"));
  }
  function close() {
    if (lock.current) return;
    if (serial() !== initial.current) {
      setConfirming(true);
      confirm.current.showModal();
      return;
    }
    send("atelierCancel");
  }
  function guide() {
    if (!outline.current || !knob.current) return;
    const frame = ok && step === "stick" && !orbit && !asset && Scene.frame(b);
    knob.current.hidden = !frame;
    if (!frame) {
      outline.current.setAttribute("points", "");
      return;
    }
    const r = host.current.getBoundingClientRect(),
      pts = frame.corners.map((p) => [p.x - r.left, p.y - r.top]);
    outline.current.setAttribute(
      "points",
      pts.map((p) => p.join(",")).join(" "),
    );
    const x = (pts[1][0] + pts[0][0]) / 2,
      y = (pts[1][1] + pts[0][1]) / 2,
      dx = x + r.left - frame.center.x,
      dy = y + r.top - frame.center.y,
      d = Math.hypot(dx, dy) || 1;
    Object.assign(knob.current.style, {
      left: x + (17 * dx) / d + "px",
      top: y + (17 * dy) / d + "px",
    });
  }
  watch.current = guide;
  useLayoutEffect(guide);
  useEffect(() => {
    let live = true;
    Scene.open(host.current, m.kind, f, null, note, {
      changed: () => watch.current(),
      fittingBase: m.fittingBase,
      socket: m.socket,
    })
      .then(() => {
        if (live) {
          Scene.home();
          loaded(true);
        }
      })
      .catch(() => {
        if (live)
          note(
            t(
              "3D unavailable. Lettering is still available.",
              "立体视图未载入，仍可调整刻字。",
            ),
          );
      });
    send("atelierReady", { session: m.session, ok: true }).catch(() => {});
    return () => {
      live = false;
      Scene.close();
    };
  }, []);
  useEffect(() => {
    const key = (e) => {
      if (e.key === "Escape" && !confirm.current.open) {
        if (asset) {
          arm(null);
          note("");
        } else close();
      }
    };
    window.addEventListener("keydown", key);
    return () => window.removeEventListener("keydown", key);
  });
  function choose(id) {
    if (f.layers.length >= 6) {
      note(t("Remove a layer first.", "已有六层，请先移除一层。"));
      return;
    }
    if (
      id?.id === "bitmap" &&
      f.layers.filter((b) => b.id === "bitmap").length >= 2
    ) {
      note(t("Two custom images per wallet.", "每个钱包最多两张自制图案。"));
      return;
    }
    arm(id);
    spin(false);
    note("");
  }
  function place(id, h) {
    if (!h || !id || f.layers.length >= 6) return;
    const v = {
      ...(typeof id === "string" ? { id } : id),
      size: 23,
      angle: 0,
      part: h.part,
      pose: h.pose,
    };
    if (!Scene.stamp(v, f.layers.length)) {
      note(t("Choose a wider panel.", "请选择较宽的包面。"));
      return;
    }
    begin();
    f.layers.push(v);
    select(f.layers.length - 1);
    arm(null);
    Scene.layers();
    end();
    note("");
  }
  function transform(i, p) {
    const old = f.layers[i];
    if (!old?.pose) return;
    const v = { ...old, ...p };
    if (!Scene.stamp(v, i)) {
      note(t("Too close to the edge.", "位置太靠近边缘。"));
      return;
    }
    f.layers[i] = v;
    Scene.repaint(i);
    note("");
    refresh();
  }
  function pointer(e, turn = false) {
    if (!ok || drag.current) return;
    const h = Scene.hit(e.clientX, e.clientY);
    let action = "orbit",
      i = idx;
    if (step === "stick" && !orbit && e.button === 0) {
      if (turn) action = "turn";
      else if (asset) {
        place(asset, h);
        return;
      } else if (h?.sticker != null) {
        i = h.sticker;
        select(i);
        action = "move";
      } else return;
    }
    const frame = Scene.frame(f.layers[i]),
      c = frame?.center || { x: e.clientX, y: e.clientY };
    if (action !== "orbit") begin();
    drag.current = {
      action,
      id: e.pointerId,
      i,
      x: e.clientX,
      y: e.clientY,
      dx: c.x - e.clientX,
      dy: c.y - e.clientY,
      c,
      angle: f.layers[i]?.angle,
      start: Math.atan2(e.clientY - c.y, e.clientX - c.x),
    };
    e.currentTarget.setPointerCapture(e.pointerId);
  }
  function move(e) {
    const g = drag.current;
    if (!g || e.pointerId !== g.id) return;
    if (g.action === "orbit") Scene.orbit(e.clientX - g.x, e.clientY - g.y);
    else if (g.action === "turn") {
      const a =
        g.angle +
        ((Math.atan2(e.clientY - g.c.y, e.clientX - g.c.x) - g.start) * 180) /
          Math.PI;
      transform(g.i, {
        angle: Math.round(
          (((((e.shiftKey ? Math.round(a / 15) * 15 : a) + 180) % 360) + 360) %
            360) -
            180,
        ),
      });
    } else {
      const h = Scene.hit(e.clientX + g.dx, e.clientY + g.dy);
      if (h) {
        const old = f.layers[g.i];
        if (old.part === h.part) {
          const x = new THREE.Vector3(...old.pose.x),
            n = new THREE.Vector3(...h.pose.n);
          x.addScaledVector(n, -x.dot(n));
          if (x.lengthSq() > 0.1) h.pose.x = x.normalize().toArray();
        }
        transform(g.i, { part: h.part, pose: h.pose });
      }
    }
    g.x = e.clientX;
    g.y = e.clientY;
  }
  function stop() {
    if (!drag.current) return;
    drag.current = null;
    end();
  }
  async function save(show) {
    if (lock.current) return;
    lock.current = true;
    wait(true);
    try {
      const r = await send("atelierSave", { finish: packed(f), show });
      if (!r?.ok)
        note(
          t(
            "Could not save. Reopen your wallet.",
            "保存未成功，请重新打开钱包。",
          ),
        );
    } catch {
      note(t("No confirmation received.", "未收到保存结果。"));
    } finally {
      lock.current = false;
      wait(false);
    }
  }
  const slider = (label, value, min, max, unit, apply) => (
    <label className="fieldrow" style={{ display: "block" }}>
      {label}
      <output style={{ float: "right" }}>
        {value}
        {unit}
      </output>
      <input
        aria-label={label}
        type="range"
        value={value}
        min={min}
        max={max}
        onChange={(e) => {
          begin();
          apply(+e.target.value);
        }}
        onPointerUp={end}
        onKeyUp={end}
        onBlur={end}
      />
    </label>
  );
  const pick = (id, arr, fn) => (
    <div className="choices">
      {arr.map(([k, n]) => (
        <button key={k} aria-pressed={id === k} onClick={() => fn(k)}>
          {n}
        </button>
      ))}
    </div>
  );
  return (
    <main>
      <header>
        <h1>{t("Wallet atelier", "钱包定制")}</h1>
        <div className="headingActions">
          <button
            className="chip"
            aria-label={t("Close", "关闭")}
            onClick={close}
          >
            ×
          </button>
        </div>
      </header>
      <nav id="steps" className="seg">
        {types.map(([k, n]) => (
          <button key={k} aria-pressed={k === step} onClick={() => nav(k)}>
            {n}
          </button>
        ))}
      </nav>
      <div className="layout">
        <section className="bench">
          <div className="stage">
            <div className="stage-top">
              <strong>{style.label.split(" · ")[0]}</strong>
              {step !== "text" && (
                <button
                  className="chip"
                  disabled={!ok}
                  onClick={() => {
                    Scene.flip();
                    flipState(!opened);
                  }}
                >
                  {opened
                    ? t("Close wallet", "合上钱包")
                    : t("Open wallet", "展开钱包")}
                </button>
              )}
            </div>
            <div
              id="model"
              ref={host}
              style={{ visibility: step === "text" ? "hidden" : "visible" }}
              data-action={asset ? "place" : ""}
              onPointerDown={(e) => pointer(e)}
              onPointerMove={move}
              onPointerUp={stop}
              onLostPointerCapture={stop}
              onWheel={(e) => ok && Scene.scale(e.deltaY)}
              onContextMenu={(e) => e.preventDefault()}
              onDragOver={(e) => e.preventDefault()}
              onDrop={(e) => {
                e.preventDefault();
                const id = e.dataTransfer.getData("text/plain");
                if (ok && step === "stick" && names.some((n) => n.id === id))
                  place(id, Scene.hit(e.clientX, e.clientY));
              }}
            />
            <svg id="guides" aria-hidden="true">
              <polygon id="outline" ref={outline} />
            </svg>
            <button
              hidden
              className="knob"
              ref={knob}
              aria-label={t("Rotate sticker", "拖动旋转贴纸")}
              onPointerDown={(e) => pointer(e, true)}
              onPointerMove={move}
              onPointerUp={stop}
              onLostPointerCapture={stop}
            >
              ↻
            </button>
            {step === "text" && (
              <LetterPlate
                finish={f}
                style={style}
                t={t}
                begin={begin}
                end={end}
                update={update}
              />
            )}
            <div className="stage-foot">
              {step === "stick" && (
                <nav className="seg">
                  <button aria-pressed={!orbit} onClick={() => spin(false)}>
                    {t("Place", "排版")}
                  </button>
                  <button
                    aria-pressed={orbit}
                    onClick={() => {
                      spin(true);
                      arm(null);
                    }}
                  >
                    {t("Orbit", "环视")}
                  </button>
                </nav>
              )}
              {step !== "text" && (
                <button className="chip" onClick={() => ok && Scene.home()}>
                  {t("Reset view", "回正视角")}
                </button>
              )}
            </div>
          </div>
          <div className="under">
            <div className="layers-head">
              <h2>
                {step === "stick"
                  ? t("Layers", "图层")
                  : step === "text"
                    ? t("Cover lettering", "封面刻字")
                    : t("Finished wallet", "成品预览")}
              </h2>
              {step === "stick" && <span>{f.layers.length}/6</span>}
              <div className="history">
                <button
                  disabled={!past.current.length}
                  aria-label={t("Undo", "撤销")}
                  onClick={() => history(past.current, future.current)}
                >
                  ↶
                </button>
                <button
                  disabled={!future.current.length}
                  aria-label={t("Redo", "重做")}
                  onClick={() => history(future.current, past.current)}
                >
                  ↷
                </button>
              </div>
            </div>
            {step === "stick" ? (
              <div id="layers">
                {f.layers.map((l, i) => (
                  <button
                    className="layer"
                    key={i}
                    aria-pressed={idx === i && !asset}
                    onClick={() => {
                      select(i);
                      arm(null);
                      spin(false);
                    }}
                  >
                    {l.id.startsWith("sp") && (
                      <img src={PressInk.source(l.id)} alt="" />
                    )}
                    {name(l.id)}
                  </button>
                ))}
              </div>
            ) : null}
          </div>
        </section>
        <aside>
          {step === "color" ? (
            <Leather f={f} m={m} t={t} single={single} />
          ) : step === "charm" ? (
            <section className="card">
              <h2>{t("Charms", "挂饰")}</h2>
              <div className="charm-grid">
                {[
                  ["", { label: t("None", "不佩戴") }],
                  ...Object.entries(m.charms || {}),
                ].map(([k, v]) => (
                  <button
                    key={k}
                    aria-pressed={(f.charm || "") === k}
                    onClick={() => single({ charm: k || undefined })}
                  >
                    {k && (
                      <img
                        src={m.fittingBase + "swatch_" + k + ".png"}
                        alt=""
                      />
                    )}
                    {v.label}
                  </button>
                ))}
              </div>
            </section>
          ) : step === "stick" ? (
            <>
              <section className="card">
                <div className="block-head">
                  <h2>{t("Sticker library", "贴纸库")}</h2>
                </div>
                <div id="filters">
                  {["", ...new Set(names.map((n) => n.group)), "@custom"].map(
                    (g) => (
                      <button
                        key={g}
                        aria-pressed={group === g}
                        onClick={() => {
                          arm(null);
                          filter(g);
                        }}
                      >
                        {g === "@custom"
                          ? t("Create", "自制")
                          : g || t("All", "全部")}
                      </button>
                    ),
                  )}
                </div>
                {group === "@custom" && (
                  <StudioStock t={t} choose={choose} notice={note} />
                )}
                <div id="tray">
                  {names
                    .filter((n) => !group || n.group === group)
                    .map((n) => (
                      <button
                        className="tile"
                        key={n.id}
                        draggable
                        disabled={!ok}
                        aria-pressed={n.id === asset}
                        onClick={() => choose(n.id)}
                        onDragStart={(e) => {
                          choose(n.id);
                          e.dataTransfer.setData("text/plain", n.id);
                        }}
                      >
                        <img
                          draggable={false}
                          src={PressInk.source(n.id)}
                          alt=""
                        />
                        <span>{n.name}</span>
                      </button>
                    ))}
                </div>
              </section>
              {b && !asset && (
                <section className="card">
                  <div className="block-head">
                    <h2>{name(b.id)}</h2>
                    <button
                      className="chip"
                      onClick={() => {
                        begin();
                        f.layers.splice(idx, 1);
                        select(-1);
                        Scene.layers();
                        end();
                      }}
                    >
                      {t("Remove", "移除")}
                    </button>
                  </div>
                  {slider(
                    t("Angle", "旋转"),
                    b.angle,
                    -180,
                    180,
                    "°",
                    (angle) => transform(idx, { angle }),
                  )}
                  {slider(t("Size", "尺寸"), b.size, 8, 42, " mm", (size) =>
                    transform(idx, { size }),
                  )}
                </section>
              )}
            </>
          ) : step === "text" ? (
            <section className="card">
              <div className="block-head">
                <h2>{t("Lettering", "刻字")}</h2>
                <span>{Array.from(f.text).length}/24</span>
              </div>
              <input
                id="words"
                aria-label={t("Inscription", "刻字内容")}
                placeholder={t("Name or initials", "姓名、缩写或短句")}
                value={f.text}
                onChange={(e) => {
                  begin();
                  update({
                    text: Array.from(e.target.value).slice(0, 24).join(""),
                  });
                }}
                onBlur={end}
              />
              <h3>{t("Typeface", "字体")}</h3>
              {pick(
                f.font,
                [
                  [
                    "serif",
                    <span style={{ fontFamily: "Georgia,serif" }}>
                      Aa · {t("Serif", "衬线")}
                    </span>,
                  ],
                  ["sans", t("Sans", "无衬线")],
                  ["mono", t("Mono", "等宽")],
                ],
                (font) => single({ font }),
              )}
              <h3>{t("Finish", "工艺")}</h3>
              {pick(
                f.ink,
                [
                  ["blind", t("Blind", "压印")],
                  ["gold", t("Gold foil", "烫金")],
                  ["silver", t("Silver foil", "烫银")],
                ],
                (ink) => single({ ink }),
              )}
              {slider(t("Type size", "字号"), f.size, 5, 18, "", (size) =>
                update({ size }),
              )}
              <h3>{t("Position", "位置")}</h3>
              {pick(
                null,
                [
                  ["middle", t("Center", "居中")],
                  ["base", t("Bottom", "底部")],
                  ["right", t("Corner", "右下角")],
                ],
                (k) =>
                  single({
                    x: k === "right" ? 75 : 50,
                    y: k === "middle" ? 50 : 82,
                  }),
              )}
            </section>
          ) : (
            <section className="card">
              <h2>{style.label}</h2>
              <div className="summary">
                {t("Stickers", "贴纸")}
                <button onClick={() => nav("stick")}>
                  {t("Edit", "修改")}
                </button>
              </div>
              <div>{f.layers.map((l) => name(l.id)).join(" · ") || "—"}</div>
              <div className="summary">
                {t("Lettering", "刻字")}
                <button onClick={() => nav("text")}>{t("Edit", "修改")}</button>
              </div>
              <strong id="proofWords">{f.text || "—"}</strong>
              <button className="chip" onClick={restore}>
                {t("Restore original finish", "恢复原款")}
              </button>
            </section>
          )}
        </aside>
      </div>
      <footer>
        <span role="status">{msg}</span>
        <div className="actions">
          {step === "finish" ? (
            <>
              <button disabled={busy} onClick={() => save(true)}>
                {t("Save & hold", "保存并上手")}
              </button>
              <button
                className="primary"
                disabled={busy}
                onClick={() => save(false)}
              >
                {t("Save finish", "保存定制")}
              </button>
            </>
          ) : (
            <button
              className="primary"
              onClick={() =>
                nav(
                  step === "color"
                    ? "stick"
                    : step === "stick"
                      ? "text"
                      : "finish",
                )
              }
            >
              {step === "color"
                ? t("Choose stickers", "选择贴纸")
                : step === "stick"
                  ? t("Next: lettering", "下一步：刻字")
                  : t("Preview finish", "预览效果")}
            </button>
          )}
        </div>
      </footer>
      <dialog ref={confirm} onClose={() => setConfirming(false)}>
        <p>{t("Discard these changes?", "放弃本次修改？")}</p>
        <div className="actions">
          <button onClick={() => confirm.current.close()}>
            {t("Keep editing", "继续定制")}
          </button>
          <button onClick={() => send("atelierCancel")}>
            {t("Discard", "放弃修改")}
          </button>
        </div>
      </dialog>
    </main>
  );
}
