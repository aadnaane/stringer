import AVFoundation
import Combine
import Foundation

struct PitchReading: Sendable {
    let frequency: Double
    let confidence: Double
}

nonisolated enum PitchDetector {
    /// YIN pitch estimation works well for the strong overtones produced by guitar strings.
    static func estimate(samples: [Float], sampleRate: Double) -> PitchReading? {
        guard samples.count >= 2_048, sampleRate > 0 else { return nil }

        let analysisCount = min(samples.count, 4_096)
        let signal = Array(samples.prefix(analysisCount))
        let rms = sqrt(signal.reduce(0.0) { $0 + Double($1 * $1) } / Double(analysisCount))
        guard rms > 0.008 else { return nil }

        // Covers five-string bass B0 through violin E5 and ukulele A4.
        let minimumFrequency = 27.0
        let maximumFrequency = 700.0
        let minimumLag = max(2, Int(sampleRate / maximumFrequency))
        let maximumLag = min(analysisCount / 2, Int(sampleRate / minimumFrequency))
        guard maximumLag > minimumLag else { return nil }

        var difference = [Double](repeating: 0, count: maximumLag + 1)
        let comparisonCount = analysisCount - maximumLag
        for lag in 1...maximumLag {
            var sum = 0.0
            for index in 0..<comparisonCount {
                let delta = Double(signal[index] - signal[index + lag])
                sum += delta * delta
            }
            difference[lag] = sum
        }

        var cumulative = 0.0
        var normalized = [Double](repeating: 1, count: maximumLag + 1)
        for lag in 1...maximumLag {
            cumulative += difference[lag]
            normalized[lag] = cumulative == 0 ? 1 : difference[lag] * Double(lag) / cumulative
        }

        var selectedLag: Int?
        var lag = minimumLag
        while lag < maximumLag {
            if normalized[lag] < 0.18 {
                while lag + 1 <= maximumLag, normalized[lag + 1] < normalized[lag] {
                    lag += 1
                }
                selectedLag = lag
                break
            }
            lag += 1
        }

        if selectedLag == nil {
            selectedLag = (minimumLag...maximumLag).min { normalized[$0] < normalized[$1] }
        }
        guard let bestLag = selectedLag, normalized[bestLag] < 0.35 else { return nil }

        var refinedLag = Double(bestLag)
        if bestLag > 1, bestLag < maximumLag {
            let left = normalized[bestLag - 1]
            let center = normalized[bestLag]
            let right = normalized[bestLag + 1]
            let divisor = 2 * (2 * center - right - left)
            if abs(divisor) > 0.000_001 {
                refinedLag += (right - left) / divisor
            }
        }

        let frequency = sampleRate / refinedLag
        guard frequency.isFinite, frequency >= minimumFrequency, frequency <= maximumFrequency else { return nil }
        return PitchReading(frequency: frequency, confidence: max(0, 1 - normalized[bestLag]))
    }
}

@MainActor
final class TunerEngine: ObservableObject {
    enum State: Equatable {
        case idle
        case requestingPermission
        case listening
        case permissionDenied
        case failed(String)
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var instrument: InstrumentProfile
    @Published private(set) var tuning: TuningPreset
    @Published private(set) var frequency: Double?
    @Published private(set) var cents: Double = 0
    @Published private(set) var detectedString: TunedString?
    @Published private(set) var history: [Double] = []
    @Published var lockedString: TunedString?

    private let audioEngine = AVAudioEngine()
    private let analysisQueue = DispatchQueue(label: "us.adnane.stringer.pitch-analysis", qos: .userInitiated)
    private var lastReadingAt = Date.distantPast

    var targetString: TunedString? { lockedString ?? detectedString }
    var isListening: Bool { state == .listening }

    init() {
        let defaults = UserDefaults.standard
        let savedInstrumentID = defaults.string(forKey: PreferenceKey.instrument)
        let initialInstrument = InstrumentCatalog.all.first { $0.id == savedInstrumentID } ?? InstrumentCatalog.guitar
        let savedTuningID = defaults.string(forKey: PreferenceKey.tuning)

        instrument = initialInstrument
        tuning = initialInstrument.tunings.first { $0.id == savedTuningID } ?? initialInstrument.tunings[0]
    }

