import Foundation

enum Table {
  static let unit = 0.0027, mass = 0.080, radius = 5.0
  static let slope = 6.5 * Double.pi / 180
  static let gravity = 9.81 * sin(slope) * 5 / 7 / unit
  static let resistance = 0.014 * 9.81 * cos(slope) / unit
  static let slices = 8
  static let h = Mill.dt / Double(slices)
  static func joules(_ speed: Double) -> Double { 0.5 * mass * pow(unit * speed, 2) }
}
struct Pulse {
  let kind: Mill.Sound
  let tick: Int
  let energy: Double
  var strength: Double { min(1, sqrt(energy / 0.035)) }
}
extension Apple {
  // Effective planar energy includes sidespin about the playfield normal.
  var energy: Double { Table.joules(sqrt(dot(v, v))) + 0.4 * Table.joules(Table.radius * yaw) }
  mutating func roll() {
    v.y += Table.gravity * Table.h
    let speed = sqrt(dot(v, v))
    if speed > 0 { v *= max(0, 1 - Table.resistance * Table.h / speed) }
    yaw *= exp(-1.6 * Table.h)
    p += v * Table.h
    spin += (v.x / Table.radius + yaw) * Table.h
  }
  // Coulomb tangential impulse. I = 2/5 mr² gives inverse effective mass 3.5/m.
  mutating func hit(
    _ center: V, _ radius: Double, _ surface: V = .zero, _ kick: Double = 0,
    restitution: Double = 0.77
  ) -> Double {
    let d = p - center
    let d2 = dot(d, d)
    guard d2 < radius * radius else { return 0 }
    let n = d2 > 1e-14 ? d / sqrt(d2) : V(0, -1)
    p = center + n * radius
    let incoming = -dot(v - surface, n)
    guard incoming > 0 else { return 0 }
    let tangent = V(-n.y, n.x)
    let slip = dot(v - surface, tangent) - Table.radius * yaw
    let impulse = incoming * (1 + restitution)
    let friction = min(0.18 * impulse, max(-0.18 * impulse, -slip / 3.5))
    v += tangent * friction
    yaw -= 2.5 * friction / Table.radius
    v += n * (impulse + (incoming > 12 ? kick : 0))
    return incoming
  }
  mutating func strike(_ r: Rail, _ omega: Double = 0, kick: Double = 0) -> Double {
    let d = r.b - r.a
    let arm = d * min(1, max(0, dot(p - r.a, d) / dot(d, d)))
    return hit(r.a + arm, Table.radius + r.width, V(-arm.y, arm.x) * omega, kick)
  }
  mutating func collide(_ other: inout Apple) -> Double {
    let delta = p - other.p
    let d2 = dot(delta, delta)
    guard d2 < 100 else { return 0 }
    let d = sqrt(d2)
    let n = d > 0 ? delta / d : V(1, 0)
    let shift = (10 - d) * 0.5 * n
    p += shift
    other.p -= shift
    let closing = max(0, -dot(v - other.v, n))
    let impulse = n * (0.95 * closing)
    v += impulse
    other.v -= impulse
    return closing
  }
}

// One display interval may cover several whole simulation ticks.
struct StepClock {
  var fraction = 0.0
  mutating func count(_ elapsed: Double) -> Int {
    fraction += max(0, elapsed) / Mill.dt
    let whole = Int(floor(fraction + 1e-9))
    fraction -= Double(whole)
    return whole
  }
}
