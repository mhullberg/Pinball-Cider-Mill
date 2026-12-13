import Foundation

typealias V = SIMD2<Double>
func dot(_ a: V, _ b: V) -> Double { a.x * b.x + a.y * b.y }
struct Apple {
  var p, v: V
  var live = true
  var spin = 0.0
  var yaw = 0.0
}
struct Rail {
  let a, b: V
  var width = 2.5
  var sling = false
}
struct Mill {
  enum Phase { case ready, playing, paused, between, over }
  enum Sound { case flip, pop, bonus, drain, launch, sling, rubber, metal, leaf }
  static let dt = 1.0 / 240
  static let bumpers = [V(50, 58), V(130, 58), V(90, 93)]
  static let rails: [Rail] = {
    var list = [Rail(a: V(38, 11), b: V(142, 11))]
    for sign in [-1.0, 1.0] {
      func pt(_ x: Double, _ y: Double) -> V { V(90 + sign * x, y) }
      let wall = [pt(52, 11), pt(80, 39), pt(80, 139), pt(70, 157), pt(34, 178), pt(23, 204)]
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
  var sounds = [Pulse]()
  var lastPulse = [Sound: Int]()
  mutating func emit(_ kind: Sound, _ energy: Double = 0.012) {
    guard energy > 0.00009, ticks - (lastPulse[kind] ?? -100) >= 7 else { return }
    lastPulse[kind] = ticks
    sounds.append(Pulse(kind: kind, tick: ticks, energy: energy))
  }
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
    emit(.launch)
    announce("WAVE \(wave)")
  }
  mutating func announce(_ text: String) {
    message = text
    messageTicks = 240
  }
  mutating func flip(_ i: Int, _ down: Bool) {
    guard phase == .playing else { return }
    if down && !held[i] { emit(.flip) }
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
    for j in 0..<2 where sling[j] > 0 { sling[j] -= 1 }
    for _ in 0..<Table.slices { slice() }
    if live == 0 {
      wait += 1
      if wait >= 240 {
        phase = wave == 3 ? .over : .between
        held = [false, false]
      }
    }
  }

  mutating func slice() {
    var omega = V.zero
    for i in 0..<2 {
      let old = angles[i]
      angles[i] = max(0, min(51, old + (held[i] ? 920 : -510) * Table.h))
      omega[i] = (i == 0 ? -1 : 1) * (angles[i] - old) * Double.pi / 180 / Table.h
    }
    let leaves = [leaf(0), leaf(1)]
    for i in balls.indices where balls[i].live {
      var ball = balls[i]
      ball.roll()
      for j in 0..<i where balls[j].live {
        let speed = ball.collide(&balls[j])
        if speed > 0 { emit(.metal, Table.joules(speed) * 0.5) }
      }
      for r in Self.rails {
        let j = r.a.x < 90 ? 0 : 1
        let powered = r.sling && sling[j] == 0
        let speed = ball.strike(r, kick: powered ? 88 : 0)
        if speed > 12 && powered {
          score += 25
          sling[j] = 36
          emit(.sling, Table.joules(speed) + 0.005)
        } else if speed > 0 {
          emit(.rubber, Table.joules(speed))
        }
      }
      for (j, p) in Self.bumpers.enumerated() {
        let speed = ball.hit(p, 18, .zero, flash[j] == 0 ? 125 : 0)
        if speed > 12 && flash[j] == 0 {
          flash[j] = 40
          lights |= 1 << j
          score += 100
          emit(.pop, Table.joules(speed) + 0.009)
          if lights == 7 {
            lights = 0
            score += 500
            announce("ALL LIT   +500")
            emit(.bonus)
          }
        } else if speed > 0 {
          emit(.rubber, Table.joules(speed))
        }
      }
      for j in 0..<2 {
        let speed = ball.strike(leaves[j], omega[j])
        if speed > 0 { emit(.leaf, Table.joules(speed)) }
      }
      if ball.p.y > 201 && abs(ball.p.x - 90) < 23 {
        ball.live = false
        harvest += 1
        score += 50
        emit(.drain, ball.energy + 0.003)
        if harvest % 3 == 0 {
          score += 250
          announce("CIDER   +250")
          emit(.bonus)
        }
      }
      balls[i] = ball
    }
  }
}
