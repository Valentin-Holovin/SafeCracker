import AVFoundation
import Foundation

@MainActor
final class SoundEngine {
    var isMuted: Bool = false {
        didSet {
            if isMuted {
                pauseAudioHardware()
            }
        }
    }

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayerIndex = 0
    private let sampleRate: Double = 44100.0
    private let format: AVAudioFormat

    private var tickBuffer: AVAudioPCMBuffer?
    private var pinLockBuffer: AVAudioPCMBuffer?
    private var wrongBuzzBuffer: AVAudioPCMBuffer?
    private var vaultOpenBuffer: AVAudioPCMBuffer?
    private var timerHeartbeatBuffer: AVAudioPCMBuffer?
    private var celebrationChimeBuffer: AVAudioPCMBuffer?
    private var idlePauseWorkItem: DispatchWorkItem?

    init() {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        #if os(iOS)
        configureIOSAudioSession()
        #endif
        setupAudioGraph()
        synthesizeAllBuffers()
    }

    #if os(iOS)
    private func configureIOSAudioSession() {
        // .ambient respects the iPhone silent switch and mixes smoothly with user's background music!
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }
    #endif

    private func setupAudioGraph() {
        // 4 round-robin player nodes are plenty for crisp overlapping mechanical clicks
        for _ in 0..<4 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            players.append(player)
        }
        engine.mainMixerNode.outputVolume = 0.85
    }

    /// Pauses AVAudioEngine cleanly when muted, backgrounded, or idle to save CPU & battery.
    func pauseAudioHardware() {
        idlePauseWorkItem?.cancel()
        idlePauseWorkItem = nil
        for p in players where p.isPlaying {
            p.stop()
        }
        if engine.isRunning {
            engine.pause()
        }
    }

    private func scheduleIdlePause(after delay: TimeInterval = 4.0) {
        idlePauseWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            Task { @MainActor [weak self] in
                self?.pauseAudioHardware()
            }
        }
        idlePauseWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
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

        if player.isPlaying {
            player.stop()
        }
        player.volume = volume
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
        scheduleIdlePause(after: max(4.0, Double(buffer.frameLength) / sampleRate + 2.5))
    }

    func playDialTick() {
        play(tickBuffer, volume: 0.48)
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

    func playTimerUrgentTick(finalSeconds: Bool) {
        play(timerHeartbeatBuffer, volume: finalSeconds ? 0.62 : 0.42)
    }

    func playCelebrationChime() {
        play(celebrationChimeBuffer, volume: 0.78)
    }

    // MARK: - Procedural Synthesis (Minimal Footprint)

    private func synthesizeAllBuffers() {
        tickBuffer = makeBuffer(duration: 0.022) { t in
            let env = exp(-t * 260.0)
            let click = sin(2.0 * .pi * 2750.0 * t) * 0.55 + sin(2.0 * .pi * 4300.0 * t) * 0.25
            let noise = Double.random(in: -1...1) * exp(-t * 500.0) * 0.35
            return Float((click + noise) * env * 0.55)
        }

        pinLockBuffer = makeBuffer(duration: 0.24) { t in
            let snap1 = (sin(2.0 * .pi * 1450.0 * t) + sin(2.0 * .pi * 420.0 * t)) * exp(-t * 85.0) * 0.55
            let t2 = max(0.0, t - 0.048)
            let snap2 = t > 0.048
                ? (sin(2.0 * .pi * 660.0 * t2) * 0.45 + sin(2.0 * .pi * 1320.0 * t2) * 0.35 + sin(2.0 * .pi * 1980.0 * t2) * 0.20) * exp(-t2 * 18.0)
                : 0.0
            return Float((snap1 + snap2) * 0.75)
        }

        wrongBuzzBuffer = makeBuffer(duration: 0.30) { t in
            let env = exp(-t * 9.5)
            let saw1 = sin(2.0 * .pi * 155.0 * t) + 0.5 * sin(2.0 * .pi * 310.0 * t) + 0.3 * sin(2.0 * .pi * 465.0 * t)
            let saw2 = sin(2.0 * .pi * 146.0 * t) * 0.7
            let pulse = (sin(2.0 * .pi * 18.0 * t) > 0) ? 1.0 : 0.45
            return Float((saw1 + saw2) * env * pulse * 0.35)
        }

        vaultOpenBuffer = makeBuffer(duration: 1.45) { t in
            var sample = 0.0
            let clankTimes: [Double] = [0.0, 0.11, 0.22]
            for ct in clankTimes where t >= ct {
                let dt = t - ct
                let freq = 340.0 + ct * 500.0
                sample += (sin(2.0 * .pi * freq * dt) * 0.45 + sin(2.0 * .pi * (freq * 2.4) * dt) * 0.25) * exp(-dt * 42.0)
            }
            if t >= 0.36 {
                let dt = t - 0.36
                sample += sin(2.0 * .pi * (115.0 - 40.0 * min(dt * 3.0, 1.0)) * dt) * exp(-dt * 12.0) * 0.75
            }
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

        // Subtle tense mechanical stopwatch + low heartbeat double-pulse for final 5 seconds
        timerHeartbeatBuffer = makeBuffer(duration: 0.18) { t in
            let lub = sin(2.0 * .pi * 92.0 * t) * exp(-t * 28.0) * 0.55
            let tick = sin(2.0 * .pi * 1950.0 * t) * exp(-t * 140.0) * 0.25
            let t2 = max(0.0, t - 0.095)
            let dub = t > 0.095 ? sin(2.0 * .pi * 78.0 * t2) * exp(-t2 * 34.0) * 0.42 : 0.0
            return Float(max(-0.9, min(0.9, (lub + tick + dub) * 0.75)))
        }

        // Gleaming high golden shimmer chord for 3-star & Boss victories
        celebrationChimeBuffer = makeBuffer(duration: 0.95) { t in
            var s = 0.0
            let sparkles: [(Double, Double)] = [
                (0.00, 1046.50),
                (0.06, 1318.51),
                (0.12, 1567.98),
                (0.20, 2093.00)
            ]
            for (st, freq) in sparkles where t >= st {
                let dt = t - st
                s += (sin(2.0 * .pi * freq * dt) * 0.30 + sin(2.0 * .pi * freq * 1.5 * dt) * 0.08) * exp(-dt * 5.2)
            }
            return Float(max(-0.9, min(0.9, s * 0.62)))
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
