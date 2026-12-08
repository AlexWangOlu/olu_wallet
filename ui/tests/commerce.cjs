const { chromium } = require("playwright-core");
const assert = require("node:assert/strict");
(async () => {
  const b = await chromium.launch({
    executablePath: process.env.CHROME_BIN || "google-chrome",
    args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"],
  });
  const http = require("node:http"),
    fs = require("node:fs/promises"),
    path = require("node:path");
  const root = path.resolve(__dirname, "../..");
  const server = http.createServer(async (req, res) => {
    const url = new URL(req.url, "http://localhost").pathname;
    if (!/^\/(web|shared|locales|docs)\//.test(url)) {
      res.writeHead(404).end();
      return;
    }
    try {
      const buf = await fs.readFile(path.join(root, url));
      res.setHeader(
        "Content-Type",
        {
          ".js": "text/javascript",
          ".css": "text/css",
          ".html": "text/html",
          ".json": "application/json",
          ".png": "image/png",
          ".webp": "image/webp",
        }[path.extname(url)] || "application/octet-stream",
      );
      res.end(buf);
    } catch {
      res.writeHead(404).end();
    }
  });
  await new Promise((r) => server.listen(0, "127.0.0.1", r));
  try {
    const p = await b.newPage({ viewport: { width: 1366, height: 900 } });
    let calls = [],
      errors = [];
    p.on("pageerror", (e) => errors.push(e.message));
    p.on("console", (m) => {
      if (m.type() === "error") console.log(m.text().slice(0, 200));
    });
    await p.addInitScript(
      () => (window.GetParentResourceName = () => "wallet.fixture"),
    );
    await p.route("https://wallet.fixture/**", async (route) => {
      calls.push([
        route.request().url().split("/").pop(),
        route.request().postDataJSON(),
      ]);
      await route.fulfill({
        contentType: "application/json",
        body: '{"ok":true}',
        headers: { "access-control-allow-origin": "*" },
      });
    });
    await p.goto(`http://127.0.0.1:${server.address().port}/web/index.html`);
    await p.evaluate(async () => {
      window.fx = {
        styles: await (await fetch("../shared/styles.json")).json(),
        street: await (await fetch("../shared/street.json")).json(),
      };
      fx.edit = {
        atelier: "edit",
        session: 1,
        lang: "zh",
        kind: "saddle",
        style: fx.styles.saddle,
        palette: {},
        street: fx.street,
        finish: {
          outer: "85452c",
          inner: "c17a48",
          text: "",
          x: 50,
          y: 72,
          size: 10,
          font: "serif",
          ink: "gold",
          stickers: [],
          layers: [],
        },
      };
      window.postMessage(fx.edit, "*");
    });
    await p.locator(".tile").first().click();
    const host = await p.locator("#wallet-commerce #model").boundingBox();
    await p.mouse.click(
      host.x + host.width * 0.31,
      host.y + host.height * 0.46,
    );
    await p.locator(".layer").first().waitFor();
    await p.getByRole("slider", { name: "旋转", exact: true }).fill("30");
    await p.getByRole("button", { name: "下一步：刻字" }).click();
    await p.fill("#words", "olu wallet");
    await p.getByRole("button", { name: "右下角", exact: true }).click();
    await p.getByRole("button", { name: "预览效果", exact: true }).click();
    await p.getByRole("button", { name: "保存定制", exact: true }).click();
    const saved = calls.find((c) => c[0] === "atelierSave")[1];
    assert.equal(saved.finish.layers[0].angle, 30);
    assert.equal(saved.finish.text, "olu wallet");
    assert.equal(saved.finish.x, 75);
    assert.equal(saved.finish.layers[0].grid.length, 108);
    assert.equal(saved.finish.layers[0].pose, undefined);
    await p.evaluate((saved) => {
      postMessage({ atelier: "close" }, "*");
      postMessage({ ...fx.edit, finish: saved.finish }, "*");
    }, saved);
    await p.locator(".layer").click();
    await p.getByRole("slider", { name: "旋转", exact: true }).fill("-15");
    assert.equal(await p.getByRole("button", { name: "更多工具" }).count(), 0);
    await p.getByRole("button", { name: "自制", exact: true }).click();
    await p.getByPlaceholder("刺绣短句").fill("STUDIO");
    await p.getByRole("button", { name: "放置", exact: true }).click();
    await p.mouse.click(
      host.x + host.width * 0.54,
      host.y + host.height * 0.48,
    );
    assert.equal(await p.locator(".layer").count(), 2);
    await p.getByRole("button", { name: "配色", exact: true }).click();
    await p.locator(".swatches button").first().click();
    await p.getByRole("button", { name: "展开钱包", exact: true }).click();
    await p.waitForTimeout(650);
    await p.getByRole("button", { name: "合上钱包", exact: true }).click();
    await p.getByRole("button", { name: "贴纸", exact: true }).click();
    for (const width of [768, 1024, 1920, 3840]) {
      await p.setViewportSize({ width, height: 900 });
      assert(
        await p
          .locator("#filters")
          .evaluate(
            (e) =>
              e.scrollWidth <= e.clientWidth + 1 &&
              getComputedStyle(e).userSelect === "none",
          ),
      );
    }
    await p.setViewportSize({ width: 1366, height: 900 });
    await p.evaluate(() => {
      postMessage({ atelier: "close" }, "*");
      postMessage(
        {
          boutique: "enter",
          lang: "zh",
          title: "Marlow",
          order: Object.keys(fx.styles),
          styles: fx.styles,
          prices: Object.fromEntries(
            Object.keys(fx.styles).map((k) => [k, 180]),
          ),
          owned: [{ kind: "fern", slot: 5 }],
        },
        "*",
      );
    });
    await p.getByRole("button", { name: /我想看看钱包/ }).click();
    assert.equal(await p.locator(".items button").count(), 8);
    await p.locator(".items button").last().click();
    await p.getByRole("button", { name: "购买 · $180", exact: true }).click();
    await p.getByRole("button", { name: "返回", exact: true }).click();
    await p.getByRole("button", { name: /改一下自己的钱包/ }).click();
    await p.getByRole("button", { name: "进入定制", exact: true }).click();
    assert.equal(calls.find((c) => c[0] === "boutiqueDIY")[1].slot, 5);
    assert(calls.find((c) => c[0] === "boutiqueBuy"));
    await p.evaluate(() => postMessage({ boutique: "close" }, "*"));
    await p.waitForSelector("#wallet-commerce", { state: "detached" });
    await p.evaluate(() =>
      postMessage(
        {
          walletForm: {
            id: 4,
            title: "Pocket",
            lang: "en",
            fields: [
              {
                type: "select",
                label: "Item",
                options: [{ value: "7", label: "Saddle" }],
              },
            ],
          },
        },
        "*",
      ),
    );
    await Promise.all([
      p.waitForResponse((r) => r.url().endsWith("/walletFormResult")),
      p.getByRole("button", { name: "Confirm" }).click(),
    ]);
    assert.deepEqual(calls.find((c) => c[0] === "walletFormResult")[1], {
      id: 4,
      values: ["7"],
    });
    await p.evaluate(() => postMessage({ walletForm: false }, "*"));
    await p.waitForSelector("dialog[open]", { state: "detached" });
    assert.equal(await p.locator('iframe[title="Field reader"]').count(),0);
    await p.setViewportSize({width:960,height:1536}); // Match the dedicated DUI texture, not the game viewport.
    await p.goto(`http://127.0.0.1:${server.address().port}/web/reader.html?surface=prop`);
    await p.evaluate(()=>postMessage({readerState:{mode:'inventory',cards:[{slot:3,kind:'driver'}],zh:true,result:{status:'reject',name:'Casey Vale'}}},'*'));
    await p.getByText('登记不符',{exact:true}).waitFor();
    await p.route('https://wallet.fixture/readerAction',route=>route.fulfill({contentType:'application/json',body:'true',headers:{'access-control-allow-origin':'*'}}));
    const [action]=await Promise.all([p.waitForRequest(r=>r.url().endsWith('/readerAction')),p.evaluate(()=>{const b=document.querySelector('[data-act=scan]').getBoundingClientRect();postMessage({touch:{u:(b.left+b.width/2)/innerWidth,v:(b.top+b.height/2)/innerHeight}},'*')})]);
    assert.deepEqual(action.postDataJSON(),{op:'scan',mode:'inventory',slot:3});
    assert.deepEqual(errors, []);
    console.log(
      "PASS compiled React shop/DIY, sticker grid, saved-layer recovery, lettering, integrated tools, buy & customize, teardown",
    );
  } finally {
    server.close();
    await b.close();
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
