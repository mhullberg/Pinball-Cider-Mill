const $ = (id) => document.getElementById(id),
  canvas = $("board"),
  ctx = canvas.getContext("2d"),
  img = new Image();
img.src = artwork;
const tau = Math.PI * 2,
  gold = "#ffca53",
  aqua = "#69ffdf";
function line(x, y, u, v, color, width = 2) {
  ctx.beginPath();
  ctx.moveTo(x, y);
  ctx.lineTo(u, v);
  ctx.strokeStyle = color;
  ctx.lineWidth = width;
  ctx.stroke();
}
function dot(x, y, r, color) {
  ctx.beginPath();
  ctx.arc(x, y, r, 0, tau);
  ctx.fillStyle = color;
  ctx.fill();
}
function shine(x, y, r, colors) {
  let g = ctx.createRadialGradient(x - r * 0.3, y - r * 0.4, 0, x, y, r);
  colors.forEach((c, i) => g.addColorStop(i / (colors.length - 1), c));
  dot(x, y, r, g);
}
function text(s, x, y, size, col = gold) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(-turn);
  ctx.font = "900 " + size + "px system-ui";
  ctx.fillStyle = col;
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.fillText(s, 0, 0);
  ctx.restore();
}
function pin(p, i, t) {
  let { x, y, type, points } = p,
    r = rad(type),
    hot = p.hot > game.clock || (attract && Math.sin(t * 4 - i * 0.67) > 0.6);
  ctx.save();
  ctx.translate(x, y);
  let col = hot || p.lit ? "#fff495" : y < 180 ? "#ffa000" : "#ff2858";
  ctx.shadowColor = col;
  ctx.shadowBlur = hot ? 25 : 9;
  dot(0, 0, r + 2, gold);
  ctx.shadowBlur = 0;
  shine(0, 0, r + 1, ["#fff", "#df8e17", "#54280a", "#ffe48c", "#282018"]);
  dot(0, 0, r - 3, "#071920");
  if (type === "bumper") {
    for (let j = 0; j < 14; j++) {
      let a = (j * tau) / 14;
      dot(Math.cos(a) * 22, Math.sin(a) * 22, 1.5, hot ? aqua : gold);
    }
    shine(0, 0, 19, ["#fff", col, hot ? "#e6820a" : "#9f0919", "#ffb948"]);
    text(points, 0, 1, points > 999 ? 11 : 13, "#fff");
  } else if (type === "star") {
    text("★", 0, 0, 25, p.lit ? aqua : gold);
  } else {
    ctx.rotate(t * 1.6 + game.wheel);
    for (let j = 0; j < 6; j++) {
      ctx.rotate(tau / 6);
      line(4, 0, 16, 0, aqua, 4);
    }
    dot(0, 0, 6, gold);
  }
  if (editing && i === selected) {
    ctx.strokeStyle = aqua;
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.arc(0, 0, r + 7, 0, tau);
    ctx.stroke();
  }
  ctx.restore();
}
function leaf(i) {
  const { a, b, c, d } = arm(i, game.angle[i]);
  ctx.save();
  ctx.translate(a, b);
  ctx.rotate(Math.atan2(d - b, c - a));
  ctx.shadowColor = "#4fff62";
  ctx.shadowBlur = 9;
  ctx.beginPath();
  ctx.moveTo(0, 0);
  ctx.bezierCurveTo(20, -21, 59, -18, 94, 0);
  ctx.bezierCurveTo(66, 15, 24, 22, 0, 0);
  let g = ctx.createLinearGradient(0, -14, 0, 14);
  ["#edffa1", "#54c527", "#028646", "#103c28"].forEach((c, j) =>
    g.addColorStop(j / 3, c),
  );
  ctx.fillStyle = g;
  ctx.fill();
  ctx.lineWidth = 2;
  ctx.strokeStyle = "#fff391";
  ctx.stroke();
  ctx.shadowBlur = 0;
  for (let j = 15; j < 68; j += 14)
    for (let s of [-1, 1])
      line(j, 0, j + 12, s * (j > 53 ? 6 : 10), "#ffef85", 1.5);
  line(0, 0, 90, 0, "#edff94");
  shine(0, 0, 12, ["white", gold, "#704109", "#ffea79"]);
  ctx.restore();
}
let turn = 0,
  transforms = [],
  viewSize = "",
  px = 1;
