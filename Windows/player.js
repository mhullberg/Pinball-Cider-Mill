let table = factory;
function read(key) {
  try {
    return localStorage.getItem(key);
  } catch {
    return null;
  }
}
function storeValue(key, value) {
  try {
    localStorage.setItem(key, value);
    return true;
  } catch {
    return false;
  }
}
try {
  table = validate(JSON.parse(read("pcm2")));
} catch {}
let rumble = false,
  motor,
  lastBuzz = -1,
  audio,
  muted = false,
  lastSound = -1,
  held = {},
  pad = [],
  previous = [],
  connected = false,
  editing = false,
  attract = true,
  paused = false,
  effects = [],
  messageUntil = 0;
const time = () => performance.now() / 1000;
function enableSound() {
  if (!audio && window.AudioContext) audio = new AudioContext();
  if (audio?.state === "suspended") audio.resume();
}
function cue(s, x, y, power, side = 0) {
  if (s.startsWith("+")) effects.push({ s, x, y, t: time(), side });
  else if (s && !attract) {
    $("notice").hidden = false;
    $("notice").textContent = s;
    messageUntil = time() + 1.35;
  }
  if (rumble && motor && !attract && !editing && time() - lastBuzz > 0.08) {
    lastBuzz = time();
    try {
      motor
        .playEffect("dual-rumble", {
          duration: s ? 70 : 35,
          strongMagnitude: power * 0.55,
          weakMagnitude: power * 0.7,
        })
        .catch(() => {});
    } catch {}
  }
  if (!audio || muted || attract || editing || time() - lastSound < 0.035)
    return;
  lastSound = time();
  const osc = audio.createOscillator(),
    gain = audio.createGain(),
    now = audio.currentTime;
  const hz = s.startsWith("+") ? 520 + game.multi * 55 : s ? 980 : 135;
  osc.type = s ? "sine" : "triangle";
  osc.frequency.setValueAtTime(hz, now);
  osc.frequency.exponentialRampToValueAtTime(
    hz * (s ? 1.5 : 0.45),
    now + 0.065,
  );
  gain.gain.setValueAtTime(0.105 * power, now);
  gain.gain.exponentialRampToValueAtTime(0.0001, now + (s ? 0.31 : 0.09));
  osc.connect(gain).connect(audio.destination);
  osc.start();
  osc.stop(now + 0.35);
}
let game = new Mill(table, cue);
game.launch();
game.spawn(true);
function bestKey() {
  return "gh-best-" + JSON.stringify(table);
}
let best = +read(bestKey()) || 0;
function start() {
  if (editing || $("help").open) return;
  enableSound();
  if (attract || game.mode === "over") {
    game = new Mill(table, cue);
    attract = false;
    effects = [];
  }
  if (game.mode === "ready") {
    game.launch();
    paused = false;
  } else paused = !paused;
  held = {};
  hud();
}
const keys = ["KeyQ", "KeyW", "KeyO", "KeyP"];
function controls() {
  if (attract)
    return pivots.map((x, i) =>
      game.balls.some(
        (b) =>
          b.v > 0 &&
          b.y > 419 &&
          b.y < 498 &&
          Math.abs(b.x - x - (i % 2 ? -52 : 52)) < 59,
      ),
    );
  return keys.map(
    (k, i) =>
      held[k] ||
      (i % 2
        ? held.Slash || held.ArrowRight || pad[5] || pad[7]
        : held.KeyZ || held.ArrowLeft || pad[4] || pad[6]),
  );
}
window.addEventListener("keydown", (e) => {
  if (editing || $("help").open || e.altKey || e.ctrlKey || e.metaKey) return;
  if (e.code === "Space" || e.code.startsWith("Arrow")) e.preventDefault();
  if (e.repeat) return;
  held[e.code] = true;
  if (
    e.code === "Space" ||
    (e.code === "Escape" && !attract && game.mode === "play")
  )
    start();
  if (e.code === "KeyA" || e.code === "KeyD")
    game.bump(e.code === "KeyA" ? -1 : 1);
});
window.addEventListener("keyup", (e) => (held[e.code] = false));
function suspend() {
  held = {};
  if (!attract && game.mode === "play" && !editing) paused = true;
}
window.addEventListener("blur", suspend);
for (let [id, k] of [
  ["left", "KeyZ"],
  ["right", "Slash"],
]) {
  let el = $(id);
  el.onpointerdown = (e) => {
    el.setPointerCapture(e.pointerId);
    held[k] = true;
  };
  el.onlostpointercapture = () => (held[k] = false);
}
function poll() {
  const device = Array.from(navigator.getGamepads?.() || []).find(Boolean);
  if (connected && !device) suspend();
  motor = device?.vibrationActuator;
  $("buzz").hidden = !motor?.playEffect;
  connected = !!device;
  pad = device?.buttons.map((b) => b.pressed) || [];
  if (!editing && !$("help").open) {
    if ((pad[0] && !previous[0]) || (pad[9] && !previous[9])) start();
    for (let i of [14, 15])
      if (pad[i] && !previous[i]) game.bump(i === 14 ? -1 : 1);
  }
  previous = pad;
}
$("pause").onclick = $("start").onclick = start;
$("buzz").onclick = () => {
  rumble = !rumble;
  put("buzz", rumble ? "Rumble on" : "Rumble off");
};
$("sound").onclick = () => {
  enableSound();
  muted = !muted;
  $("sound").textContent = muted ? "Sound off" : "Sound on";
};
$("rules").onclick = () => {
  suspend();
  $("help").showModal();
};
$("close").onclick = () => $("help").close();
$("full").onclick = () =>
  document.fullscreenElement
    ? document.exitFullscreen()
    : document.documentElement.requestFullscreen();
