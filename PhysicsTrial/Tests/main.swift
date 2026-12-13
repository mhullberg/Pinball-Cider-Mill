import Foundation

var g = Mill()
precondition(g.phase == .ready)
g.action()
precondition(g.live == 3 && g.wave == 1)
g.flip(0, true)
for _ in 0..<20 { g.tick() }
precondition(g.angles == [51, 0])
g.action()
let p = g.balls.map(\.p)
for _ in 0..<240 { g.tick() }
precondition(g.balls.map(\.p) == p && g.phase == .paused)
g.action()
g.nudge(1)
let velocity = g.balls[0].v
g.nudge(-1)
precondition(g.balls[0].v == velocity)
for j in 0..<3 {
  g.balls = [Apple(p: Mill.bumpers[j] - V(0, 18), v: V(0, 30))]
  g.tick()
}
precondition(g.score == 800 && g.lights == 0)
g.balls = (0..<3).map { Apple(p: V(75 + Double($0) * 15, 201), v: V(0, 90)) }
for _ in 0..<241 { g.tick() }
precondition(g.score == 1200 && g.phase == .between)
g = Mill()
for wave in 1...3 {
  g.action()
  for t in 0..<240 * 100 where g.phase == .playing {
    if t < 2400 {
      g.flip(0, t % 151 < 28)
      g.flip(1, t % 133 < 35)
    } else {
      g.flip(0, false)
      g.flip(1, false)
    }
    if t % 557 == 0 { g.nudge(t % 2 == 0 ? 1 : -1) }
    g.tick()
    for b in g.balls { precondition(b.p.x.isFinite && b.p.y.isFinite && b.p.x > 0 && b.p.x < 180) }
  }
  print(wave, g.phase, g.score, g.harvest, g.ticks)
  precondition(g.harvest == wave * 3 && g.wave == wave)
}
precondition(g.phase == .over)
g.action()
precondition(g.wave == 1 && g.score == 0 && g.harvest == 0)
print("PASS")

var rolling = Apple(p: .zero, v: .zero)
for _ in 0..<1920 { rolling.roll() }
print("1s roll m, m/s", rolling.p.y * Table.unit, rolling.v.y * Table.unit)
precondition(abs(rolling.v.y * Table.unit - 0.657) < 0.005)
for x in -25...25 {
  for y in 1...40 {
    for spin in [-100.0, 0, 100] {
      var b = Apple(p: V(0, -4.99), v: V(Double(x) * 50, Double(y) * 40), yaw: spin)
      let before = b.energy
      _ = b.hit(.zero, 5)
      precondition(b.energy <= before + 1e-12 && b.v.y < 0)
    }
  }
}
print("6120 passive rebounds passed")
func shot(_ arm: Double) -> Double {
  var a = Apple(p: V(arm, -7.99), v: V(0, 60))
  _ = a.strike(Rail(a: .zero, b: V(25, 0), width: 3), -920 * Double.pi / 180)
  return -a.v.y * Table.unit
}
print("5 vs 23 units outgoing m/s", shot(5), shot(23))
precondition(shot(23) > shot(5) * 3)
var a = Apple(p: V(0, 0), v: V(210, 10))
var b = Apple(p: V(9.99, 0), v: V(10, 50))
let sum = a.v + b.v
let energy = a.energy + b.energy
_ = a.collide(&b)
precondition(a.v + b.v == sum && a.energy + b.energy <= energy && b.v.x == 200 && a.v.x == 20)
print("Pair velocities", a.v, b.v)
var resting = Mill()
resting.action()
resting.balls = [Apple(p: V(90, 75), v: .zero)]
resting.sounds = []
for _ in 0..<480 { resting.tick() }
precondition(resting.sounds.isEmpty && resting.score == 0)
precondition(
  Pulse(kind: .metal, tick: 0, energy: 0.001).strength
    < Pulse(kind: .metal, tick: 0, energy: 0.02).strength)
print("Rest 2s silent")
func replay(_ fps: Int) -> String {
  var c = StepClock()
  var game = Mill()
  var tick = 0
  game.action()
  for _ in 0..<(fps * 10) {
    for _ in 0..<c.count(1 / Double(fps)) {
      game.flip(0, tick % 151 < 28)
      game.flip(1, tick % 133 < 35)
      if tick % 557 == 0 { game.nudge(tick % 2 == 0 ? 1 : -1) }
      game.tick()
      tick += 1
    }
  }
  precondition(tick == 2400 && game.live > 0)
  print("FPS", fps, game.score, game.live, game.sounds.count)
  return "\(game.balls) \(game.sounds) \(game.score) \(game.angles)"
}
let baseline = replay(30)
for fps in [60, 90, 120, 144] { precondition(replay(fps) == baseline) }
var drains = 0
for i in 0..<360 {
  var game = Mill()
  game.action()
  let phi = Double(i) * Double.pi / 180
  game.balls = [Apple(p: V(90, 130), v: V(cos(phi), sin(phi)) * (8 / Table.unit))]
  for t in 0..<480 {
    game.flip(0, t % 123 < 27)
    game.flip(1, t % 154 < 36)
    game.tick()
    let ball = game.balls[0]
    let p = ball.p
    if !ball.live {
      precondition(p.y > 201 && abs(p.x - 90) < 23)
      drains += 1
      break
    }
    precondition(p.x >= 10 && p.x <= 170 && p.y >= 11 && p.y <= 201)
    for r in Mill.rails where !r.sling {
      // The drain guides make this outline concave. Intersect only finite edges.
      guard r.b.y > r.a.y, p.y >= r.a.y, p.y <= r.b.y else { continue }
      let x = r.a.x + (r.b.x - r.a.x) * (p.y - r.a.y) / (r.b.y - r.a.y)
      precondition(x < 90 ? p.x >= x : p.x <= x)
    }
  }
}
print("360 directions at 8 m/s, valid drains in first 2 seconds", drains)
print("PHYSICS PASS")
