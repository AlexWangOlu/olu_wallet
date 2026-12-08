// Independent editor surface: no DOM/focus cost when the registry is closed.
(() => {
  let frame,
    players = [],
    lang = "en",
    viewer = false;
  function hide() {
    frame?.remove();
    frame = null;
  }
  function show(mine) {
    hide();
    viewer = mine;
    const f = document.createElement("iframe");
    frame = f;
    f.title = document.querySelector("#permit-open").textContent;
    f.style.cssText =
      "position:fixed;inset:3vh 3vw;width:94vw;height:94vh;border:0;border-radius:14px;z-index:2000;background:#18191a";
    f.onload = () =>
      f.contentWindow.postMessage(
        { permitStart: true, lang, viewer, players: mine ? [] : players },
        location.origin,
      );
    f.src = "permit-desk.html";
    document.body.append(f);
    f.focus();
  }
  document.querySelector("#permit-open").onclick = () => show(false);
  window.addEventListener("message", ({ data: m, origin, source }) => {
    if (
      m?.permitExit &&
      frame &&
      source === frame.contentWindow &&
      origin === location.origin
    ) {
      hide();
      if (viewer)
        fetch(`https://${GetParentResourceName()}/permitClose`, {
          method: "POST",
          body: "{}",
        });
      else document.querySelector("#permit-open").focus();
      return;
    }
    if (m?.studio === "admin") {
      lang = m.lang;
      document.querySelector("#permit-open").textContent = lang?.startsWith(
        "zh",
      )
        ? "制证排版室"
        : "Print room";
      players = m.data?.players || [];
    }
    if (m?.studio === "close" || m?.permitViewer === false) hide();
    if (m?.permitViewer === true) {
      lang = m.lang;
      show(true);
    }
  });
})();
