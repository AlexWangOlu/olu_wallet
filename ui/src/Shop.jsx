import React, { useEffect, useState, useRef } from "react";
import { send, tr } from "./api.js";
export function Shop({ data: m }) {
  const t = (a, b) => tr(m, a, b),
    [route, go] = useState("talk"),
    [i, select] = useState(0),
    [busy, wait] = useState(false),
    [message, note] = useState(""),
    lock = useRef(false);
  const buy = route === "buy",
    rows = buy ? m.order.map((kind) => ({ kind })) : m.owned,
    row = rows[i];
  const cash = (n) => "$" + new Intl.NumberFormat("en-US").format(n);
  const hintRevision = useRef(0);
  const hintStep = busy ? "hidden" : route === "talk" ? "talk" : "catalog";
  useEffect(() => {
    send("boutiqueHints", { session: m.session, step: hintStep, revision: ++hintRevision.current }).catch(() => {});
  }, [hintStep, m.session]);
  function nav(to) {
    go(to);
    select(0);
    note("");
  }
  useEffect(() => {
    const key = (e) => {
      if (e.key === "Escape" && !lock.current) {
        if (route === "talk") send("boutiqueExit");
        else nav("talk");
      }
    };
    window.addEventListener("keydown", key);
    return () => window.removeEventListener("keydown", key);
  }, [route]);
  async function checkout() {
    if (!row || lock.current) return;
    lock.current = true;
    wait(true);
    try {
      const ok = await send(buy ? "boutiqueBuy" : "boutiqueDIY", {
        kind: row.kind,
        slot: row.slot,
      });
      if (!ok) note(t("Speak to the clerk again.", "请重新与店员交谈。"));
    } catch {
      note(
        t("No confirmation. Check your inventory.", "未收到确认，请核对背包。"),
      );
    } finally {
      lock.current = false;
      wait(false);
    }
  }
  return (
    <main className={route === "talk" ? "dialogue" : "shop"}>
      <header>
        <h1>{m.title || "Marlow"}</h1>
        <button
          className="chip"
          aria-label={t("Close", "关闭")}
          disabled={busy}
          onClick={() => send("boutiqueExit")}
        >
          ×
        </button>
      </header>
      {route === "talk" ? (
        <>
          <p className="spoken">
            {t(
              "Looking for a new wallet, or shall we work on yours?",
              "想挑个新钱包，还是让我给你手上的这只换个模样？",
            )}
          </p>
          <div className="paths">
            <button className="path" onClick={() => nav("buy")}>
              <b>{t("Show me the collection.", "我想看看钱包。")}</b>
              <span>
                {m.order.length} {t("styles", "款")}
              </span>
            </button>
            <button
              className="path"
              disabled={!m.owned.length}
              onClick={() => nav("edit")}
            >
              <b>{t("Let’s customize mine.", "我想改一下自己的钱包。")}</b>
              <span>
                {m.owned.length
                  ? t("Choose from your inventory", "选择随身钱包")
                  : t("Bring a wallet", "请携带钱包")}
              </span>
            </button>
          </div>
        </>
      ) : (
        <>
          <div className="sale">
            <div className="product">
              <img
                key={row.kind}
                src={"textures/" + row.kind + ".webp"}
                alt={m.styles[row.kind].label}
              />
            </div>
            <section className="card">
              <h2>
                {buy
                  ? t("The collection", "选择款式")
                  : t("Your wallets", "随身钱包")}
              </h2>
              <div className="items">
                {rows.map((v, j) => (
                  <button
                    key={v.slot || v.kind}
                    disabled={busy}
                    aria-pressed={j === i}
                    onClick={() => select(j)}
                  >
                    {m.styles[v.kind].label.split(" · ")[0]}
                    <small>{buy ? cash(m.prices[v.kind]) : "#" + v.slot}</small>
                  </button>
                ))}
              </div>
            </section>
          </div>
          <footer>
            <button
              className="chip"
              disabled={busy}
              onClick={() => nav("talk")}
            >
              {t("Back", "返回")}
            </button>
            <span role="status">{message}</span>
            <button className="primary" disabled={busy} onClick={checkout}>
              {buy
                ? t("Buy", "购买") + " · " + cash(m.prices[row.kind])
                : t("Customize", "进入定制")}
            </button>
          </footer>
        </>
      )}
    </main>
  );
}
