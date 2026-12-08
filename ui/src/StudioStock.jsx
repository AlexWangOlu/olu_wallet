import React, { useEffect, useRef, useState } from "react";
export function StudioStock({ t, choose, notice }) {
  const pad = useRef(),
    color = useRef(),
    alive = useRef(true),
    [text, type] = useState("");
  useEffect(
    () => () => {
      alive.current = false;
    },
    [],
  );
  async function upload(file) {
    try {
      if (!file) return;
      if (
        !["image/png", "image/jpeg", "image/webp"].includes(file.type) ||
        file.size > 4194304
      )
        throw Error(
          t(
            "Use a PNG, JPEG or WebP under 4 MB.",
            "请选择 4 MB 内的 PNG、JPEG 或 WebP。",
          ),
        );
      const image = await createImageBitmap(file, {
        resizeWidth: 256,
        resizeQuality: "high",
      });
      try {
        if (alive.current) choose({ id: "bitmap", ...PressInk.encode(image) });
      } finally {
        image.close();
      }
    } catch (e) {
      notice(e.message);
    }
  }
  function xy(e) {
    const r = e.currentTarget.getBoundingClientRect();
    return [
      ((e.clientX - r.left) * 320) / r.width,
      ((e.clientY - r.top) * 144) / r.height,
    ];
  }
  return (
    <div className="custom-stock">
      <label className="upload">
        {t("Import image", "导入图片")}
        <input
          type="file"
          accept="image/png,image/jpeg,image/webp"
          onChange={(e) => {
            upload(e.target.files[0]);
            e.target.value = "";
          }}
        />
      </label>
      <div className="stock-row">
        <input
          value={text}
          maxLength={24}
          placeholder={t("Stitched text", "刺绣短句")}
          onChange={(e) => type(e.target.value)}
        />
        <button
          disabled={!text.trim()}
          onClick={() => choose({ id: "thread", label: text.trim() })}
        >
          {t("Place", "放置")}
        </button>
      </div>
      <div className="stock-row">
        <b>{t("Sketch", "手绘")}</b>
        <input
          type="color"
          aria-label={t("Ink", "画笔颜色")}
          ref={color}
          defaultValue="#eeeeee"
        />
      </div>
      <canvas
        ref={pad}
        width={320}
        height={144}
        onPointerDown={(e) => {
          e.currentTarget.setPointerCapture(e.pointerId);
          const g = pad.current.getContext("2d"),
            [x, y] = xy(e);
          g.lineCap = g.lineJoin = "round";
          g.lineWidth = 6;
          g.strokeStyle = color.current.value;
          g.beginPath();
          g.moveTo(x - 0.1, y);
          g.lineTo(x, y);
          g.stroke();
        }}
        onPointerMove={(e) => {
          if (!e.currentTarget.hasPointerCapture(e.pointerId)) return;
          const g = pad.current.getContext("2d");
          g.lineTo(...xy(e));
          g.stroke();
        }}
      />
      <div className="actions">
        <button
          onClick={() => pad.current.getContext("2d").clearRect(0, 0, 320, 144)}
        >
          {t("Clear", "清空")}
        </button>
        <button
          onClick={() => {
            try {
              choose({ id: "bitmap", ...PressInk.encode(pad.current) });
            } catch {
              notice(t("Draw a mark first.", "请先画下图案。"));
            }
          }}
        >
          {t("Place drawing", "放置手绘")}
        </button>
      </div>
    </div>
  );
}
export function Leather({ f, m, t, single }) {
  const palette = [
    ...new Map(
      [
        [t("Original leather", "原款外皮"), m.style.color],
        [t("Original lining", "原款内衬"), m.style.lining],
        ...Object.entries(m.palette || {}),
      ].map(([name, v]) => [v, name]),
    ).entries(),
  ];
  return (
    <section className="card">
      <h2>{t("Leather", "皮革配色")}</h2>
      {[
        ["outer", t("Exterior", "外皮")],
        ["inner", t("Lining", "内衬")],
      ].map(([key, label]) => (
        <div key={key}>
          <h3>{label}</h3>
          <div className="swatches">
            {palette.map(([v, n]) => (
              <button
                key={v}
                style={{ background: "#" + v }}
                title={n}
                aria-label={label + " · " + n}
                aria-pressed={f[key] === v}
                onClick={() => single({ [key]: v })}
              />
            ))}
          </div>
        </div>
      ))}
    </section>
  );
}
