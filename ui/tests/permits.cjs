const { chromium } = require("playwright-core"),
  assert = require("node:assert/strict"),
  fs = require("node:fs"),
  http = require("node:http"),
  path = require("node:path");
(async () => {
  const root = path.resolve(__dirname, "../.."),
    server = http.createServer((q, r) => {
      const file = path.join(root, new URL(q.url, "http://local").pathname);
      if (!fs.existsSync(file) || !fs.statSync(file).isFile())
        return r.writeHead(404).end();
      r.end(fs.readFileSync(file));
    });
  await new Promise((ok) => server.listen(0, "127.0.0.1", ok));
  const b = await chromium.launch({
    executablePath: process.env.CHROME_BIN || "google-chrome",
  });
  try {
    const p = await b.newPage({ viewport: { width: 1440, height: 850 } }),
      errors = [];
    p.on("pageerror", (e) => errors.push(e.message));
    let draft,
      revision = 0,
      assets = "";
    await p.route("https://olu_wallet/permitDesk", async (route) => {
      const a = route.request().postDataJSON();
      let res = { ok: true };
      if (a.op === "list")
        res.templates = draft ? [{ key: draft.key, title: draft.title }] : [];
      if (a.op === "save" || a.op === "publish") {
        draft = a.layout;
        res.meta = {
          key: a.key,
          version: ++revision,
          live: a.op === "publish" ? revision : 0,
        };
      }
      if (a.op === "upload") {
        assert.equal(a.offset, assets.length + 1);
        assets += a.part;
        if (a.done) res.id = 1;
      }
      await route.fulfill({
        contentType: "application/json",
        body: JSON.stringify(res),
        headers: { "access-control-allow-origin": "*" },
      });
    });
    await p.goto(
      `http://127.0.0.1:${server.address().port}/web/permit-desk.html`,
    );
    await p.evaluate(() =>
      postMessage(
        {
          permitStart: true,
          lang: "zh",
          players: [{ id: 12, cid: "A", name: "Mara Vega" }],
        },
        location.origin,
      ),
    );
    await p.getByText("空白底板", { exact: true }).waitFor();
    await p.locator("#key").fill("county_carry");
    await p.locator("#title").fill("洛圣都郡 · 携带许可");
    await p.locator("#arrange").click();
    await p.getByRole("button", { name: "01" }).first().waitFor();
    const box = await p.locator('#card').boundingBox();
    const drag = async (x, y, dx, dy) => {
      await p.mouse.move(box.x + box.width*x/1000, box.y + box.height*y/625);
      await p.mouse.down();
      await p.mouse.move(box.x + box.width*(x+dx)/1000, box.y + box.height*(y+dy)/625,{steps:4});
      await p.mouse.up();
    };
    await drag(110,250,24,14);
    const metric = async k => Number(await p.locator('#metric-'+k).inputValue());
    const x = await metric('x'), y = await metric('y');
    assert(Math.abs(x-53)<=2 && Math.abs(y-178)<=2);
    await drag(x+228,y+298,18,20);
    assert(Math.abs((await metric('w'))-246)<=2 && Math.abs((await metric('h'))-318)<=2);
    await p.locator('#undo').click();
    await p.locator('#undo').click();
    await p.locator("#file").setInputFiles({
      name: "stamp.png",
      mimeType: "image/png",
      buffer: Buffer.from(
        await p.evaluate(() => {
          const c = document.createElement("canvas");
          c.width = c.height = 32;
          const g = c.getContext("2d");
          g.fillStyle = "#831";
          g.fillRect(3, 3, 16, 16);
          return c.toDataURL().split(",")[1];
        }),
        "base64",
      ),
    });
    await p.waitForFunction(() =>
      document.querySelector("#props input[type=range]"),
    );
    await p.locator("#props input[type=range]").last().fill("48");
    await p.locator("#save").click();
    await p.getByText("草稿已保存", { exact: true }).waitFor();
    assert(draft.layers.some((l) => l.type === "image" && l.opacity === 48));
    assert.equal(draft.key, "county_carry");
    await p.locator("#publish").click();
    await p.locator("#confirm [value=yes]").click();
    await p.getByText("已发布 · 版本 2", { exact: true }).waitFor();
    assert.equal(revision, 2);
    await p.locator("#remove").click();
    await p
      .locator("#layers button")
      .filter({ hasText: "照片" })
      .first()
      .click();
    if (process.env.PERMIT_SCREENSHOT)
      await p.screenshot({ path: process.env.PERMIT_SCREENSHOT });
    assert.deepEqual(errors, []);
    console.log(
      "PASS: bilingual canvas, county layout, field and portrait layers, PNG import, opacity, draft and publish",
    );
  } finally {
    await b.close();
    server.close();
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
