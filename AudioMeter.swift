import AVFoundation
import Accelerate
import Combine
import UIKit

/// Listens to the microphone and reports the loudness in (approximate) dB SPL.
final class AudioMeter: ObservableObject {

    // MARK: - Published state for the UI

    @Published private(set) var isRunning = false
    @Published private(set) var currentDB: Double = 0
    @Published private(set) var maxDB: Double = 0
    @Published var errorMessage: String?

    // MARK: - Tuning

    /// The iPhone microphone reports levels relative to digital full scale (dBFS, always <= 0).
    /// Adding this offset turns that into an approximate sound pressure level (dB SPL).
    /// It is an estimate: calibrate it against a real sound level meter (see README).
    static let calibrationOffset: Double = 110

    /// Ignore the first moment after starting, so the mic's start-up click isn't counted as the max.
    private static let warmUp: TimeInterval = 0.3

    // MARK: - Private

    private let engine = AVAudioEngine()
    private var startedAt = Date.distantPast
    private var interruptionObserver: NSObjectProtocol?

    init() {
        // Stop cleanly if a phone call or Siri takes over the microphone.
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.stop()
        }
    }

    deinit {
        if let interruptionObserver { NotificationCenter.default.removeObserver(interruptionObserver) }
    }

    // MARK: - Start / stop

    func start() {
        requestPermission { [weak self] granted in
            guard let self else { return }
            guard granted else {
                self.errorMessage = "Microphone access is off. Turn it on in Settings › Privacy & Security › Microphone."
                return
            }
            do {
                try self.startEngine()
            } catch {
                self.errorMessage = "Could not start the microphone: \(error.localizedDescription)"
                self.stop()
            }
        }
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        if engine.isRunning { engine.stop() }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        isRunning = false
        UIApplication.shared.isIdleTimerDisabled = false
    }

    // MARK: - Internals

    private func requestPermission(_ completion: @escaping (Bool) -> Void) {
        if #available(iOS 17.0, *) {
            AVAudioApplication.requestRecordPermission { granted in
                DispatchQueue.main.async { completion(granted) }
            }
        } else {
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                DispatchQueue.main.async { completion(granted) }
            }
        }
    }

    private func startEngine() throws {
        let session = AVAudioSession.sharedInstance()
        // .measurement turns off iOS's automatic gain and noise processing,
        // which would otherwise squash loud sounds like a chanting crowd.
        try session.setCategory(.record, mode: .measurement, options: [])
        try session.setActive(true)

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        // ~4096 samples ≈ 85 ms per reading at 48 kHz.
        input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
            self?.process(buffer)
        }

        engine.prepare()
        try engine.start()

        maxDB = 0
        currentDB = 0
        errorMessage = nil
        startedAt = Date()
        isRunning = true
        UIApplication.shared.isIdleTimerDisabled = true // keep the screen on while measuring
    }

    /// Runs on the audio thread for every chunk of microphone samples.
    private func process(_ buffer: AVAudioPCMBuffer) {
        guard let samples = buffer.floatChannelData?[0] else { return }
        let count = vDSP_Length(buffer.frameLength)
        guard count > 0 else { return }

        var rms: Float = 0
        vDSP_rmsqv(samples, 1, &rms, count)

        let dbfs = 20 * log10(max(Double(rms), 1e-9))
        let db = max(0, dbfs + Self.calibrationOffset)

        DispatchQueue.main.async { [weak self] in
            guard let self, self.isRunning else { return }
            guard Date().timeIntervalSince(self.startedAt) > Self.warmUp else { return }
            self.currentDB = db
            if db > self.maxDB { self.maxDB = db }
        }
    }
}
