let draft,
  preview,
  selected = -1,
  historyStack = [],
  savedGame,
  waiting = null;
function status(s) {
  put("status", s);
}
function display(t) {
  game = new Mill(t);
  game.parts.forEach((p, i) => {
    if (preview && i >= draft.parts.length) p.hot = 1;
  });
  $("gravity").value = t.gravity;
  put(
    "stats",
    t.parts.length +
      " parts • " +
      t.slope +
      "° slope • " +
      t.goal +
      " hits • " +
      t.save +
      " s save",
  );
  $("approval").hidden = !preview;
  $("play").disabled = !!preview;
  $("undo").disabled = !historyStack.length;
  for (let id of [
    "suggest",
    "gravity",
    "update",
    "remove",
    "reset",
    "import",
    "ollama",
    "undo",
    "export",
  ])
    if (id !== "undo" || preview) $(id).disabled = !!preview;
}
function apply(t) {
  try {
    let checked = validate(t);
    historyStack.push(draft);
    draft = checked;
    selected = -1;
    preview = null;
    display(draft);
    status("Draft updated. Save & play to keep it.");
  } catch (e) {
    status(e.message);
    $("gravity").value = draft.gravity;
  }
}
$("edit").onclick = () => {
  if (editing) return;
  savedGame = { game, attract };
  editing = true;
  attract = false;
  held = {};
  effects = [];
  selected = -1;
  preview = null;
  draft = copy(table);
  historyStack = [];
  $("editor").hidden = false;
  display(draft);
  status("Choose a part or describe an edit.");
};
function leave() {
  waiting = null;
  editing = false;
  $("editor").hidden = true;
  held = {};
  messageUntil = 0;
  selected = -1;
}
$("cancel").onclick = () => {
  leave();
  game = savedGame.game;
  attract = savedGame.attract;
  paused = !attract && game.mode === "play";
};
$("play").onclick = () => {
  if (preview) return;
  table = validate(draft);
  const ok = storeValue("pcm2", JSON.stringify(table));
  leave();
  best = +read(bestKey()) || 0;
  attract = true;
  start();
  if (!ok) {
    put("notice", "Storage unavailable • export to keep edits");
    messageUntil = time() + 5;
  }
};
$("gravity").onchange = (e) => apply({ ...draft, gravity: e.target.value });
$("reset").onclick = () => apply(factory);
$("undo").onclick = () => {
  if (historyStack.length) {
    draft = historyStack.pop();
    selected = -1;
    display(draft);
    status("Reverted last edit.");
  }
};
$("clear").onclick = () => {
  selected = -1;
  status("Click open felt to add a part.");
};
$("remove").onclick = () =>
  selected < 0
    ? status("Select a part first.")
    : apply({ ...draft, parts: draft.parts.filter((_, i) => i !== selected) });
function place(x, y) {
  let t = copy(draft);
  t.parts[selected === -1 ? t.parts.length : selected] = {
    type: $("part").value,
    x,
    y,
    points: Number($("value").value),
  };
  apply(t);
}
$("update").onclick = () => {
  if (selected === -1) return status("Select a part first.");
  let p = draft.parts[selected];
  place(p.x, p.y);
};
canvas.onpointerdown = (e) => {
  if (!editing || preview) return;
  let rect = canvas.getBoundingClientRect(),
    X = ((e.clientX - rect.left) * canvas.width) / rect.width / px,
    Y = ((e.clientY - rect.top) * canvas.height) / rect.height / px;
  let [a, b, c, d, u, v] = transforms[+(transforms.length === 2 && X > H - 35)];
  let x = Math.round(a * (X - u) + b * (Y - v)),
    y = Math.round(c * (X - u) + d * (Y - v));
  let i = draft.parts.findIndex((p) => dist(p, { x, y }) < rad(p.type) + 4);
  if (i === -1) return place(x, y);
  selected = i;
  let p = draft.parts[i];
  $("part").value = p.type;
  $("value").value = p.points;
  status("Selected " + p.type + " • move, update or remove it.");
};
function proposal(cmd) {
  try {
    preview = propose(draft, cmd);
    selected = -1;
    display(preview);
    status(
      "Preview • " +
        Object.entries(cmd)
          .map(([k, v]) =>
            k === "add"
              ? v
                  .map(
                    (r) =>
                      (r.count || 1) +
                      " × " +
                      r.type +
                      " @ " +
                      (r.points || 100),
                  )
                  .join(", ")
              : k + " " + v,
          )
          .join(" • "),
    );
  } catch (e) {
    status(e.message);
  }
}
$("suggest").onclick = () => {
  try {
    proposal(offline($("request").value));
  } catch (e) {
    status(e.message);
  }
};
$("accept").onclick = () => apply(preview);
$("reject").onclick = () => {
  preview = null;
  display(draft);
  status("Preview discarded.");
};
const host = window.chrome?.webview;
if (host) {
  $("ollama").hidden = false;
  $("ollama").onclick = () => {
    if (waiting) return;
    waiting = draft;
    status("Asking the first Ollama model on this PC…");
    host.postMessage(
      'Translate this pinball edit into one JSON object. Only include requested fields. Example {"add":[{"type":"bumper","area":"left","count":2,"points":300}],"slope":6.5,"save":8,"goal":8,"gravity":"down"}. Types bumper, star, spinner. Area left, right, center, any. Gravity left, right, up, down or split. Goal is hits to multiball. Save is seconds. Current table ' +
        JSON.stringify(draft) +
        " Request: " +
        $("request").value.slice(0, 1000),
    );
  };
  host.addEventListener("message", (e) => {
    let pending = waiting;
    waiting = null;
    if (!editing || draft !== pending || preview) return;
    try {
      proposal(JSON.parse(e.data));
    } catch {
      status("Local model unavailable or invalid reply. Try Suggest edit.");
    }
  });
}
$("export").onclick = () => {
  let a = document.createElement("a");
  a.href = URL.createObjectURL(
    new Blob([JSON.stringify(draft, null, 2)], { type: "application/json" }),
  );
  a.download = "GrandHarvest.json";
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 1000);
};
$("import").onclick = () => $("file").click();
$("file").onchange = async (e) => {
  let f = e.target.files[0];
  if (!f) return;
  e.target.value = "";
  try {
    if (f.size > 32000) throw Error();
    apply(JSON.parse(await f.text()));
  } catch {
    status("Choose a Grand Harvest JSON table under 32 KB.");
  }
};
