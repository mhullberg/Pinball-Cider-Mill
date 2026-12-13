const W = 1200,
  H = 675,
  R = 12,
  dt = 1 / 480,
  clamp = (v, a, b) => Math.max(a, Math.min(b, v)),
  dist = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
const factory = { gravity: "down", slope: 6.5, goal: 8, save: 8, parts: [] };
const rails = [],
  push = (a, b, c, d, s = false) => rails.push({ a, b, c, d, s });
push(166, 35, 1034, 35);
for (let side of [0, 1]) {
  const X = (x) => (side ? 1200 - x : x);
  const edge = [
    [166, 35],
    [85, 78],
    [38, 150],
    [38, 390],
    [65, 449],
    [128, 486],
    [195, 578],
  ];
  const mid = [
    [352, 486],
    [290, 578],
  ];
  const sling = [
    [84, 353],
    [160, 437],
    [88, 408],
    [84, 353],
  ];
  for (let path of [edge, mid, sling])
    for (let i = 1; i < path.length; i++)
      push(
        X(path[i - 1][0]),
        path[i - 1][1],
        X(path[i][0]),
        path[i][1],
        path === sling && i === 1,
      );
  push(X(352), 486, X(600), 385);
  for (const [x, y] of [
    [208, 201],
    [297, 175],
    [274, 263],
    [448, 104],
    [527, 172],
    [428, 243],
  ])
    factory.parts.push({ type: "bumper", x: X(x), y, points: 100 });
  for (const [x, y] of [
    [122, 137],
    [368, 321],
  ])
    factory.parts.push({ type: "star", x: X(x), y, points: 250 });
}
factory.parts.push({ type: "spinner", x: 600, y: 273, points: 300 });
const pivots = [128, 352, 848, 1072],
  rad = (t) => ({ bumper: 28, star: 17, spinner: 22 })[t];
