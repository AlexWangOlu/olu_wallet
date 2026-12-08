// Coordinates are stable at any display resolution. Only vetted raster images are loaded.
const PermitRender = (() => {
  const backgrounds = new Map();
  function bg(url, refresh) {
    if (!backgrounds.has(url)) {
      const i = new Image();
      backgrounds.set(url, i);
      i.onload = refresh;
      i.src = url;
    }
    return backgrounds.get(url);
  }
  function cropped(g, i, x, y, w, h) {
    if (!i?.naturalWidth) return;
    const scale = Math.max(w / i.width, h / i.height);
    g.drawImage(
      i,
      x + (w - i.width * scale) / 2,
      y + (h - i.height * scale) / 2,
      i.width * scale,
      i.height * scale,
    );
  }
  return function (canvas, d, values, images, refresh) {
    const g = canvas.getContext("2d");
    g.fillStyle = "#f3efdf";
    g.fillRect(0, 0, 1000, 625);
    if (d.stock === "licence") {
      const i = bg("textures/permit-licence.webp", refresh);
      if (i.naturalWidth) g.drawImage(i, 0, 0, 1000, 625);
    }
    for (const l of d.layers) {
      g.save();
      g.globalAlpha = l.opacity / 100;
      g.beginPath();
      g.rect(l.x, l.y, l.w, l.h);
      g.clip();
      g.fillStyle = l.color;
      if (l.type === "rect") g.fillRect(l.x, l.y, l.w, l.h);
      else if (l.type === "photo" || l.type === "image") {
        const i = images.get(l.type === "photo" ? "photo" : l.value);
        if (i?.naturalWidth) {
          g.filter = `brightness(${l.light ?? 100}%)`;
          cropped(g, i, l.x, l.y, l.w, l.h);
        } else if (l.type === "photo") {
          g.fillStyle = "#d6d9d4";
          g.fillRect(l.x, l.y, l.w, l.h);
          g.fillStyle = "#9aa6a3";
          g.beginPath();
          g.ellipse(
            l.x + l.w / 2,
            l.y + l.h * 0.34,
            l.w * 0.2,
            l.h * 0.22,
            0,
            0,
            Math.PI * 2,
          );
          g.ellipse(
            l.x + l.w / 2,
            l.y + l.h * 1.05,
            l.w * 0.47,
            l.h * 0.48,
            0,
            0,
            Math.PI * 2,
          );
          g.fill();
        }
      } else {
        g.font = `${l.bold ? 700 : 400} ${l.size}px ${{ serif: "Georgia", mono: "monospace", sans: "Arial" }[l.font]}, 'Microsoft YaHei', sans-serif`;
        g.textBaseline = "middle";
        g.fillText(
          l.type === "field" ? values[l.value] || "—" : l.value,
          l.x,
          l.y + l.h / 2,
          l.w,
        );
      }
      g.restore();
    }
    // All custom sheets carry the in-world jurisdiction, including imported layouts.
    g.fillStyle = "#ede9db";
    g.fillRect(0, 604, 1000, 21);
    g.fillStyle = "#374341";
    g.font = "12px monospace";
    g.textBaseline = "middle";
    g.fillText("SAN ANDREAS  /  ROLEPLAY", 16, 615);
  };
})();
