import AVFoundation
import Foundation

@MainActor
final class SoundEngine {
    var isMuted: Bool = false

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayerIndex = 0
    private let sampleRate: Double = 44100.0
    private let format: AVAudioFormat

    private var tickBuffer: AVAudioPCMBuffer?
    private var warmTickBuffer: AVAudioPCMBuffer?
    private var targetPinBuffer: AVAudioPCMBuffer?
    private var pinLockBuffer: AVAudioPCMBuffer?
    private var wrongBuzzBuffer: AVAudioPCMBuffer?
    private var vaultOpenBuffer: AVAudioPCMBuffer?

    init() {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        setupAudioGraph()
        synthesizeAllBuffers()
    }

    private func setupAudioGraph() {
        for _ in 0..<6 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            players.append(player)
        }
        engine.mainMixerNode.outputVolume = 0.85
        startEngineIfNeeded()
    }

    private func startEngineIfNeeded() {
        if !engine.isRunning {
            try? engine.start()
        }
    }

    private func play(_ buffer: AVAudioPCMBuffer?, volume: Float = 1.0) {
        guard !isMuted, let buffer else { return }
        startEngineIfNeeded()
        guard engine.isRunning, !players.isEmpty else { return }

        let player = players[nextPlayerIndex]
        nextPlayerIndex = (nextPlayerIndex + 1) % players.count

        player.stop()
        player.volume = volume
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }

    func playDialTick() {
        play(tickBuffer, volume: 0.48)
    }

    func playWarmTick() {
        play(warmTickBuffer, volume: 0.62)
    }

    func playTargetPin() {
        play(targetPinBuffer, volume: 0.95)
    }

    func playPinLocked() {
        play(pinLockBuffer, volume: 0.90)
    }

    func playWrongAttempt() {
        play(wrongBuzzBuffer, volume: 0.85)
    }

    func playVaultOpen() {
        play(vaultOpenBuffer, volume: 0.95)
    }

    // MARK: - Procedural Synthesis

    private func synthesizeAllBuffers() {
        tickBuffer = makeBuffer(duration: 0.022) { t in
            let env = exp(-t * 260.0)
            let click = sin(2.0 * .pi * 2750.0 * t) * 0.55 + sin(2.0 * .pi * 4300.0 * t) * 0.25
            let noise = Double.random(in: -1...1) * exp(-t * 500.0) * 0.35
            return Float((click + noise) * env * 0.55)
        }

        warmTickBuffer = makeBuffer(duration: 0.032) { t in
            let env = exp(-t * 170.0)
            let body = sin(2.0 * .pi * 1680.0 * t) * 0.55 + sin(2.0 * .pi * 3100.0 * t) * 0.30
            let low = sin(2.0 * .pi * 540.0 * t) * exp(-t * 120.0) * 0.25
            return Float((body + low) * env * 0.65)
        }

        // Distinct hollow brass tumbler drop
        targetPinBuffer = makeBuffer(duration: 0.11) { t in
            let thud = sin(2.0 * .pi * (240.0 - 90.0 * min(t * 12.0, 1.0)) * t) * exp(-t * 52.0) * 0.72
            let brassRing = (sin(2.0 * .pi * 1120.0 * t) * 0.45 + sin(2.0 * .pi * 1690.0 * t) * 0.25) * exp(-t * 36.0)
            let transient = sin(2.0 * .pi * 3200.0 * t) * exp(-t * 280.0) * 0.35
            // Subtle second micro-bounce at 35ms
            let bounceT = max(0.0, t - 0.035)
            let bounce = t > 0.035 ? sin(2.0 * .pi * 880.0 * bounceT) * exp(-bounceT * 95.0) * 0.38 : 0.0
            return Float((thud + brassRing + transient + bounce) * 0.75)
        }

        // Crisp double-clack + harmonic brass lock confirmation
        pinLockBuffer = makeBuffer(duration: 0.24) { t in
            let snap1 = (sin(2.0 * .pi * 1450.0 * t) + sin(2.0 * .pi * 420.0 * t)) * exp(-t * 85.0) * 0.55
            let t2 = max(0.0, t - 0.048)
            let snap2 = t > 0.048
                ? (sin(2.0 * .pi * 660.0 * t2) * 0.45 + sin(2.0 * .pi * 1320.0 * t2) * 0.35 + sin(2.0 * .pi * 1980.0 * t2) * 0.20) * exp(-t2 * 18.0)
                : 0.0
            return Float((snap1 + snap2) * 0.75)
        }

        // Mechanical jam + low red alarm pulse
        wrongBuzzBuffer = makeBuffer(duration: 0.30) { t in
            let env = exp(-t * 9.5)
            let saw1 = sin(2.0 * .pi * 155.0 * t) + 0.5 * sin(2.0 * .pi * 310.0 * t) + 0.3 * sin(2.0 * .pi * 465.0 * t)
            let saw2 = sin(2.0 * .pi * 146.0 * t) * 0.7
            let pulse = (sin(2.0 * .pi * 18.0 * t) > 0) ? 1.0 : 0.45
            return Float((saw1 + saw2) * env * pulse * 0.35)
        }

        // Bolts retracting + deep heavy steel unlatch + golden victory arpeggio
        vaultOpenBuffer = makeBuffer(duration: 1.45) { t in
            var sample = 0.0
            // 3 staggered heavy bolt clanks
            let clankTimes: [Double] = [0.0, 0.11, 0.22]
            for ct in clankTimes where t >= ct {
                let dt = t - ct
                let freq = 340.0 + ct * 500.0
                sample += (sin(2.0 * .pi * freq * dt) * 0.45 + sin(2.0 * .pi * (freq * 2.4) * dt) * 0.25) * exp(-dt * 42.0)
            }
            // Heavy vault door unlatch thump at 0.36s
            if t >= 0.36 {
                let dt = t - 0.36
                sample += sin(2.0 * .pi * (115.0 - 40.0 * min(dt * 3.0, 1.0)) * dt) * exp(-dt * 12.0) * 0.75
            }
            // Warm golden victory chime arpeggio starting at 0.44s (C5, E5, G5, B5, C6)
            let notes: [(Double, Double)] = [
                (0.44, 523.25),
                (0.53, 659.25),
                (0.62, 783.99),
                (0.71, 987.77),
                (0.80, 1046.50)
            ]
            for (nt, freq) in notes where t >= nt {
                let dt = t - nt
                let chime = sin(2.0 * .pi * freq * dt) * 0.32 + sin(2.0 * .pi * freq * 2.0 * dt) * 0.10
                sample += chime * exp(-dt * 4.2)
            }
            return Float(max(-0.95, min(0.95, sample * 0.65)))
        }
    }

    private func makeBuffer(duration: Double, generator: (Double) -> Float) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        guard let channelData = buffer.floatChannelData?[0] else { return nil }
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            channelData[i] = generator(t)
        }
        return buffer
    }
}
