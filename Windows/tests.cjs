const fs = require("node:fs"),
  vm = require("node:vm");
const assert = require("node:assert/strict");
const core = vm.runInThisContext(
  ["game", "studio"].map((k) => fs.readFileSync(k + ".js", "utf8")).join("\n") +
    "\n;({Mill,dt,hit,wall,validate,factory,propose,offline})",
);
const { Mill, dt, hit, wall, validate, factory, propose, offline } = core;
const off = [0, 0, 0, 0];
const table = validate(factory);
for (let s of ["gravity at the top", "bottom to top", "gravity up"])
  assert.equal(offline(s).gravity, "up");
assert.equal(offline("gravity left and right").gravity, "split");
assert.equal(offline("left to right").gravity, "right");
let altered = propose(
  table,
  offline("add two bumpers on the left worth 250 points"),
);
assert.equal(altered.parts.length, 19);
assert(altered.parts.slice(-2).every((p) => p.x < 600 && p.points === 250));
assert.equal(propose(table, offline("multiball after 5 hits")).goal, 5);
assert.throws(() => validate({ ...table, slope: Infinity }));
assert.throws(() =>
  validate({ ...table, parts: [...table.parts, table.parts[0]] }),
);
assert.throws(() => propose(table, { add: [{ type: "apple", count: 99 }] }));
assert.throws(() => propose(table, { code: "alert()" }));
assert.throws(() =>
  validate({
    ...table,
    parts: [{ x: 225, y: 345, type: "bumper", points: 10 }],
  }),
);
for (let i = 1; i < 101; i++) {
  const b = { x: 0, y: -10, u: i * 17, v: i * 11, spin: i - 40 };
  const energy = () => b.u * b.u + b.v * b.v + 0.4 * (12 * b.spin) ** 2;
  let before = energy();
  hit(b, 0, 0, 1);
  assert(energy() <= before);
}
function shot(x) {
  const b = { x, y: -19, u: 0, v: 60, spin: 0 };
  wall(b, { a: 0, b: 0, c: 90, d: 0, flipper: true }, -16);
  return -b.v;
}
assert(shot(80) > shot(15) * 3);
function replay(gravity, fps) {
  let g = new Mill({ ...table, gravity }),
    ticks = 0;
  g.launch();
  for (let frame = 1; frame <= fps * 8; frame++)
    while (ticks < Math.round(frame / dt / fps)) {
      g.step([ticks % 185 < 30, ticks % 263 < 60, 0, 0]);
      ticks++;
    }
  return JSON.stringify([g.hits, g.score, g.balls, g.angle]);
}
let reference = replay("down", 60);
for (let gravity of ["down", "left", "right", "up"])
  for (let fps of [30, 60, 120, 144])
    assert.equal(replay(gravity, fps), reference);
let twin = new Mill({ ...table, gravity: "split" });
twin.launch();
Object.assign(twin.balls[0], { x: 600, y: 35.1, u: 12, v: -500 });
twin.step(off);
assert.equal(twin.balls[0].side, 1);
assert(twin.balls[0].v > 0);
let round = new Mill(table);
for (let j = 1; j <= 3; j++) {
  round.launch();
  for (let i = 0; i < 480 * 90 && round.balls.length; i++) round.step(off);
  assert.equal(round.mode, j === 3 ? "over" : "ready");
}
assert(round.hits > 0 && round.score > 0);
let bonus = new Mill(table);
bonus.launch();
bonus.balls[0].x = 480; // clear both launch lanes before triggering multiball
for (let p of bonus.parts.filter((p) => p.type === "star")) bonus.reward(p);
assert.equal(bonus.jackpots, 1);
for (let i = 0; i < 4; i++) bonus.reward(bonus.parts[i]);
assert.equal(bonus.balls.length, 3);
console.log(
  "PASS: edit validation, offline suggestions, impact energy, flipper response, 16 replay combinations, twin transfer, three waves, jackpot and multiball",
);

for (let gravity of ["down", "split"]) {
  let crosses = 0,
    escapes = 0,
    high = 0;
  for (let i = 0; i < 24; i++) {
    let m = new Mill({ ...factory, gravity });
    m.launch();
    for (let t = 0; t < 480 * 45; t++) {
      if (t % 500 === i * 15) m.bump(i % 2 ? 1 : -1);
      let old = new Map(m.balls.map((b) => [b, b.side]));
      m.step(pivots.map((x, j) => Math.sin(t * 0.042 + j + i) > 0.6));
      for (let b of m.balls) {
        if (old.has(b) && old.get(b) !== b.side) crosses++;
        if (b.x < 38 || b.x > 1162 || b.y < 35 || b.y > 559) escapes++;
        high = Math.max(high, Math.hypot(b.u, b.v));
      }
      if (!m.balls.length) break;
    }
  }
  assert.equal(escapes, 0);
  if (gravity === "split") assert(crosses > 0);
  console.log(gravity, { crosses, escapes, high });
}
