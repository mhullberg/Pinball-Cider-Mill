const { chromium } = require("./.build/node_modules/playwright-core");
(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.EDGE,
    headless: true,
  });
  try {
    const assert = require("node:assert/strict");
    const errors = [];
    const page = await browser.newPage({
      viewport: { width: 1360, height: 860 },
    });
    page.on("pageerror", (e) => errors.push(e.message));
    page.setDefaultTimeout(5000);
    page.on("console", (m) => console.log(m.text().slice(0, 160)));
    await page.goto(require("node:url").pathToFileURL(__dirname + "/.build/GrandHarvest.html").href);
    await page.waitForTimeout(750);
    const shot = async (s) => {
      await page.waitForTimeout(200);
      await page.screenshot({ path: __dirname + "/.build/" + s + ".png" });
    };
    await shot("attract");
    await page.keyboard.press("Space");
    await page.waitForTimeout(800);
    await shot("play");
    await page.click("#edit", { timeout: 3000 });
    await page.fill("#request", "add two bumpers on the left worth 250 points");
    await page.click("#suggest");
    console.log(await page.locator("#status").innerText());
    await shot("edit");
    await page.click("#accept", { timeout: 2000 });
    await page.selectOption("#gravity", "split");
    await page.click("#play");
    await shot("split");
    await page.click("#edit");
    await page.selectOption("#gravity", "left");
    await page.click("#play");
    await shot("side");
    await page.reload();
    await page.waitForTimeout(300);
    assert.equal(await page.evaluate(() => game.t.gravity), "left");
    await page.click("#edit");
    for (let direction of ["up", "left", "right", "split", "down"]) {
      await page.selectOption("#gravity", direction);
      await page.waitForTimeout(300);
      let pos = await page.evaluate(() => {
        let [a, b, c, d, u, v] = transforms[0],
          r = canvas.getBoundingClientRect();
        return [
          r.x + ((a * 208 + c * 201 + u) * px * r.width) / canvas.width,
          r.y + ((b * 208 + d * 201 + v) * px * r.height) / canvas.height,
        ];
      });
      await page.mouse.click(...pos);
      assert.equal(await page.evaluate(() => selected), 0, direction);
      await page.click("#clear");
    }
    await page.click("#remove");
    await page.click("#cancel");
    await page.keyboard.press("Space");
    await page.keyboard.down("KeyZ");
    await page.waitForTimeout(300);
    assert(await page.evaluate(() => game.angle[0] < 0 && game.angle[2] < 0));
    await page.keyboard.up("KeyZ");
    await page.keyboard.press("Space");
    assert(await page.evaluate(() => paused));
    await page.keyboard.press("Space");
    assert(!(await page.evaluate(() => paused)));
    assert.deepEqual(errors, []);
    console.log(
      "PASS Studio preview, persist, five gravity click transforms, flippers and pause",
    );
  } finally {
    await browser.close();
  }
})();
