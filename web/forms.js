// Lightweight input/reader fallback only; never inject untrusted HTML.
(() => {
  let current, dialog, hint;
  const el = (n, s) => {
    const e = document.createElement(n);
    if (s != null) e.textContent = s;
    return e;
  };
  window.addEventListener("message", ({ data: m }) => {
    if (m?.walletHint !== undefined) {
      hint?.remove();
      hint = null;
      if (m.walletHint) {
        hint = el("div", m.walletHint);
        hint.style.cssText =
          "position:fixed;top:52%;left:1%;background:#101010ee;color:white;padding:8px 14px;border-radius:12px;pointer-events:none;max-width:30vw";
        document.body.append(hint);
      }
    }
    if (m?.walletForm === undefined) return;
    dialog?.remove();
    dialog = null;
    current = m.walletForm;
    if (!current) return;
    const f = current,
      zh = f.lang.startsWith("zh");
    dialog = el("dialog");
    dialog.style.cssText =
      "position:fixed;margin:auto;inset:0;color:#eee;background:#171717;border:1px solid #444;border-radius:18px;padding:22px;min-width:min(340px,84vw);max-height:86vh;overflow:auto";
    const form = el("form"),
      inputs = [];
    form.append(el("h2", f.title));
    for (const field of f.fields) {
      const label = el("label", field.label || field.title);
      label.style.cssText = "display:grid;gap:6px;margin:12px 0";
      if (f.card) {
        label.append(el("span", field.description));
        if (/^data:image\/(jpeg|png);base64,/.test(field.image || "")) {
          const img = el("img");
          img.src = field.image;
          img.width = 96;
          label.append(img);
        }
      } else {
        const input = el(field.type === "select" ? "select" : "input");
        if (field.type === "select") {
          for (const o of field.options || [])
            input.add(new Option(o.label, o.value));
        } else {
          input.type = field.type === "number" ? "number" : "text";
          if (field.min != null) input.min = field.min;
          if (field.max != null) input.max = field.max;
        }
        if (field.default != null) input.value = field.default;
        input.required = !!field.required;
        inputs.push(input);
        label.append(input);
      }
      form.append(label);
    }
    const send = (values) =>
      fetch(`https://${GetParentResourceName()}/walletFormResult`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ id: f.id, values }),
      });
    dialog.oncancel = (e) => {
      e.preventDefault();
      send(null);
    };
    form.onsubmit = (e) => {
      e.preventDefault();
      send(inputs.map((i) => i.value));
    };
    const submit = el(
      "button",
      f.card ? (zh ? "关闭" : "Close") : zh ? "确认" : "Confirm",
    );
    form.append(submit);
    if (!f.card) {
      const cancel = el("button", zh ? "取消" : "Cancel");
      cancel.type = "button";
      cancel.onclick = () => send(null);
      form.append(cancel);
    }
    dialog.append(form);
    document.body.append(dialog);
    dialog.showModal();
  });
})();
