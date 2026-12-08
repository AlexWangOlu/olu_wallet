import React from "react";
import { createRoot } from "react-dom/client";
import css from "./panel.css?inline";
import { Shop } from "./Shop.jsx";
import { Editor } from "./Editor.jsx";
// No full-screen surface exists outside a Cfx shop or editor session.
let shell, root, active;
function close() {
  root?.unmount();
  shell?.remove();
  root = shell = active = null;
}
function open(mode, data) {
  close();
  active = mode;
  shell = document.createElement("div");
  shell.id = "wallet-commerce";
  document.body.append(shell);
  const shadow = shell.attachShadow({ mode: "open" }),
    style = document.createElement("style"),
    slot = document.createElement("div");
  style.textContent = css;
  slot.style.display = "contents";
  shadow.append(style, slot);
  root = createRoot(slot);
  root.render(
    mode === "shop" ? (
      <Shop data={data} />
    ) : (
      <Editor
        data={data}
        advanced={(next) => {
          close();
          window.dispatchEvent(
            new CustomEvent("wallet:advanced", { detail: next }),
          );
        }}
      />
    ),
  );
}
window.addEventListener("message", ({ data: m }) => {
  if (m?.atelier === "edit") open("editor", m);
  else if (m?.boutique === "enter") open("shop", m);
  else if (
    (active === "shop" && m?.boutique === "close") ||
    (active === "editor" && m?.atelier === "close")
  )
    close();
});
