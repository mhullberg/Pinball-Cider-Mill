import Combine
import GameController
import SwiftUI

#if os(iOS)
  import UIKit
  import CoreHaptics
#endif

@main
struct Trial {
  @MainActor static func main() {
    #if os(macOS)
      if CommandLine.arguments.contains("--bench") {
        var game = Mill()
        game.action()
        for i in 0..<14400 where game.phase == .playing {
          if i < 2400 {
            game.flip(0, i % 151 < 28)
            game.flip(1, i % 133 < 35)
          } else {
            game.flip(0, false)
            game.flip(1, false)
          }
          if i % 557 == 0 { game.nudge(i % 2 == 0 ? 1 : -1) }
          game.tick()
        }
        precondition(game.harvest == 3 && game.sounds.contains { $0.kind == .leaf })
        print(
          "Wave complete", game.score, "points", game.ticks, "ticks", game.sounds.count, "pulses")
        return
      }
    #endif
    PCM.main()
  }
}
struct PCM: App {
  var body: some Scene {
    #if os(macOS)
      Window("Apple Multiball • Physics Trial", id: "main") {
        Cabinet().frame(minWidth: 700, minHeight: 550)
      }
      .defaultSize(width: 960, height: 780)
    #else
      WindowGroup { Cabinet() }
    #endif
  }
}

