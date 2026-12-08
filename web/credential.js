(() => {
  let box;
  const act = (op) =>
    fetch(`https://${GetParentResourceName()}/credentialAction`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ op }),
    });
  window.addEventListener("message", ({ data: m }) => {
    if (m?.credential === undefined) return;
    box?.remove();
    box = null;
    const c = m.credential;
    if (!c || !["driver", "state", "social"].includes(c.record.kind)) return;
    box = document.createElement("section");
    box.style.cssText =
      "position:fixed;z-index:998;right:5vw;bottom:12vh;width:min(540px,65vw);text-align:right";
    const f = document.createElement("iframe");
    f.title = "San Andreas";
    f.style.cssText =
      "border:0;width:100%;aspect-ratio:699/438;border-radius:12px;pointer-events:none;box-shadow:0 8px 30px #0007";
    f.onload = () => f.contentWindow.postMessage(c.record, location.origin);
    f.src = "../docs/index.html?kind=" + c.record.kind;
    box.append(f);
    let side="front";
    if (c.own)
      for (const [op, label] of [
        ["flip", c.labels.flip],
        ["show", c.labels.show],
        ["exit", c.labels.exit],
      ]) {
        let b = document.createElement("button");
        b.textContent = label;
        b.style.cssText =
          "margin:8px 0 0 8px;background:#151515;color:#eee;padding:8px 18px;border:1px solid #555;border-radius:18px";
        b.onclick = () => {if(op!=="flip")return act(op);side=side==="front"?"back":"front";f.contentWindow.postMessage({...c.record,side},location.origin)};
        box.append(b);
      }
    document.body.append(box);
  });
  window.addEventListener("keydown", (e) => {
    if (e.key === "Escape" && box?.querySelector("button")) act("exit");
  });
})();
