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
