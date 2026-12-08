import React, { useLayoutEffect, useRef } from "react";
// Positions are the actual UV percentages consumed by the game's cover painter.
export function LetterPlate({ finish: f, style, update, begin, end, t }) {
  const canvas = useRef(),
    box = useRef(),
    pad = useRef(),
    drag = useRef();
  useLayoutEffect(() => {
    const c = canvas.current;
    AtelierArt.draw(c, f, style);
    Object.assign(box.current.style, {
      left: c._textX + "%",
      top: f.y + "%",
      width: f.text ? Math.min(96, c._textW + 5) + "%" : "95px",
      height: f.text ? c._textH + 5 + "%" : "30px",
    });
  });
  const point = (e) => {
    const r = pad.current.getBoundingClientRect();
    return [
      ((e.clientX - r.left) * 100) / r.width,
      ((e.clientY - r.top) * 100) / r.height,
    ];
  };
  const clamp = (x) => Math.min(92, Math.max(8, Math.round(x)));
  function move(e) {
    if (drag.current?.id !== e.pointerId) return;
    const [x, y] = point(e),
      v = drag.current;
    update({ x: clamp(x + v.dx), y: clamp(y + v.dy) });
  }
  function stop() {
    if (!drag.current) return;
    drag.current = null;
    end();
  }
  return (
    <div id="plate">
      <div
        id="leather"
        ref={pad}
        style={{ "--ratio": style.width / style.height }}
        onPointerDown={(e) => {
          if (!f.text) {
            pad.current.getRootNode().querySelector("#words")?.focus();
            return;
          }
          begin();
          const [x, y] = point(e),
            on = box.current.contains(e.target);
          drag.current = {
            id: e.pointerId,
            dx: on ? canvas.current._textX - x : 0,
            dy: on ? f.y - y : 0,
          };
          e.currentTarget.setPointerCapture(e.pointerId);
          move(e);
        }}
        onPointerMove={move}
        onLostPointerCapture={stop}
        onPointerUp={stop}
        onPointerCancel={stop}
      >
        <canvas ref={canvas} width="512" height="512" />
        <div
          id="textBox"
          ref={box}
          tabIndex={0}
          role="button"
          aria-label={t("Lettering position", "刻字位置")}
          onKeyDown={(e) => {
            const d = {
              ArrowUp: [0, -1],
              ArrowDown: [0, 1],
              ArrowLeft: [-1, 0],
              ArrowRight: [1, 0],
            }[e.key];
            if (d) {
              e.preventDefault();
              begin();
              update({ x: clamp(f.x + d[0]), y: clamp(f.y + d[1]) });
              end();
            }
          }}
        >
          <span>{!f.text && t("Add lettering", "点此刻字")}</span>
        </div>
      </div>
    </div>
  );
}
