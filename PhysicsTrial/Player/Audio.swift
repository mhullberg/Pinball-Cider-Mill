import AVFoundation

@MainActor
final class Chimes {
  private let engine = AVAudioEngine()
  private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
  private var voices = [AVAudioPlayerNode]()
  private var bank = [Mill.Sound: AVAudioPCMBuffer]()
  private var slot = 0

  init() {
    for _ in 0..<6 {
      let node = AVAudioPlayerNode()
      engine.attach(node)
      engine.connect(node, to: engine.mainMixerNode, format: format)
      voices.append(node)
    }
    let tones: [Mill.Sound: (Double, Double)] = [
      .flip: (150, 0.06), .pop: (784, 0.19), .sling: (523, 0.11), .launch: (440, 0.38),
      .bonus: (987, 0.45), .drain: (245, 0.24), .leaf: (190, 0.065), .rubber: (108, 0.055),
      .metal: (1420, 0.08),
    ]
    for (key, (hz, duration)) in tones {
      let n = AVAudioFrameCount(duration * 44100)
      let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
      buffer.frameLength = n
      let samples = buffer.floatChannelData![0]
      var phase = 0.0
      for i in 0..<Int(n) {
        let t = Double(i) / 44100
        let f = t / duration
        let ratio =
          key == .bonus || key == .launch
          ? [1.0, 1.25, 1.5, 2.0][min(3, Int(f * 4))] : key == .drain ? 1 - f * 0.65 : 1
        phase += 2 * Double.pi * hz * ratio / 44100
        let envelope = min(1, t * 500) * (1 - f) * (1 - f)
        samples[i] = Float((sin(phase) + 0.28 * sin(phase * 2.02)) * 0.13 * envelope)
      }
      bank[key] = buffer
    }
  }
  func play(_ sound: Mill.Sound, _ strength: Float) {
    guard let b = bank[sound] else { return }
    if !engine.isRunning { do { try engine.start() } catch { return } }
    let node = voices[slot]
    slot = (slot + 1) % voices.count
    node.volume = strength
    node.scheduleBuffer(b, at: nil, options: .interrupts)
    if !node.isPlaying { node.play() }
  }
}
