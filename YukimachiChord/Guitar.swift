import AVFoundation

/// ギターの「ジャラーン」。弦のふるえをその場で計算する（音声ファイルは使わない）。
final class Guitar {
    static let shared = Guitar()
    static let mutedKey = "muted"

    private let engine = AVAudioEngine()
    private static let rate = 44_100.0
    private let format = AVAudioFormat(standardFormatWithSampleRate: Guitar.rate, channels: 1)!
    /// 前の音を消しながら次を鳴らせるよう、かわりばんこに使う
    private let players = [AVAudioPlayerNode(), AVAudioPlayerNode()]
    private var current = 0
    private var prepared = false
    private var generation = 0
    private let queue = DispatchQueue(label: "jp.yukimachi.guitar", qos: .userInitiated)

    private init() {}

    func strum(_ voicing: Voicing) {
        guard !UserDefaults.standard.bool(forKey: Self.mutedKey) else { return }
        generation += 1
        let g = generation
        let notes = voicing.pitches.compactMap { $0 }
        queue.async {
            let samples = Self.render(notes: notes)
            DispatchQueue.main.async {
                if self.generation == g { self.play(samples, generation: g) }
            }
        }
    }

    func stop() {
        generation += 1
        if prepared { fadeOut(players[current]) }
    }

    private func play(_ samples: [Float], generation g: Int) {
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)) else { return }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { buffer.floatChannelData![0].update(from: $0.baseAddress!, count: samples.count) }

        if !prepared {
            prepared = true
            for p in players {
                engine.attach(p)
                engine.connect(p, to: engine.mainMixerNode, format: format)
            }
            engine.mainMixerNode.outputVolume = 0.6
        }
        if !engine.isRunning {
            do { try engine.start() } catch {
                NSLog("YukimachiChord: audio start failed: \(error)")
                return
            }
        }
        fadeOut(players[current])
        current = 1 - current
        let p = players[current]
        p.stop()
        p.volume = 1
        p.scheduleBuffer(buffer, at: nil)
        p.play()
        // 鳴りおわったら、音のしくみも休ませる
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(samples.count) / Self.rate + 0.5) { [weak self] in
            guard let self, self.generation == g else { return }
            self.players.forEach { $0.stop() }
            self.engine.pause()
        }
    }

    private func fadeOut(_ p: AVAudioPlayerNode) {
        guard p.isPlaying else { return }
        for i in 1...6 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.01) { p.volume = 1 - Float(i) / 6 }
        }
    }

    // MARK: 弦の音

    /// 低い弦から順に、少しずつずらして鳴らす
    static func render(notes: [Int]) -> [Float] {
        let seconds = 3.6
        var mix = [Float](repeating: 0, count: Int(rate * seconds))
        for (i, note) in notes.enumerated() {
            let start = Int(rate * (0.005 + Double(i) * 0.034))
            let s = pluck(midi: note, count: mix.count - start, seed: UInt64(note * 31 + i))
            for j in s.indices { mix[start + j] += s[j] }
        }
        // 木の胴の響き（低いところをふっくら）
        for (f, q, gain) in [(105.0, 3.0, 0.16), (205.0, 4.0, 0.12)] {
            let w = 2 * Double.pi * f / rate, alpha = sin(w) / (2 * q), a0 = 1 + alpha
            let b = alpha / a0, a1 = -2 * cos(w) / a0, a2 = (1 - alpha) / a0
            var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0
            for i in mix.indices {
                let x = Double(mix[i])
                let y = b * (x - x2) - a1 * y1 - a2 * y2
                x2 = x1; x1 = x; y2 = y1; y1 = y
                mix[i] += Float(y * gain / 0.16)
            }
        }
        let peak = mix.reduce(0) { max($0, abs($1)) }
        let k = peak > 0 ? 0.8 / peak : 0
        let tail = Int(rate * 0.8)
        for i in mix.indices {
            let left = mix.count - i
            mix[i] *= k * (left < tail ? Float(left) / Float(tail) : 1)
        }
        return mix
    }

    /// 1本の弦をはじく音（Karplus–Strong）
    static func pluck(midi: Int, count: Int, seed: UInt64) -> [Float] {
        let f = 440 * pow(2, Double(midi - 69) / 12)
        let period = rate / f
        // ひとまわりごとに高い音から消えていく。フィルターの遅れの分を引いて、音程を合わせる
        let soft = 0.32
        let loop = period - soft
        var length = Int(loop)
        var fraction = loop - Double(length)
        if fraction < 0.2 { length -= 1; fraction += 1 }
        let c = (1 - fraction) / (1 + fraction)
        let loss = pow(10, -3 / (f * (f < 160 ? 5.2 : 4.0)))   // 約4〜5秒で消える

        // 指ではじいた形：やわらかい雑音に、はじく場所のくせをつける
        var rng = SeededRandom(seed: seed)
        var noise = (0..<length).map { _ in Double.random(in: -1...1, using: &rng) }
        for _ in 0..<2 {
            var last = noise[length - 1]
            for i in 0..<length { last += 0.42 * (noise[i] - last); noise[i] = last }
        }
        let pick = max(1, Int(Double(length) * 0.2))
        var line = (0..<length).map { noise[$0] - 0.8 * noise[($0 + length - pick) % length] }
        let mean = line.reduce(0, +) / Double(length)
        let power = sqrt(line.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(length))
        for i in 0..<length { line[i] = (line[i] - mean) / power }

        var out = [Float](repeating: 0, count: count)
        var index = 0, previous = 0.0, apX = 0.0, apY = 0.0
        for n in 0..<count {
            let x = line[index]
            out[n] = Float(x * 0.2)
            let filtered = loss * ((1 - soft) * x + soft * previous)
            previous = x
            let y = c * filtered + apX - c * apY
            apX = filtered; apY = y
            line[index] = y
            index += 1
            if index == length { index = 0 }
        }
        return out
    }
}
