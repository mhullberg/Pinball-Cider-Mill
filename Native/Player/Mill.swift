import Foundation

typealias V = SIMD2<Double>
func dot(_ a: V, _ b: V) -> Double { a.x * b.x + a.y * b.y }
struct Apple {
  var p, v: V
  var live = true
  var spin = 0.0
  mutating func hit(_ center: V, _ radius: Double, _ surface: V = .zero, _ kick: Double = 0) -> Bool
  {
    let delta = p - center
    let d2 = dot(delta, delta)
    guard d2 < radius * radius else { return false }
    let n = d2 > 1e-10 ? delta / sqrt(d2) : V(0, -1)
    p = center + radius * n
    let approach = dot(v - surface, n)
    guard approach < 0 else { return false }
    v += (kick - 1.78 * approach) * n
    return approach < -6
  }
  mutating func strike(_ rail: Rail, _ omega: Double = 0) -> Bool {
    let d = rail.b - rail.a
    let arm = d * min(1, max(0, dot(p - rail.a, d) / dot(d, d)))
    return hit(rail.a + arm, 5 + rail.width, V(-arm.y, arm.x) * omega, rail.sling ? 58 : 0)
  }
}
struct Rail {
  let a, b: V
  var width = 2.5
  var sling = false
}
struct Mill {
  enum Phase { case ready, playing, paused, between, over }
  enum Sound { case flip, pop, bonus, drain, launch, sling }
  static let dt = 1.0 / 240
  static let bumpers = [V(50, 58), V(130, 58), V(90, 93)]
  static let rails: [Rail] = {
    var list = [Rail(a: V(38, 11), b: V(142, 11))]
    for sign in [-1.0, 1.0] {
      func pt(_ x: Double, _ y: Double) -> V { V(90 + sign * x, y) }
      let wall = [pt(52, 11), pt(80, 39), pt(80, 139), pt(70, 157), pt(34, 178)]
      let sling = [pt(58, 115), pt(44, 138), pt(58, 146), pt(58, 115)]
      for (a, b) in zip(wall, wall.dropFirst()) { list.append(Rail(a: a, b: b)) }
      for (a, b) in zip(sling, sling.dropFirst()) {
        list.append(Rail(a: a, b: b, width: 1.5, sling: true))
      }
    }
    return list
  }()
  var phase = Phase.ready
  var score = 0, wave = 0, harvest = 0, lights = 0, ticks = 0
  var message = "", messageTicks = 0, wait = 0, cooldown = 0
  var sounds = [Sound]()
  var held = [false, false], angles = [0.0, 0.0], flash = [0, 0, 0], sling = [0, 0]
  var balls = [
    Apple(p: V(25, 87), v: .zero), Apple(p: V(94, 36), v: .zero), Apple(p: V(118, 127), v: .zero),
  ]
  var live: Int { balls.filter(\.live).count }
  func leaf(_ i: Int) -> Rail {
    let dir = i == 0 ? 1.0 : -1.0
    let a = V(90 - dir * 34, 178)
    let t = (24 - angles[i]) * Double.pi / 180
    return Rail(a: a, b: a + 25 * V(dir * cos(t), sin(t)), width: 3)
  }
  mutating func action() {
    switch phase {
    case .playing:
      phase = .paused
      held = [false, false]
      return
    case .paused:
      phase = .playing
      return
    case .over, .ready: self = Mill()
    case .between: break
    }
    wave += 1
    let w = Double(wave - 1)
    balls = [
      Apple(p: V(22, 107), v: V(57 + 9 * w, -225)), Apple(p: V(158, 107), v: V(-64 - 7 * w, -225)),
      Apple(p: V(90, 26), v: V(wave == 2 ? -81 : 81, 28 + 6 * w)),
    ]
    held = [false, false]
    angles = [0, 0]
    lights = 0
    wait = 0
    cooldown = 0
    phase = .playing
    sounds.append(.launch)
    announce("WAVE \(wave)")
  }
  mutating func announce(_ text: String) {
    message = text
    messageTicks = 240
  }
  mutating func flip(_ i: Int, _ down: Bool) {
    guard phase == .playing else { return }
    if down && !held[i] { sounds.append(.flip) }
    held[i] = down
  }
  mutating func nudge(_ sign: Int) {
    guard phase == .playing, cooldown == 0 else { return }
    for i in balls.indices { balls[i].v.x += Double(sign) * 47 }
    cooldown = 96
  }
  mutating func tick() {
    guard phase == .playing else { return }
    ticks += 1
    if cooldown > 0 { cooldown -= 1 }
    if messageTicks > 0 { messageTicks -= 1 }
    for j in flash.indices where flash[j] > 0 { flash[j] -= 1 }
    var omega = [0.0, 0.0]
    for i in 0..<2 {
      if sling[i] > 0 { sling[i] -= 1 }
      let old = angles[i]
      angles[i] = min(51, max(0, old + (held[i] ? 2.8 : -1.7)))
      omega[i] = (i == 0 ? -1 : 1) * (angles[i] - old) * Double.pi / 180 / Self.dt
    }
    let leaves = [leaf(0), leaf(1)]
    for i in balls.indices where balls[i].live {
      var ball = balls[i]
      ball.v.y += 158 * Self.dt
      ball.p += ball.v * Self.dt
      ball.spin += ball.v.x * Self.dt / 9
      for r in Self.rails where ball.strike(r) && r.sling {
        let j = r.a.x < 90 ? 0 : 1
        if sling[j] == 0 {
          score += 25
          sling[j] = 36
          sounds.append(.sling)
        }
      }
      for (j, p) in Self.bumpers.enumerated() where ball.hit(p, 18, .zero, 86) && flash[j] == 0 {
        flash[j] = 40
        lights |= 1 << j
        score += 100
        sounds.append(.pop)
        if lights == 7 {
          lights = 0
          score += 500
          announce("ALL LIT   +500")
          sounds.append(.bonus)
        }
      }
      for j in 0..<2 { _ = ball.strike(leaves[j], omega[j]) }
      for j in 0..<i where balls[j].live {
        let delta = ball.p - balls[j].p
        let d2 = dot(delta, delta)
        guard d2 < 100 else { continue }
        let d = sqrt(d2)
        let n = d > 0 ? delta / d : V(1, 0)
        ball.p += (10 - d) * 0.5 * n
        balls[j].p -= (10 - d) * 0.5 * n
        let impulse = min(0, 0.95 * dot(ball.v - balls[j].v, n))
        ball.v -= impulse * n
        balls[j].v += impulse * n
      }
      let speed = sqrt(dot(ball.v, ball.v))
      if speed > 300 { ball.v *= 300 / speed }
      if ball.p.y > 201 {
        ball.live = false
        harvest += 1
        score += 50
        sounds.append(.drain)
        if harvest % 3 == 0 {
          score += 250
          announce("CIDER   +250")
          sounds.append(.bonus)
        }
      }
      balls[i] = ball
    }
    if live == 0 {
      wait += 1
      if wait >= 240 {
        phase = wave == 3 ? .over : .between
        held = [false, false]
      }
    }
  }
}