@MainActor
final class Session: ObservableObject {
  @Published var mill = Mill()
  @Published var muted = UserDefaults.standard.bool(forKey: "muted")
  @Published var best = UserDefaults.standard.integer(forKey: "highScore")
  private var sound: Chimes?
  private var last = 0.0
  private var stepClock = StepClock()
  #if os(iOS)
    let canFeel = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    @Published var tactile = UserDefaults.standard.bool(forKey: "tactile")
    private let impact = UIImpactFeedbackGenerator(style: .rigid)
    private var lastTap = -1.0
  #endif
  func deliver(_ pulse: Pulse) {
    guard mill.phase == .playing else { return }
    if !muted {
      if sound == nil { sound = Chimes() }
      sound?.play(pulse.kind, Float(pulse.strength))
    }
    #if os(iOS)
      let now = ProcessInfo.processInfo.systemUptime
      if canFeel && tactile && now - lastTap >= 0.045 {
        impact.impactOccurred(intensity: CGFloat(pulse.strength))
        impact.prepare()
        lastTap = now
      }
    #endif
  }
  private var presses = [Set<String>(), Set<String>()]
  private var previous = [false, false, false, false, false, false]
  private var counter = 0
  let verifying = ProcessInfo.processInfo.arguments.contains("--verify")
  private let test = ProcessInfo.processInfo.arguments.contains("--demo")
  #if os(macOS)
    private var monitor: Any?
    func keyboard() {
      guard monitor == nil else { return }
      monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] e in
        guard let self, !e.modifierFlags.contains(.command),
          (e.window ?? NSApp.keyWindow)?.canBecomeKey == true
        else {
          return e
        }
        let down = e.type == .keyDown
        switch e.keyCode {
        case 6, 123: if !e.isARepeat { self.flip(0, down, "key\(e.keyCode)") }
        case 44, 124: if !e.isARepeat { self.flip(1, down, "key\(e.keyCode)") }
        case 0, 2: if down && !e.isARepeat { self.mill.nudge(e.keyCode == 0 ? -1 : 1) }
        case 49, 36: if down && !e.isARepeat { self.action() }
        case 53: if down && !e.isARepeat && self.mill.phase == .playing { self.action() }
        default: return e
        }
        return nil
      }
    }
  #endif
  func flip(_ i: Int, _ down: Bool, _ source: String) {
    if down { presses[i].insert(source) } else { presses[i].remove(source) }
    let held = !presses[i].isEmpty
    if mill.held[i] != held { mill.flip(i, held) }
  }
  func action() {
    presses = [[], []]
    mill.action()
    last = 0
    stepClock = StepClock()
  }
  func suspend() {
    if mill.phase == .playing { action() }
  }
  #if os(macOS)
    // In-process verification keeps test inputs and screenshots confined to this window.
    private func checkWindow() {
      guard
        let window = NSApp.keyWindow
          ?? NSApp.windows.first(where: { $0.isVisible && $0.canBecomeKey }),
        let view = window.contentView
      else { return }
      counter += 1
      func key(_ code: UInt16, _ down: Bool) {
        let event = NSEvent.keyEvent(
          with: down ? .keyDown : .keyUp, location: .zero, modifierFlags: [],
          timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
          context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false,
          keyCode: code)!
        NSApp.postEvent(event, atStart: false)
      }
      switch counter {
      case 20:
        key(49, true)
        key(49, false)
      case 56: key(6, true)
      case 69:
        key(6, false)
        key(44, true)
      case 81:
        key(44, false)
        key(0, true)
        key(0, false)
      case 110, 130:
        key(49, true)
        key(49, false)
      case 61: precondition(mill.phase == .playing && mill.held == [true, false])
      case 76: precondition(mill.held == [false, true])
      case 115: precondition(mill.phase == .paused)
      case 145: precondition(mill.phase == .playing)
      case 156: NSApp.terminate(nil)
      default: break
      }
      if [12, 61, 76, 115, 145].contains(counter),
        let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)
      {
        view.cacheDisplay(in: view.bounds, to: rep)
        let url = URL(
          fileURLWithPath: ProcessInfo.processInfo.environment["PCM_OUTPUT"]
            ?? NSTemporaryDirectory()
        ).appendingPathComponent("build-shot-\(counter).png")
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        print(counter, mill.phase, mill.score, mill.held, mill.angles)
      }
    }
  #endif
  func advance() {
    #if os(macOS)
      if verifying { checkWindow() }
    #endif
    let now = ProcessInfo.processInfo.systemUptime
    let pad = GCController.controllers().first?.extendedGamepad
    let input = [
      pad?.leftShoulder.isPressed, pad?.rightShoulder.isPressed, pad?.buttonA.isPressed,
      pad?.buttonMenu.isPressed, pad?.dpad.left.isPressed, pad?.dpad.right.isPressed,
    ].map { $0 ?? false }
    if input != previous {
      for i in 0..<2 where input[i] != previous[i] { flip(i, input[i], "pad") }
      if input[2] && !previous[2] || input[3] && !previous[3] { action() }
      if input[4] && !previous[4] { mill.nudge(-1) }
      if input[5] && !previous[5] { mill.nudge(1) }
      previous = input
    }
    if test {
      counter += 1
      if counter == 15 { action() }
      if counter > 15 {
        flip(0, counter % 43 < 9, "demo")
        flip(1, counter % 37 < 8, "demo")
        if counter % 130 == 0 { mill.nudge(-1) }
        if mill.phase == .between || mill.phase == .over { action() }
      }
    }
    guard mill.phase == .playing else { return }
    let steps = stepClock.count(last == 0 ? 0 : min(0.25, now - last))
    last = now
    var game = mill
    for _ in 0..<steps { game.tick() }
    if !test && !verifying {
      for pulse in game.sounds {
        let delay = Double(max(0, pulse.tick - mill.ticks - 1)) * Mill.dt
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
          self?.deliver(pulse)
        }
      }
    }
    game.sounds.removeAll(keepingCapacity: true)
    if !test && !verifying && game.score > best {
      best = game.score
      UserDefaults.standard.set(best, forKey: "highScore")
    }
    mill = game
  }
}