function put(id, value) {
  if ($(id).textContent !== String(value)) $(id).textContent = value;
}
function hud() {
  let g = game,
    now = g.clock,
    go = g.mode === "play",
    over = g.mode === "over",
    rush = g.rush > now,
    stars = g.parts.filter((p) => p.type === "star");
  if (!attract && !editing && g.score > best) {
    best = g.score;
    storeValue(bestKey(), best);
  }
  let side =
    ["left", "right"].includes(g.t.gravity) &&
    !editing &&
    $("stage").clientWidth > 1.52 * $("stage").clientHeight;
  $("ledger").hidden = $("compass").hidden = !side;
  if (side) {
    put("arrow", g.t.gravity === "left" ? "←" : "→");
    put(
      "speed",
      Math.max(
        0,
        ...g.balls.map((b) => (Math.hypot(b.u, b.v) * 0.027) / (2 * R)),
      ).toFixed(2) + " m/s",
    );
    put("streak", g.best + " hits");
    put("jackpots", g.jackpots);
  }
  put("scoreTitle", attract ? "Demo score" : "Score • ×" + g.multi);
  put("score", String(g.score).padStart(7, "0"));
  put("best", String(best).padStart(7, "0"));
  put("wave", Math.max(g.round, 1) + " / 3");
  put("press", g.presses.map((n) => (n ? "●" : "○")).join(" "));
  put(
    "stars",
    stars.length
      ? stars.filter((p) => p.lit).length + " / " + stars.length
      : "—",
  );
  put(
    "mode",
    rush ? "Double points • " + Math.ceil(g.rush - now) + "s" : "Cider rush",
  );
  put("mission", g.t.goal - (g.hits % g.t.goal) + " hits to multiball");
  $("fill").style.width = ((g.hits % g.t.goal) / g.t.goal) * 100 + "%";
  put(
    "state",
    editing
      ? "Studio"
      : attract
        ? "Attract • " + (connected ? "Gamepad" : "Auto play")
        : paused
          ? "Paused"
          : over
            ? "Game over"
            : !go
              ? "Ready"
              : g.balls.length +
                " in play • " +
                (now < g.save
                  ? "Save " + Math.ceil(g.save - now) + "s"
                  : g.streak + " combo"),
  );
  $("card").hidden = editing || (!attract && go && !paused);
  const slogans = [
    "Light every star for a 5,000 point jackpot",
    "Feed both presses for a 2,000 point bonus",
    "Chain hits to raise your multiplier to 5×",
    "Fill the meter to unleash multiball",
  ];
  if (!$("card").hidden) {
    put(
      "title",
      attract
        ? "Grand Harvest"
        : over
          ? "Harvest complete"
          : paused
            ? "Paused"
            : "Wave complete",
    );
    put(
      "eyebrow",
      attract
        ? "✦   Apple Multiball   ✦"
        : "Score   " + g.score.toLocaleString(),
    );
    put(
      "caption",
      attract
        ? slogans[Math.floor(time() / 4) % 4]
        : g.hits +
            " hits   •   " +
            g.best +
            " best combo   •   " +
            g.jackpots +
            " jackpots",
    );
    put(
      "start",
      attract
        ? "▶   Start game"
        : over
          ? "Play again"
          : paused
            ? "Resume"
            : "Launch wave " + (g.round + 1),
    );
  }
  if (messageUntil < time() || editing || paused) $("notice").hidden = true;
  put(
    "pause",
    attract
      ? "Start"
      : over
        ? "Replay"
        : paused
          ? "Resume"
          : go
            ? "Pause"
            : "Next",
  );
  $("pause").disabled = editing;
}
let last = time(),
  acc = 0;
function frame() {
  let t = time();
  poll();
  acc += Math.min(0.1, t - last);
  last = t;
  if (attract && game.mode !== "play") {
    if (game.mode === "over") game = new Mill(table, cue);
    game.launch();
  }
  while (acc >= dt) {
    if (!paused && !editing) game.step(controls());
    acc -= dt;
  }
  effects = effects.filter((e) => t - e.t < 0.7);
  draw(t);
  hud();
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
