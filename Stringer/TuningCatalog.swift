import Foundation

struct TunedString: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let octave: Int
    let frequency: Double

    var displayName: String { "\(name)\(octave)" }
}

struct TuningPreset: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let strings: [TunedString]

    var notesLabel: String {
        strings.map(\.name).joined(separator: " ")
    }
}

struct InstrumentProfile: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let symbol: String
    let tunings: [TuningPreset]
}

nonisolated enum InstrumentCatalog {
    static let guitar = InstrumentProfile(
        id: "guitar",
        name: "Guitar",
        symbol: "guitars.fill",
        tunings: [
            tuning("guitar-standard", "Standard", [
                ("E", 2, 40), ("A", 2, 45), ("D", 3, 50),
                ("G", 3, 55), ("B", 3, 59), ("E", 4, 64)
            ]),
            tuning("guitar-drop-d", "Drop D", [
                ("D", 2, 38), ("A", 2, 45), ("D", 3, 50),
                ("G", 3, 55), ("B", 3, 59), ("E", 4, 64)
            ]),
            tuning("guitar-half-step", "Half Step Down", [
                ("E♭", 2, 39), ("A♭", 2, 44), ("D♭", 3, 49),
                ("G♭", 3, 54), ("B♭", 3, 58), ("E♭", 4, 63)
            ]),
            tuning("guitar-dadgad", "DADGAD", [
                ("D", 2, 38), ("A", 2, 45), ("D", 3, 50),
                ("G", 3, 55), ("A", 3, 57), ("D", 4, 62)
            ]),
            tuning("guitar-open-g", "Open G", [
                ("D", 2, 38), ("G", 2, 43), ("D", 3, 50),
                ("G", 3, 55), ("B", 3, 59), ("D", 4, 62)
            ]),
            tuning("guitar-open-d", "Open D", [
                ("D", 2, 38), ("A", 2, 45), ("D", 3, 50),
                ("F♯", 3, 54), ("A", 3, 57), ("D", 4, 62)
            ])
        ]
    )

    static let bass = InstrumentProfile(
        id: "bass",
        name: "Bass",
        symbol: "guitars.fill",
        tunings: [
            tuning("bass-standard", "Standard 4-string", [
                ("E", 1, 28), ("A", 1, 33), ("D", 2, 38), ("G", 2, 43)
            ]),
            tuning("bass-drop-d", "Drop D", [
                ("D", 1, 26), ("A", 1, 33), ("D", 2, 38), ("G", 2, 43)
            ]),
            tuning("bass-five-string", "Standard 5-string", [
                ("B", 0, 23), ("E", 1, 28), ("A", 1, 33), ("D", 2, 38), ("G", 2, 43)
            ]),
            tuning("bass-drop-c", "Drop C", [
                ("C", 1, 24), ("G", 1, 31), ("C", 2, 36), ("F", 2, 41)
            ])
        ]
    )

    static let ukulele = InstrumentProfile(
        id: "ukulele",
        name: "Ukulele",
        symbol: "music.note",
        tunings: [
            tuning("ukulele-standard", "Standard (High G)", [
                ("G", 4, 67), ("C", 4, 60), ("E", 4, 64), ("A", 4, 69)
            ]),
            tuning("ukulele-low-g", "Low G", [
                ("G", 3, 55), ("C", 4, 60), ("E", 4, 64), ("A", 4, 69)
            ]),
            tuning("ukulele-baritone", "Baritone", [
                ("D", 3, 50), ("G", 3, 55), ("B", 3, 59), ("E", 4, 64)
            ]),
            tuning("ukulele-d", "D Tuning", [
                ("A", 4, 69), ("D", 4, 62), ("F♯", 4, 66), ("B", 4, 71)
            ])
        ]
    )

    static let violin = InstrumentProfile(
        id: "violin",
        name: "Violin",
        symbol: "music.note.list",
        tunings: [
            tuning("violin-standard", "Standard", [
                ("G", 3, 55), ("D", 4, 62), ("A", 4, 69), ("E", 5, 76)
            ]),
            tuning("violin-cajun", "Cajun", [
                ("F", 3, 53), ("C", 4, 60), ("G", 4, 67), ("D", 5, 74)
            ]),
            tuning("violin-cross-a", "Cross A", [
                ("A", 3, 57), ("E", 4, 64), ("A", 4, 69), ("C♯", 5, 73)
            ])
        ]
    )

    static let all = [guitar, bass, ukulele, violin]

    private static func tuning(
        _ id: String,
        _ name: String,
        _ pitches: [(String, Int, Int)]
    ) -> TuningPreset {
        TuningPreset(
            id: id,
            name: name,
            strings: pitches.enumerated().map { index, pitch in
                TunedString(
                    id: index,
                    name: pitch.0,
                    octave: pitch.1,
                    frequency: 440 * pow(2, Double(pitch.2 - 69) / 12)
                )
            }
        )
    }
}
