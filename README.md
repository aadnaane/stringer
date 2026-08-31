<p align="center">
  <img src="Stringer/Assets.xcassets/AppIcon.appiconset/StringerAppIcon.png" alt="Stringer app icon" width="144">
</p>

<h1 align="center">Stringer</h1>

<p align="center"><strong>A visual, multi-instrument tuner for iPhone.</strong></p>

Stringer is a native iOS instrument tuner built with SwiftUI and AVFoundation. It listens through the device microphone, detects the closest configured string, and shows whether the player should tune up or down using a large cents display and pitch-movement gauge.

The interface keeps the instrument headstock visible. Every rendered string runs to its own winding post and tuning key, while the currently detected or manually selected string is highlighted.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/images/stringer-main.png" alt="Stringer main tuning screen"></td>
    <td align="center"><img src="docs/images/stringer-instruments.png" alt="Stringer instrument selection menu"></td>
    <td align="center"><img src="docs/images/stringer-tunings.png" alt="Stringer tuning selection menu"></td>
  </tr>
  <tr>
    <td align="center"><strong>Main tuner</strong></td>
    <td align="center"><strong>Instrument selection</strong></td>
    <td align="center"><strong>Tuning presets</strong></td>
  </tr>
</table>

## Features

- Real-time pitch detection using the YIN estimation algorithm
- Automatic detection of the nearest string
- Manual string locking by tapping a tuning key
- Cents, detected frequency, and tune-up/tune-down guidance
- Pitch-history visualization for steadier tuning
- Instrument-specific headstock with separate strings, winding posts, shafts, and keys
- Saved instrument and tuning selections
- On-device audio processing
- VoiceOver labels for the principal controls

## Instruments and tunings

| Instrument | Included tunings |
| --- | --- |
| Guitar | Standard, Drop D, Half Step Down, DADGAD, Open G, Open D |
| Bass | Standard 4-string, Drop D, Standard 5-string, Drop C |
| Ukulele | Standard (High G), Low G, Baritone, D Tuning |
| Violin | Standard, Cajun, Cross A |

## Requirements

- A Mac with Xcode and the iOS SDK
- iOS 26.5 or later with the project's current deployment setting
- Microphone access

The deployment target can be lowered in the app target's **General** settings if support for an earlier iOS release is needed. Test the app on that release after changing it.

## Getting started

1. Clone or download this repository.
2. Open `Stringer.xcodeproj` in Xcode.
3. Select the **Stringer** app target.
4. Open **Signing & Capabilities**, enable automatic signing, and select your development team.
5. Change the bundle identifier if Xcode reports that it is unavailable.
6. Select an iPhone simulator or a connected iPhone as the run destination.
7. Press **Command-R** to build and run.
8. Allow microphone access when Stringer requests it.

For a physical iPhone, enable **Developer Mode** under **Settings > Privacy & Security > Developer Mode** when prompted.

## Using Stringer

1. Choose an instrument and tuning from the controls at the top.
2. Pluck one string at a time and let the note ring clearly.
3. Follow the central instruction:
   - **Tune up** means the detected pitch is flat.
   - **Tune down** means the detected pitch is sharp.
   - **Perfectly in tune** appears within three cents of the target.
4. Use **Auto** for automatic string detection, or tap a tuning key to lock detection to a specific string.

For the best result, tune in a quiet room, hold the device near the instrument, and mute the other strings while plucking.

## Project structure

| File | Responsibility |
| --- | --- |
| `ContentView.swift` | SwiftUI interface, tuning gauge, settings, and instrument headstock |
| `TunerEngine.swift` | Microphone session, YIN pitch detection, smoothing, and tuner state |
| `TuningCatalog.swift` | Instruments, tuning presets, notes, octaves, and target frequencies |
| `StringerApp.swift` | Application entry point |

## Testing

The project contains pitch-detector unit tests and UI launch tests. Run them in Xcode with **Product > Test** or **Command-U**.

From the command line, with a matching simulator installed:

```sh
xcodebuild test \
  -project "Stringer.xcodeproj" \
  -scheme "Stringer" \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Privacy

Stringer needs microphone access to measure pitch. Audio samples are analyzed locally on the device and are not recorded, uploaded, or shared by the current implementation. Only the selected instrument and tuning are saved in `UserDefaults`.

## Contributing

Issues and pull requests are welcome. Please keep changes focused, add or update tests when practical, and verify the interface on both a simulator and a physical device when changing audio behavior.

## License

Stringer is available under the [MIT License](LICENSE).