struct Cabinet: View {
  @StateObject private var session = Session()
  @Environment(\.scenePhase) private var scenePhase
  private let clock = Timer.publish(every: 1.0 / 60, on: .main, in: .common).autoconnect()
  var game: Mill { session.mill }
  var actionTitle: String {
    switch game.phase {
    case .ready: return "Launch apples"
    case .playing: return "Pause"
    case .paused: return "Resume"
    case .between: return "Next wave"
    case .over: return "Play again"
    }
  }
  var headline: String {
    switch game.phase {
    case .ready: return "Ready to play"
    case .playing: return "\(game.live) in play"
    case .paused: return "Paused"
    case .between: return "Wave complete"
    case .over: return "Game over"
    }
  }
  var body: some View {
    GeometryReader { geo in
      let wide = geo.size.width > geo.size.height
      let compact = geo.size.height < 610
      if wide {
        HStack(spacing: 0) {
          playfield
          VStack(spacing: compact ? 9 : 22) {
            if geo.size.height > 340 {
              brand(compact)
            } else {
              HStack {
                Text("APPLE • PHYSICS").font(.caption.bold())
                Spacer()
                mute
              }
            }
            stats(compact)
            controls(compact)
            #if os(macOS)
              if geo.size.height > 630 {
                Text("Z  /  or  ← →   Flippers      A D   Nudge\nSpace   Launch or pause")
                  .multilineTextAlignment(.center).font(.system(size: 12, weight: .medium))
                  .lineSpacing(4).foregroundStyle(Color.pearl.opacity(0.75))
              }
            #endif
          }.frame(width: min(geo.size.width * 0.39, 360)).padding(.horizontal, compact ? 10 : 22)
        }.padding(compact ? 6 : 14).frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        VStack(spacing: 8) {
          HStack {
            Text("APPLE • PHYSICS").italic().fontWeight(.black).foregroundStyle(Color.amber)
            Spacer()
            mute
          }
          stats(true)
          playfield
          controls(geo.size.width < 600)
        }.padding(.horizontal, 10).padding(.vertical, 6).frame(maxWidth: .infinity)
      }
    }
    .foregroundStyle(Color.pearl)
    .background(
      RadialGradient(
        colors: [Color(red: 0.025, green: 0.19, blue: 0.21), Color.night], center: .leading,
        startRadius: 0, endRadius: 850
      ).ignoresSafeArea()
    )
    .preferredColorScheme(.dark)
    .onReceive(clock) { _ in if scenePhase == .active { session.advance() } }
    .onChange(of: scenePhase) { _, state in if state != .active { session.suspend() } }
    #if os(macOS)
      .onAppear {
        session.keyboard()

      }
      .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) {
        _ in session.suspend()
      }
    #endif
  }
  var playfield: some View {
    Playfield(mill: game).clipShape(RoundedRectangle(cornerRadius: 16))
      .overlay {
        if [.paused, .over, .between].contains(game.phase) {
          VStack(spacing: 8) {
            Text(headline).font(.title2.bold())
            Text("\(game.score) points").monospacedDigit().foregroundStyle(Color.amber)
          }.padding(22).background(.black.opacity(0.9), in: RoundedRectangle(cornerRadius: 14))
        }
      }.accessibilityLabel("Apple Multiball playfield")
  }
  @ViewBuilder var mute: some View {
    #if os(iOS)
      if session.canFeel {
        Button {
          session.tactile.toggle()
          UserDefaults.standard.set(session.tactile, forKey: "tactile")
        } label: {
          Image(systemName: "iphone.radiowaves.left.and.right")
            .foregroundStyle(session.tactile ? Color.aqua : Color.secondary)
            .frame(width: 40, height: 34)
        }.buttonStyle(.plain).accessibilityLabel(
          session.tactile ? "Disable haptics" : "Enable haptics")
      }
    #endif
    Button {
      session.muted.toggle()
      UserDefaults.standard.set(session.muted, forKey: "muted")
    } label: {
      Image(systemName: session.muted ? "speaker.slash.fill" : "speaker.wave.2.fill").frame(
        width: 40, height: 34)
    }
    .buttonStyle(.plain).accessibilityLabel(session.muted ? "Enable sound" : "Mute")
  }
  func brand(_ small: Bool) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack {
        Text("PCM • PHYSICS TRIAL").tracking(2).font(.caption.bold()).foregroundStyle(Color.aqua)
        Spacer()
        mute
      }
      Text(small ? "APPLE MULTIBALL" : "APPLE\nMULTIBALL")
        .font(.system(size: small ? 21 : 52, weight: .black, design: .rounded)).italic()
        .foregroundStyle(
          LinearGradient(colors: [Color.pearl, Color.amber], startPoint: .top, endPoint: .bottom)
        ).lineLimit(2).minimumScaleFactor(0.65)
    }
  }
  func stats(_ small: Bool) -> some View {
    VStack(spacing: small ? 5 : 14) {
      HStack {
        VStack(alignment: .leading) {
          Text("SCORE").font(.caption.bold()).tracking(2).foregroundStyle(Color.aqua)
          Text(String(format: "%06d", game.score)).font(
            .system(size: small ? 24 : 44, weight: .bold, design: .monospaced)
          ).foregroundStyle(Color.amber)
        }
        Spacer()
        VStack(alignment: .trailing) {
          Text("WAVE  \(max(game.wave,1)) / 3").font(.caption.bold())
          Text(headline).font(.subheadline.weight(.semibold)).foregroundStyle(Color.aqua)
        }
      }
      HStack(spacing: 5) {
        Text("CIDER").font(.caption.bold())
        ForEach(0..<3, id: \.self) { i in
          Capsule().fill(
            i < max(0, game.harvest - (game.wave - 1) * 3) && game.wave > 0
              ? Color.amber : Color.white.opacity(0.17)
          ).frame(height: 7)
        }
        Text("BEST  \(session.best)").font(.caption.monospacedDigit().bold()).padding(.leading, 6)
      }
      if !small {
        Text("Light all three bumpers for 500.\nFill the press for another 250.").font(.subheadline)
          .foregroundStyle(Color.pearl.opacity(0.78)).lineSpacing(3).frame(
            maxWidth: .infinity, alignment: .leading)
      }
    }.padding(small ? 8 : 19).background(
      .black.opacity(0.25), in: RoundedRectangle(cornerRadius: 14))
  }
  func controls(_ small: Bool) -> some View {
    VStack(spacing: 8) {
      HStack(spacing: 8) {
        nudge(-1)
        Button(action: session.action) {
          Label(actionTitle, systemImage: game.phase == .playing ? "pause.fill" : "play.fill")
            .font(.system(size: small ? 14 : 17, weight: .heavy)).lineLimit(1).minimumScaleFactor(
              0.7
            )
            .frame(maxWidth: .infinity, minHeight: small ? 43 : 53).background(
              Color.amber, in: RoundedRectangle(cornerRadius: 12)
            ).foregroundStyle(Color.night)
        }.buttonStyle(.plain)
        nudge(1)
      }
      HStack(spacing: 10) {
        ForEach(0..<2, id: \.self) { i in
          Label(i == 0 ? "Left" : "Right", systemImage: "leaf.fill")
            .font(.headline).frame(maxWidth: .infinity, minHeight: small ? 48 : 63)
            .background(
              game.held[i] ? Color.aqua : Color(red: 0.06, green: 0.31, blue: 0.29),
              in: RoundedRectangle(cornerRadius: 14)
            )
            .foregroundStyle(game.held[i] ? Color.night : Color.pearl)
            .contentShape(Rectangle())
            .gesture(
              DragGesture(minimumDistance: 0).onChanged { _ in session.flip(i, true, "touch") }
                .onEnded { _ in session.flip(i, false, "touch") }
            )
            .accessibilityLabel(i == 0 ? "Left flipper" : "Right flipper")
        }
      }
    }
  }
  func nudge(_ sign: Int) -> some View {
    Button {
      session.mill.nudge(sign)
    } label: {
      Image(systemName: sign < 0 ? "arrow.left.to.line" : "arrow.right.to.line").font(.headline)
        .frame(width: 44, height: 43).background(
          .white.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
    }.buttonStyle(.plain).accessibilityLabel(sign < 0 ? "Nudge left" : "Nudge right")
  }
}