    var instruction: String {
        guard frequency != nil else { return isListening ? "Pluck a string" : "Tap the microphone to begin" }
        if abs(cents) <= 3 { return "Perfectly in tune" }
        return cents < 0 ? "Tune up" : "Tune down"
    }

    func toggleListening() {
        if isListening {
            stop()
        } else {
            Task { await start() }
        }
    }

    func start() async {
        guard !isListening, state != .requestingPermission else { return }
        state = .requestingPermission

        let granted = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { allowed in
                continuation.resume(returning: allowed)
            }
        }
        guard granted else {
            state = .permissionDenied
            return
        }

        do {
            try configureAudioEngine()
            state = .listening
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func stop() {
        guard audioEngine.isRunning || state == .listening else {
            state = .idle
            return
        }
        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        state = .idle
        clearReading()
    }

    func select(_ string: TunedString?) {
        lockedString = string
        clearReading()
    }

    func selectInstrument(_ newInstrument: InstrumentProfile) {
        guard newInstrument != instrument, let defaultTuning = newInstrument.tunings.first else { return }
        instrument = newInstrument
        tuning = defaultTuning
        UserDefaults.standard.set(newInstrument.id, forKey: PreferenceKey.instrument)
        UserDefaults.standard.set(defaultTuning.id, forKey: PreferenceKey.tuning)
        lockedString = nil
        clearReading()
    }

    func selectTuning(_ newTuning: TuningPreset) {
        guard tuning != newTuning, instrument.tunings.contains(newTuning) else { return }
        tuning = newTuning
        UserDefaults.standard.set(newTuning.id, forKey: PreferenceKey.tuning)
        lockedString = nil
        clearReading()
    }

    private func configureAudioEngine() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: [.allowBluetoothHFP])
        try session.setPreferredIOBufferDuration(0.02)
        try session.setActive(true)

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            throw TunerError.microphoneUnavailable
        }

        input.removeTap(onBus: 0)
        let queue = analysisQueue
        input.installTap(onBus: 0, bufferSize: 4_096, format: format) { [weak self] buffer, _ in
            guard let channel = buffer.floatChannelData?.pointee else { return }
            let count = Int(buffer.frameLength)
            let samples = Array(UnsafeBufferPointer(start: channel, count: count))
            let sampleRate = format.sampleRate

            queue.async {
                let reading = PitchDetector.estimate(samples: samples, sampleRate: sampleRate)
                Task { @MainActor [weak self] in
                    guard let self, self.state == .listening || self.state == .requestingPermission else { return }
                    if let reading {
                        self.publish(frequency: reading.frequency, confidence: reading.confidence)
                    } else if Date().timeIntervalSince(self.lastReadingAt) > 1.2 {
                        self.clearReading()
                    }
                }
            }
        }

        audioEngine.prepare()
        try audioEngine.start()
    }

    private func publish(frequency: Double, confidence: Double) {
        guard confidence > 0.65 else { return }
        let target = lockedString ?? tuning.strings.min {
            abs(Self.cents(from: frequency, to: $0.frequency)) < abs(Self.cents(from: frequency, to: $1.frequency))
        }
        guard let target else { return }

        let newCents = Self.cents(from: frequency, to: target.frequency)
        guard abs(newCents) <= 65 else { return }

        let smoothedCents = history.isEmpty ? newCents : (cents * 0.65 + newCents * 0.35)
        self.frequency = frequency
        detectedString = target
        cents = smoothedCents
        lastReadingAt = Date()
        history.append(max(-50, min(50, smoothedCents)))
        if history.count > 64 { history.removeFirst(history.count - 64) }
    }

    private func clearReading() {
        frequency = nil
        cents = 0
        detectedString = nil
        history.removeAll()
    }

    nonisolated static func cents(from frequency: Double, to target: Double) -> Double {
        1_200 * log2(frequency / target)
    }
}

private enum PreferenceKey {
    static let instrument = "selectedInstrument"
    static let tuning = "selectedTuning"
}

private enum TunerError: LocalizedError {
    case microphoneUnavailable

    var errorDescription: String? {
        "No microphone input is available. Connect a microphone and try again."
    }
}
