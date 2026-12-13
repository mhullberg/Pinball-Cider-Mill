import ImageIO
import SwiftUI

extension Color {
  static let amber = Color(red: 1, green: 0.73, blue: 0.24)
  static let pearl = Color(red: 1, green: 0.95, blue: 0.8)
  static let aqua = Color(red: 0.20, green: 0.98, blue: 0.90)
  static let night = Color(red: 0.018, green: 0.059, blue: 0.082)
  static let ruby = Color(red: 0.91, green: 0.08, blue: 0.14)
}
extension SIMD2 where Scalar == Double {
  var point: CGPoint { CGPoint(x: x, y: y) }
  func disk(_ radius: Double) -> Path {
    Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius))
  }
}

struct Playfield: View {
  static let enamel: Image = {
    guard let url = Bundle.main.url(forResource: "Playfield", withExtension: "png"),
      let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { preconditionFailure("Missing playfield texture") }
    return Image(decorative: image, scale: 1)
  }()
  let mill: Mill
  var body: some View {
    ZStack {

      Canvas { c, size in
        c.draw(Self.enamel, in: CGRect(origin: .zero, size: size))
        c.scaleBy(x: size.width / 180, y: size.height / 240)
        func line(_ a: V, _ b: V, _ w: Double, _ color: Color) {
          var p = Path()
          p.move(to: a.point)
          p.addLine(to: b.point)
          c.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .round))
        }
        func orb(_ p: V, _ r: Double, _ shades: [Color]) {
          c.fill(
            p.disk(r),
            with: .radialGradient(
              Gradient(colors: shades), center: (p - V(r * 0.32, r * 0.43)).point, startRadius: 0,
              endRadius: r * 1.45))
        }
        func label(_ s: String, _ p: V, _ size: Double, _ tint: Color) {
          c.draw(
            Text(s).font(.system(size: size, weight: .black, design: .rounded)).foregroundColor(
              tint), at: p.point)
        }
        let time = Double(mill.ticks) * Mill.dt
        for s in [-1.0, 1.0] {
          let center = V(90 + s * 67, 202)
          for j in 0..<12 {
            let a = Double(j) * Double.pi / 6 + time * s
            let v = V(cos(a), sin(a))
            line(center + v * 11, center + v * 14, 2, .amber)
            line(center + v * 11, center + v * 13, 0.6, .pearl)
          }
          c.stroke(center.disk(11), with: .color(.amber), lineWidth: 1)
          for j in 0..<5 {
            let p = V(90 + s * 72, 61 + Double(j) * 8)
            orb(p, 1.35, [.white, (mill.ticks / 32) % 5 == j ? .amber : .aqua, .night])
          }
        }
        for r in Mill.rails {
          let lit = r.sling && mill.sling[r.a.x < 90 ? 0 : 1] > 0
          line(r.a, r.b, 2 * r.width + 1, .black.opacity(0.85))
          line(r.a, r.b, 2 * r.width, r.sling ? .ruby : .amber)
          line(r.a, r.b, 2 * r.width - 1.3, lit ? .white : .night)
          let n = (r.b - r.a)
          let shift = V(-n.y, n.x) / sqrt(dot(n, n)) * 0.7
          line(r.a + shift, r.b + shift, 0.7, r.sling ? .amber : .aqua)
        }
        for (i, p) in Mill.bumpers.enumerated() {
          let lit = mill.lights & (1 << i) != 0
          let tint: Color = lit ? .amber : .aqua
          orb(p, 20, [tint.opacity(0.48), .clear])
          orb(p, 14, [.white, .amber, .brown, .black])
          orb(p, 13, [.black, .night, .black])
          for k in 0..<16 {
            let a = Double(k) * Double.pi / 8
            let v = V(cos(a), sin(a))
            line(p + v * 10.6, p + v * 12, 1.2, k % 2 == 0 ? tint : .pearl)
          }
          c.stroke(p.disk(9.8), with: .color(tint), lineWidth: 0.6)
          orb(p, 9.3, lit ? [.pearl, .amber, .orange, .brown] : [.pink, .ruby, .red, .black])
          label("100", p, 5.1, .pearl)
          var shine = Path()
          shine.addArc(
            center: p.point, radius: 7, startAngle: .degrees(205), endAngle: .degrees(270),
            clockwise: false)
          c.stroke(shine, with: .color(.white.opacity(0.8)), lineWidth: 0.9)
          let f = Double(mill.flash[i]) / 40
          if f > 0 {
            c.stroke(p.disk(14 + 7 * (1 - f)), with: .color(.pearl.opacity(f)), lineWidth: 1.6)
          }
        }
        label(
          mill.messageTicks > 0 ? mill.message : "C I D E R   M I L L", V(90, 132),
          mill.messageTicks > 0 ? 6 : 4.4, mill.messageTicks > 0 ? .amber : .pearl.opacity(0.48))
        for j in 0..<3 {
          orb(
            V(79 + Double(j) * 11, 142), 2.3,
            mill.lights & (1 << j) != 0 ? [.white, .amber, .orange] : [.gray, .night])
        }
        for i in 0..<2 {
          let rail = mill.leaf(i)
          let a = rail.a
          let b = rail.b
          let d = b - a
          let n = V(-d.y, d.x) / 25
          var leaf = Path()
          leaf.move(to: a.point)
          leaf.addCurve(
            to: b.point, control1: (a + d * 0.15 + n * 9).point,
            control2: (b - d * 0.35 + n * 4).point)
          leaf.addCurve(
            to: a.point, control1: (b - d * 0.35 - n * 4).point,
            control2: (a + d * 0.15 - n * 9).point)
          let mid = (a + b) / 2
          c.fill(
            leaf,
            with: .linearGradient(
              Gradient(colors: [.green, .mint, .green, Color(red: 0.02, green: 0.25, blue: 0.08)]),
              startPoint: (mid - 4 * n).point, endPoint: (mid + 5 * n).point))
          c.stroke(leaf, with: .color(.amber), lineWidth: 0.9)
          for k in 1...4 {
            let f = Double(k) * 0.15
            let p = a + d * f
            for s in [-1.0, 1.0] {
              line(p, p + 0.16 * d + n * s * (4.2 - 3 * f), 0.38, .pearl.opacity(0.75))
            }
          }
          line(a, b, 0.6, .pearl)
          orb(a, 3.6, [.pearl, .amber, .brown])
          orb(a, 2.5, [.white, .gray, .night])
        }
        for ball in mill.balls where ball.live {
          let p = ball.p
          for i in (1...6).reversed() {
            c.fill(
              (p - ball.v * Double(i) * 0.008).disk(4.5 - Double(i) / 2),
              with: .color(Color.orange.opacity(Double(7 - i) / 32)))
          }
          c.fill((p + V(0, 1)).disk(5.4), with: .color(.black.opacity(0.5)))
          orb(p, 5.1, [.orange, .ruby, .red, Color(red: 0.35, green: 0, blue: 0.03)])
          c.stroke(p.disk(5.1), with: .color(.pearl), lineWidth: 0.38)
          let stem = V(sin(ball.spin), -cos(ball.spin))
          let tip = p + stem * 6.7
          line(p + 4 * stem, tip, 0.9, .brown)
          line(tip, tip + V(-stem.y, stem.x) * 2.5, 1.7, .green)
          c.fill((p - V(1.8, 2.4)).disk(1.15), with: .color(.white))
        }
      }
    }.aspectRatio(0.75, contentMode: .fit)
  }
}
