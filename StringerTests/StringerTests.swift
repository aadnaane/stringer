import Foundation
import Testing
@testable import Stringer

struct StringerTests {
    @Test(
        "YIN covers the supported instrument range",
        arguments: [
            InstrumentCatalog.bass.tunings[2].strings[0],
            InstrumentCatalog.guitar.tunings[0].strings[0],
            InstrumentCatalog.ukulele.tunings[0].strings[3],
            InstrumentCatalog.violin.tunings[0].strings[3]
        ]
    )
    func detectsInstrumentString(string: TunedString) {
        let sampleRate = 44_100.0
        let samples = syntheticGuitarTone(frequency: string.frequency, sampleRate: sampleRate)
        let reading = PitchDetector.estimate(samples: samples, sampleRate: sampleRate)

        #expect(reading != nil)
        if let reading {
            #expect(abs(reading.frequency - string.frequency) < 0.7)
            #expect(reading.confidence > 0.75)
        }
    }

    @Test("Every instrument has tunings with stable string identifiers")
    func validatesCatalog() {
        for instrument in InstrumentCatalog.all {
            #expect(!instrument.tunings.isEmpty)
            for tuning in instrument.tunings {
                #expect(!tuning.strings.isEmpty)
                #expect(tuning.strings.map(\.id) == Array(tuning.strings.indices))
            }
        }
    }

    @Test("Cents are negative when flat and positive when sharp")
    func centsDirection() {
        #expect(TunerEngine.cents(from: 82.0, to: 82.41) < 0)
        #expect(TunerEngine.cents(from: 83.0, to: 82.41) > 0)
        #expect(abs(TunerEngine.cents(from: 110, to: 110)) < 0.001)
    }

    @Test("Silence is ignored")
    func ignoresSilence() {
        let reading = PitchDetector.estimate(samples: [Float](repeating: 0, count: 4_096), sampleRate: 44_100)
        #expect(reading == nil)
    }

    private func syntheticGuitarTone(frequency: Double, sampleRate: Double) -> [Float] {
        (0..<4_096).map { index in
            let phase = 2 * Double.pi * frequency * Double(index) / sampleRate
            let fundamental = 0.72 * sin(phase)
            let secondHarmonic = 0.20 * sin(phase * 2 + 0.2)
            let thirdHarmonic = 0.08 * sin(phase * 3 + 0.5)
            return Float(fundamental + secondHarmonic + thirdHarmonic)
        }
    }
}
