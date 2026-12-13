// Small local nearest-example classifier. Numbers and locations are parsed separately.
const corpus = {
  bumper:
    "add bumpers|put pop bumper|build a bumper|more bumpers|another bumper|extra bouncers|place bumpers|add a pop",
  star: "add star targets|place stars|put star|jackpot target|add targets",
  spinner: "add spinners|place a spinner|spin wheel|put spinner",
  gravity:
    "change gravity direction|gravity up|pull towards|pull to left|rotate table|upside down|bottom to top|right to left|left to right|twin mills|split gravity",
  save: "ball save seconds|protect ball|save time",
  goal: "multiball after hits|cider rush goal|hits to multiball",
  slope: "set slope|incline degrees|change pitch|steeper table",
};
function features(s) {
  let words = s.toLowerCase().match(/[a-z]+/g) || [];
  return new Set(
    words
      .filter(
        (w) =>
          ![
            "a",
            "the",
            "at",
            "to",
            "on",
            "in",
            "an",
            "worth",
            "with",
            "for",
            "two",
            "three",
            "four",
            "one",
            "point",
            "points",
            "upper",
            "lower",
          ].includes(w),
      )
      .map((w) => w.replace(/s$/, "")),
  );
}
function classify(s) {
  let input = features(s),
    best = 0,
    label;
  for (let [kind, examples] of Object.entries(corpus))
    for (let phrase of examples.split("|")) {
      let sample = features(phrase);
      let score =
        [...sample].filter((w) => input.has(w)).length /
        Math.sqrt(input.size * sample.size);
      if (score > best) {
        best = score;
        label = kind;
      }
    }
  if (
    best < 0.48 ||
    /^(add|put|place|set|change|build|more|another|extra|rotate)$/.test(
      [...input].join(" "),
    ) ||
    /\b(remove|delete|without|not|don't|move)\b/.test(s)
  )
    throw Error(
      "Try a single request from the examples or select a part on the board.",
    );
  return label;
}
function offline(s) {
  s = s.toLowerCase();
  let kind =
      /gravity|left to right|right to left|bottom to top|top to bottom/.test(s)
        ? "gravity"
        : classify(s),
    n = Number(s.match(/\d+(?:\.\d+)?/)?.[0]);
  if (kind === "gravity") {
    const dir = /split|twin|both|right and left|left and right/.test(s)
      ? "split"
      : /left to right/.test(s)
        ? "right"
        : /right to left/.test(s)
          ? "left"
          : /upside down|bottom to top/.test(s)
            ? "up"
            : /top to bottom|bottom/.test(s)
              ? "down"
              : /top/.test(s)
                ? "up"
                : s.match(/down|up|left|right/)?.[0];
    if (!dir) throw Error("Choose left, right, up, down or split.");
    return { gravity: dir };
  }
  if (["goal", "save", "slope"].includes(kind)) return { [kind]: n };
  let count = s.match(
    /\b(\d+|one|two|three|four)\s+(?:\w+\s+)?(?:bumper|star|target|spinner|pop)/,
  )?.[1];
  return {
    add: [
      {
        type: kind,
        count:
          { one: 1, two: 2, three: 3, four: 4 }[count] || Number(count || 1),
        points: Number(
          s
            .match(/(\d+)\s*(?:pts|points)|worth (\d+)/)
            ?.slice(1)
            .find(Boolean) || 100,
        ),
        area: s.match(/left|right|center/)?.[0] || "any",
      },
    ],
  };
}
function propose(t, cmd) {
  if (
    !cmd ||
    typeof cmd !== "object" ||
    Object.keys(cmd).some(
      (k) => !["add", "slope", "gravity", "save", "goal"].includes(k),
    )
  )
    throw Error("Unsupported edit.");
  let { add = [], ...changes } = cmd,
    next = validate({ ...t, ...changes });
  if (!Array.isArray(add) || add.length > 6)
    throw Error("Use up to six groups.");
  for (let row of add) {
    const { type, count = 1, points = 100, area = "any" } = row;
    if (
      !Number.isInteger(count) ||
      count < 1 ||
      count > 6 ||
      !["bumper", "star", "spinner"].includes(type) ||
      !["any", "left", "right", "center"].includes(area)
    )
      throw Error("Check part type, number and location.");
    for (let i = 0; i < count; i++) {
      let candidate = null,
        max = -1;
      for (let y = 88; y <= 338; y += 16)
        for (let x = 100; x <= 1100; x += 16) {
          const horizontal = {
            up: 1 - x / W,
            down: x / W,
            left: 1 - y / H,
            right: y / H,
            split: x / W,
          }[next.gravity];
          if (
            (area === "left" && horizontal > 0.46) ||
            (area === "right" && horizontal < 0.54) ||
            (area === "center" && Math.abs(horizontal - 0.5) > 0.16)
          )
            continue;
          let p = { type, x, y, points };
          let room = Math.min(
            ...next.parts.map((q) => dist(q, p) - rad(q.type)),
            x - 45,
            1155 - x,
            y - 20,
            398 - y,
          );
          if (room <= max || room < rad(type) + 28) continue;
          try {
            validate({ ...next, parts: [...next.parts, p] });
            candidate = p;
            max = room;
          } catch {}
        }
      if (!candidate)
        throw Error(
          "No safe space there. Try fewer parts or a different area.",
        );
      next.parts.push(candidate);
    }
  }
  if (JSON.stringify(t) === JSON.stringify(next))
    throw Error("This would make no change.");
  return next;
}