const copy = (o) => JSON.parse(JSON.stringify(o));
function validate(t) {
  if (!t || !Array.isArray(t.parts) || t.parts.length > 32 || !t.parts.length)
    throw Error("Use 1–32 parts.");
  for (let [key, lo, hi] of [
    ["goal", 3, 30],
    ["slope", 4, 10],
    ["save", 0, 20],
  ])
    if (
      !Number.isFinite(t[key]) ||
      t[key] < lo ||
      t[key] > hi ||
      (key !== "slope" && !Number.isInteger(t[key]))
    )
      throw Error(key + " must be " + lo + "–" + hi);
  for (let [i, p] of t.parts.entries()) {
    if (
      !p ||
      !["bumper", "star", "spinner"].includes(p.type) ||
      ![p.x, p.y, p.points].every(Number.isInteger) ||
      p.points < 10 ||
      p.points > 5000
    )
      throw Error("Choose a bumper, star or spinner worth 10–5000.");
    const r = rad(p.type);
    if (
      [225, 975].some((x) => dist(p, { x, y: 368 }) < r + R + 4) ||
      p.x < 80 ||
      p.x > 1120 ||
      p.y < 55 + r ||
      p.y > 350 ||
      (Math.abs(p.x - 600) > 170 && p.y > 322) ||
      (Math.abs(600 - p.x) < 100 && p.y > 300) ||
      Math.min(p.x, 1200 - p.x) + p.y < 226 ||
      (Math.min(p.x, 1200 - p.x) < 180 && p.y > 300)
    )
      throw Error("Keep parts inside the open playfield.");
    if (t.parts.slice(0, i).some((q) => dist(q, p) < r + rad(q.type) + 28))
      throw Error("Leave room for an apple between parts.");
  }
  if (!["up", "down", "left", "right", "split"].includes(t.gravity))
    throw Error("Select a gravity direction.");
  return {
    gravity: t.gravity,
    goal: t.goal,
    slope: t.slope,
    save: t.save,
    parts: t.parts.map(({ type, x, y, points }) => ({ type, x, y, points })),
  };
}
function arm(i, ang) {
  let a = pivots[i],
    b = 486;
  return {
    a,
    b,
    flipper: true,
    c: a + (i % 2 ? -1 : 1) * 90 * Math.cos(ang),
    d: b + 90 * Math.sin(ang),
  };
}
function hit(b, x, y, r, u = 0, v = 0, kick = 0) {
  let dx = b.x - x,
    dy = b.y - y,
    d = Math.hypot(dx, dy);
  if (d >= R + r) return 0;
  let nx = d ? dx / d : 0,
    ny = d ? dy / d : -1;
  b.x = x + nx * (R + r);
  b.y = y + ny * (R + r);
  let speed = -(nx * (b.u - u) + ny * (b.v - v));
  if (speed <= 0) return 0;
  let j = 1.77 * speed,
    f = clamp(
      ((b.u - u) * ny - (b.v - v) * nx + R * b.spin) / 3.5,
      -0.18 * j,
      0.18 * j,
    );
  if (speed > 30) j += kick;
  b.u += nx * j - ny * f;
  b.v += ny * j + nx * f;
  b.spin -= (2.5 * f) / R;
  return speed;
}
function wall(b, { a, b: y, c, d, s, flipper }, omega = 0) {
  let x = c - a,
    h = d - y,
    t = clamp(((b.x - a) * x + (b.y - y) * h) / (x * x + h * h), 0, 1);
  return hit(
    b,
    a + x * t,
    y + h * t,
    flipper ? 8 : 5,
    -omega * h * t,
    omega * x * t,
    s ? 205 : 0,
  );
}
const gate = [
  { ...rails[0], c: 528 },
  { ...rails[0], a: 672 },
];
class Mill {
  constructor(t, emit = () => {}) {
    this.t = t;
    this.emit = emit;
    this.parts = t.parts.map((p) => ({ ...p, hot: 0, lit: false }));
    this.clock = 0;
    this.balls = [];
    this.angle = pivots.map(() => 0.37);
    this.round = 0;
    this.score = 0;
    this.hits = 0;
    this.streak = 0;
    this.best = 0;
    this.last = -5;
    this.multi = 1;
    this.rush = 0;
    this.nudge = 0;
    this.presses = [0, 0];
    this.jackpots = 0;
    this.stars = 0;
    this.mode = "ready";
    this.wheel = 0;
  }
  spawn(i) {
    this.balls.push({
      side: this.t.gravity === "split" && i ? 1 : 0,
      x: i ? 975 : 225,
      y: 368,
      u: i ? -189 : 189,
      v: -730,
      spin: 0,
      rot: 0,
      tail: [],
      slow: 0,
    });
  }
  launch() {
    if (this.mode !== "ready") return;
    this.round++;
    this.mode = "play";
    this.save = this.clock + this.t.save;
    this.spawn(this.round % 2 === 0);
    this.emit("WAVE " + this.round, 600, 380, 1);
  }
  bump(sign) {
    if (this.mode === "play" && this.clock >= this.nudge) {
      for (let b of this.balls) b.u += sign * 134;
      this.nudge = this.clock + 0.42;
      this.emit("", 600, 440, 0.4);
    }
  }
  reward(p, side) {
    let now = this.clock;
    this.streak = now - this.last < 1.8 ? this.streak + 1 : 1;
    this.best = Math.max(this.streak, this.best);
    this.last = now;
    this.hits++;
    this.multi = Math.min(5, 1 + Math.floor(this.streak / 4));
    let points = p.points * this.multi * (now < this.rush ? 2 : 1);
    this.score += points;
    p.hot = now + 0.14;
    this.emit("+" + points, p.x, p.y, 0.7, side);
    if (p.type === "spinner") {
      this.wheel += 8;
      this.score += 500;
      this.emit("SPIN +500", 600, 334, 0.8);
    }
    if (p.type === "star") {
      p.lit = true;
      this.stars++;
      if (this.parts.every((q) => q.type !== "star" || q.lit)) {
        this.jackpots++;
        this.score += 5000;
        this.rush = now + 15;
        for (let q of this.parts) q.lit = false;
        this.emit("JACKPOT  +5000", 600, 190, 1);
      }
    }
    if (this.hits % this.t.goal === 0) {
      this.rush = Math.max(this.rush, now + 12);
      this.score += 1000;
      this.emit("CIDER RUSH  ×2", 600, 240, 1);
      for (let i = 0; i < 2 && this.balls.length < 4; i++)
        if (this.balls.every((b) => dist(b, { x: i ? 975 : 225, y: 368 }) > 26))
          this.spawn(i);
    }
  }
  step(keys) {
    if (this.mode !== "play") return;
    const now = (this.clock += dt);
    if (now - this.last >= 1.8) {
      this.multi = 1;
      this.streak = 0;
    }
    const arms = this.angle.map((a, i) => {
      let next = clamp(a + (keys[i] ? -16 : 9) * dt, -0.48, 0.37);
      this.angle[i] = next;
      if (a === 0.37 && keys[i]) this.emit("", pivots[i], 486, 0.23);
      return [arm(i, next), ((i % 2 ? -1 : 1) * (next - a)) / dt];
    });
    const g = (9.81 * 2 * R) / 0.027,
      slope = (this.t.slope * Math.PI) / 180;
    for (let i = this.balls.length - 1; i >= 0; i--) {
      const b = this.balls[i];
      b.v += ((g * Math.sin(slope) * 5) / 7) * dt;
      let speed = Math.hypot(b.u, b.v),
        drag = Math.max(
          0,
          1 - (g * 0.014 * Math.cos(slope) * dt) / (speed || 1),
        );
      b.u *= drag;
      b.v *= drag;
      b.spin *= 1 - 1.6 * dt;
      b.rot += (b.u / R + b.spin) * dt;
      b.x += b.u * dt;
      b.y += b.v * dt;
      for (let j = 0; j < i; j++) {
        let q = this.balls[j],
          d = dist(b, q);
        if (b.side !== q.side || d >= 2 * R) continue;
        let x = d ? (b.x - q.x) / d : 1,
          y = d ? (b.y - q.y) / d : 0,
          h = R - d / 2;
        b.x += x * h;
        b.y += y * h;
        q.x -= x * h;
        q.y -= y * h;
        let impulse = 0.95 * Math.min(0, (b.u - q.u) * x + (b.v - q.v) * y);
        b.u -= impulse * x;
        b.v -= impulse * y;
        q.u += impulse * x;
        q.v += impulse * y;
      }
      if (this.t.gravity === "split" && b.y < 35 && b.x > 528 && b.x < 672) {
        b.x = 1200 - b.x;
        b.y = 70 - b.y;
        b.v *= -1;
        b.u *= -1;
        b.side = 1 - b.side;
      }
      for (let r of rails) {
        if (this.t.gravity === "split" && r === rails[0]) {
          wall(b, gate[0]);
          wall(b, gate[1]);
          continue;
        }
        const impact = wall(b, r);
        if (impact > 140) this.emit("", b.x, b.y, Math.min(1, impact / 1400));
      }
      for (let [r, w] of arms) {
        let impact = wall(b, r, w);
        if (impact > 100) this.emit("", b.x, b.y, Math.min(1, impact / 900));
      }
      for (let p of this.parts) {
        let ready = p.hot <= now;
        let energy = hit(b, p.x, p.y, rad(p.type), 0, 0, ready ? 295 : 0);
        if (energy > 30 && ready) this.reward(p, b.side);
      }
      b.slow = speed < 25 ? b.slow + dt : 0;
      if (b.slow > 1.6) {
        b.v = -520;
        b.u = b.x < 600 ? 100 : -100;
        b.slow = 0;
      }
      if (b.y > 559) {
        this.balls.splice(i, 1);
        let right = b.x > 600;
        if (now < this.save && this.balls.length === 0) {
          this.spawn(right);
          this.emit("BALL SAVED", 600, 378, 0.8);
        } else {
          this.presses[+right]++;
          this.score += 50;
          this.emit("+50", b.x, 542, 0.45);
          if (this.presses.every((v) => v > 0)) {
            this.score += 2000;
            this.presses = [0, 0];
            this.emit("TWIN PRESS +2000", 600, 310, 1);
          }
        }
        if (!this.balls.length) this.mode = this.round === 3 ? "over" : "ready";
      }
    }
  }
}