function fit() {
  const dir = game.t.gravity,
    split = dir === "split",
    wide = ["up", "down"].includes(dir);
  const w = wide ? W : split ? H * 2 - 70 : H,
    h = wide ? H : W;
  const ratio = Math.min(
    $("stage").clientWidth / w,
    $("stage").clientHeight / h,
  );
  px = Math.min(2, Math.max(1, ratio * devicePixelRatio));
  canvas.width = w * px;
  canvas.height = h * px;
  canvas.style.width = w * ratio + "px";
  canvas.style.height = h * ratio + "px";
  let left = [0, -1, 1, 0, 0, W],
    right = [0, 1, -1, 0, H, 0];
  transforms = split
    ? [
        [0, 1, -1, 0, H, 0],
        [0, -1, 1, 0, H - 70, W],
      ]
    : [
        {
          left: right,
          right: left,
          down: [1, 0, 0, 1, 0, 0],
          up: [-1, 0, 0, -1, W, H],
        }[dir],
      ];
  viewSize = dir;
}
new ResizeObserver(fit).observe($("stage"));
function draw(t) {
  if (viewSize !== game.t.gravity) fit();
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.clearRect(0, 0, canvas.width, canvas.height);
  transforms.forEach((tr, side) => {
    turn = Math.atan2(tr[1], tr[0]);
    ctx.save();
    ctx.scale(px, px);
    ctx.transform(...tr);
    ctx.lineCap = "round";
    let split = transforms.length === 2;
    if (split) {
      ctx.beginPath();
      ctx.rect(0, 35, W, H - 35);
      ctx.clip();
    }
    if (img.naturalWidth) ctx.drawImage(img, 0, 0, W, H);
    for (let r of split ? [...gate, ...rails.slice(1)] : rails) {
      const { a, b, c, d, s } = r;
      for (let [w, col] of [
        [12, "#090807"],
        [9, s ? "#ff4634" : "#e6a338"],
        [6, "#3a2112"],
        [2, s ? "#ff7f2a" : "#8fffe9"],
      ])
        line(a, b, c, d, col, w);
    }
    for (let j = 0; j < 18; j++)
      for (let s of [-1, 1])
        dot(
          600 + s * (j * 12 + 8),
          405 + 5 * j,
          2.6,
          Math.floor(t * 8 + j) % 4 === 0 ? "white" : j % 2 ? gold : aqua,
        );
    for (let j = 0; j < game.t.goal; j++) {
      const a = (j * tau) / game.t.goal - Math.PI / 2;
      dot(
        600 + Math.cos(a) * 64,
        581 + Math.sin(a) * 64,
        4,
        j < game.hits % game.t.goal ? aqua : "#91401a",
      );
    }
    game.parts.forEach((p, i) => pin(p, i, t));
    for (let i = 0; i < 4; i++) leaf(i);
    for (let b of game.balls)
      if (b.side === side) {
        if (!editing) {
          b.tail.push([b.x, b.y]);
          if (b.tail.length > 8) b.tail.shift();
        }
        b.tail.forEach(([x, y], j) => dot(x, y, 2 + j, "#ff452b36"));
        ctx.save();
        ctx.translate(b.x, b.y);
        ctx.rotate(b.rot);
        ctx.shadowColor = "#ff4320";
        ctx.shadowBlur = 14;
        shine(0, 0, R, ["#fff", "#ff4937", "#d10018", "#840012", "#ffdec4"]);
        ctx.shadowBlur = 0;
        line(0, -9, 5, -16, "#80ff63", 4);
        ctx.restore();
      }
    for (let e of effects)
      if (e.side === side) {
        let age = t - e.t;
        ctx.globalAlpha = clamp(1 - age * 1.5, 0, 1);
        text(e.s, e.x, e.y - 30 * age, 17, "#fff");
        ctx.globalAlpha = 1;
      }
    ctx.restore();
  });
}
