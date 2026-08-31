import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var tuner = TunerEngine()
    @Environment(\.scenePhase) private var scenePhase

    private let accent = Color(red: 1.0, green: 0.58, blue: 0.18)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.075, green: 0.07, blue: 0.065), Color(red: 0.025, green: 0.025, blue: 0.027)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 14) {
                    header
                    settingsBar
                    tuningSurface
                    permissionMessage
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .task { await tuner.start() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, tuner.state == .idle {
                Task { await tuner.start() }
            } else if phase == .background {
                tuner.stop()
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(accent.opacity(0.14))
                Image(systemName: "tuningfork")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(accent)
            }
            .frame(width: 42, height: 42)

            Text("STRINGER")
                .font(.system(size: 18, weight: .black, design: .rounded))
                .tracking(2.1)

            Spacer()

            Button(action: tuner.toggleListening) {
                ZStack {
                    Circle()
                        .fill(tuner.isListening ? accent : Color.white.opacity(0.08))
                    Circle()
                        .stroke(tuner.isListening ? accent.opacity(0.25) : Color.white.opacity(0.12), lineWidth: 7)
                    Image(systemName: tuner.isListening ? "waveform" : "mic.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(tuner.isListening ? Color.black : Color.white)
                }
                .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tuner.isListening ? "Stop listening" : "Start listening")
            .accessibilityIdentifier("microphoneButton")
        }
        .padding(.top, 10)
    }

    private var settingsBar: some View {
        HStack(spacing: 0) {
            Menu {
                ForEach(InstrumentCatalog.all) { instrument in
                    Button {
                        withAnimation(.snappy) { tuner.selectInstrument(instrument) }
                    } label: {
                        Label(instrument.name, systemImage: instrument == tuner.instrument ? "checkmark" : instrument.symbol)
                    }
                }
            } label: {
                SettingsValue(
                    label: "INSTRUMENT",
                    value: tuner.instrument.name,
                    symbol: tuner.instrument.symbol,
                    accent: accent
                )
            }
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Choose instrument, currently \(tuner.instrument.name)")

            Rectangle()
                .fill(Color.white.opacity(0.1))
                .frame(width: 1, height: 34)

            Menu {
                ForEach(tuner.instrument.tunings) { tuning in
                    Button {
                        withAnimation(.snappy) { tuner.selectTuning(tuning) }
                    } label: {
                        VStack(alignment: .leading) {
                            Text(tuning.name)
                            Text(tuning.notesLabel)
                        }
                    }
                }
            } label: {
                SettingsValue(
                    label: "TUNING",
                    value: tuner.tuning.name,
                    symbol: "slider.horizontal.3",
                    accent: accent
                )
            }
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Choose tuning, currently \(tuner.tuning.name)")
        }
        .frame(minHeight: 58)
        .background(compactCardBackground)
    }

    private var tuningSurface: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                Circle()
                    .fill(tuner.isListening ? Color.green : Color.secondary)
                    .frame(width: 8, height: 8)
                    .shadow(color: tuner.isListening ? .green : .clear, radius: 5)

                Text(tuner.isListening ? "LISTENING" : "PAUSED")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(tuner.frequency.map { String(format: "%.1f HZ", $0) } ?? "WAITING FOR NOTE")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .center, spacing: 14) {
                Group {
                    if let string = tuner.targetString {
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(string.name)
                                .font(.system(size: 112, weight: .black, design: .rounded))
                                .minimumScaleFactor(0.65)
                                .contentTransition(.numericText())

                            Text("\(string.octave)")
                                .font(.system(size: 28, weight: .black, design: .rounded))
                                .opacity(0.72)
                        }
                    } else {
                        Image(systemName: "waveform")
                            .font(.system(size: 54, weight: .bold))
                    }
                }
                .foregroundStyle(readingColor)
                .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 1, height: 92)

                VStack(alignment: .leading, spacing: 0) {
                    Text(centsText)
                        .font(.system(size: 50, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                    Text("CENTS")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .tracking(1.8)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 116)

            Label(directionTitle, systemImage: directionIcon)
                .font(.system(size: 20, weight: .black, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(tuner.frequency == nil ? readingColor : Color.black)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(
                    tuner.frequency == nil ? readingColor.opacity(0.14) : readingColor,
                    in: RoundedRectangle(cornerRadius: 15, style: .continuous)
                )

            PitchOffsetGauge(
                cents: tuner.frequency == nil ? nil : tuner.cents,
                accent: readingColor
            )
            .frame(height: 76)
            .accessibilityLabel("Pitch offset gauge")
            .accessibilityValue(tuner.frequency == nil ? "No pitch detected" : "\(centsText) cents, \(directionTitle)")

            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(tuner.instrument.name.uppercased()) HEADSTOCK")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(1.5)
                    Text(tuner.lockedString == nil ? "Automatic string detection" : "Manual string lock")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    withAnimation(.snappy) { tuner.select(nil) }
                } label: {
                    Label("AUTO", systemImage: tuner.lockedString == nil ? "checkmark.circle.fill" : "scope")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(0.8)
                        .foregroundStyle(tuner.lockedString == nil ? Color.black : accent)
                        .padding(.horizontal, 11)
                        .frame(height: 30)
                        .background(tuner.lockedString == nil ? accent : accent.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Use automatic string detection")
            }

            InstrumentHeadstockView(
                strings: tuner.tuning.strings,
                target: tuner.targetString,
                lockedString: tuner.lockedString,
                symbol: tuner.instrument.symbol,
                accent: accent
            ) { string in
                withAnimation(.snappy) {
                    tuner.select(tuner.lockedString == string ? nil : string)
                }
            }
            .frame(height: 260)
            .accessibilityLabel("\(tuner.instrument.name) headstock string selector")

            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)

            HStack {
                Text("PITCH MOVEMENT")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(1.5)
                Spacer()
                Text("HOLD THE TRACE IN THE CENTER")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            PitchHistoryChart(values: tuner.history, accent: readingColor)
                .frame(height: 112)
                .accessibilityLabel("Pitch history chart")
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(readingColor.opacity(tuner.frequency == nil ? 0.12 : 0.38), lineWidth: 1.5)
                }
                .shadow(color: readingColor.opacity(tuner.frequency == nil ? 0.05 : 0.14), radius: 24)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pitchReading")
    }

    @ViewBuilder
    private var permissionMessage: some View {
        switch tuner.state {
        case .permissionDenied:
            HStack(spacing: 12) {
                Image(systemName: "mic.slash.fill")
                    .foregroundStyle(accent)
                Text("Microphone access is off. Enable it in Settings to tune your instrument.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                Spacer()
                Button("Settings") {
                    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                    UIApplication.shared.open(url)
                }
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(accent)
            }
            .padding(14)
            .background(accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(.orange)
                .padding(14)
        default:
            EmptyView()
        }
    }

    private var compactCardBackground: some View {
        RoundedRectangle(cornerRadius: 19, style: .continuous)
            .fill(Color.white.opacity(0.05))
            .overlay {
                RoundedRectangle(cornerRadius: 19, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            }
    }

    private var readingColor: Color {
        guard tuner.frequency != nil else { return accent }
        return abs(tuner.cents) <= 3 ? Color(red: 0.3, green: 0.95, blue: 0.62) : accent
    }

    private var centsText: String {
        guard tuner.frequency != nil else { return "—" }
        let rounded = Int(tuner.cents.rounded())
        return rounded > 0 ? "+\(rounded)" : "\(rounded)"
    }

    private var directionTitle: String {
        guard tuner.frequency != nil else { return tuner.isListening ? "PLUCK A STRING" : "TAP TO START" }
        if abs(tuner.cents) <= 3 { return "IN TUNE" }
        return tuner.cents < 0 ? "TUNE UP" : "TUNE DOWN"
    }

    private var directionIcon: String {
        guard tuner.frequency != nil else { return "ear.fill" }
        if abs(tuner.cents) <= 3 { return "checkmark.circle.fill" }
        return tuner.cents < 0 ? "arrow.up.circle.fill" : "arrow.down.circle.fill"
    }
}

private struct SettingsValue: View {
    let label: String
    let value: String
    let symbol: String
    let accent: Color

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(accent)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 8, weight: .black, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }

            Spacer(minLength: 2)
            Image(systemName: "chevron.down")
                .font(.system(size: 8, weight: .black))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 58)
        .contentShape(Rectangle())
    }
}

private struct InstrumentHeadstockView: View {
    let strings: [TunedString]
    let target: TunedString?
    let lockedString: TunedString?
    let symbol: String
    let accent: Color
    let onSelect: (TunedString) -> Void

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let headWidth = min(132.0, size.width * 0.4)
            let headX = (size.width - headWidth) / 2
            let leftCount = (strings.count + 1) / 2
            let rightCount = strings.count - leftCount
            let topPegY = 55.0
            let bottomPegY = size.height - 62.0

            ZStack {
                InstrumentHeadstockShape()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.44, green: 0.21, blue: 0.075), Color(red: 0.16, green: 0.06, blue: 0.025)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        InstrumentHeadstockShape()
                            .stroke(Color(red: 0.72, green: 0.36, blue: 0.12).opacity(0.75), lineWidth: 2)
                    }
                    .frame(width: headWidth, height: size.height - 6)
                    .position(x: size.width / 2, y: size.height / 2)

                Canvas { context, canvasSize in
                    // The tuning button sits outside the headstock. A metal shaft
                    // passes through the wood to a separate winding post inside it.
                    for string in strings {
                        let left = string.id < leftCount
                        let sideCount = left ? leftCount : rightCount
                        let row = left ? leftCount - 1 - string.id : string.id - leftCount
                        let pegY = sideCount <= 1
                            ? canvasSize.height / 2
                            : topPegY + Double(row) * (bottomPegY - topPegY) / Double(sideCount - 1)
                        let keyX = left ? 37.0 : canvasSize.width - 37.0
                        let postX = left ? headX + 20 : headX + headWidth - 20
                        let shaftStartX = left ? keyX + 23 : keyX - 23
                        let shaftEndX = left ? postX - 7 : postX + 7

                        var machineShaft = Path()
                        machineShaft.move(to: CGPoint(x: shaftStartX, y: pegY))
                        machineShaft.addLine(to: CGPoint(x: shaftEndX, y: pegY))
                        context.stroke(
                            machineShaft,
                            with: .color(target == string ? accent.opacity(0.92) : .white.opacity(0.42)),
                            style: StrokeStyle(lineWidth: target == string ? 5 : 4, lineCap: .round)
                        )

                        var shaftCore = Path()
                        shaftCore.move(to: CGPoint(x: shaftStartX, y: pegY))
                        shaftCore.addLine(to: CGPoint(x: shaftEndX, y: pegY))
                        context.stroke(
                            shaftCore,
                            with: .color(.black.opacity(0.34)),
                            style: StrokeStyle(lineWidth: 1.2, lineCap: .round)
                        )
                    }

                    for string in strings {
                        let left = string.id < leftCount
                        let sideCount = left ? leftCount : rightCount
                        let row = left ? leftCount - 1 - string.id : string.id - leftCount
                        let pegY = sideCount <= 1
                            ? canvasSize.height / 2
                            : topPegY + Double(row) * (bottomPegY - topPegY) / Double(sideCount - 1)
                        let postX = left ? headX + 20 : headX + headWidth - 20
                        let spacing = min(12.0, headWidth * 0.095)
                        let centerOffset = Double(strings.count - 1) / 2
                        let nutX = headX + headWidth / 2 + (Double(string.id) - centerOffset) * spacing
                        let nutY = canvasSize.height - 30

                        var stringPath = Path()
                        stringPath.move(to: CGPoint(x: nutX, y: canvasSize.height + 3))
                        stringPath.addLine(to: CGPoint(x: nutX, y: nutY))
                        stringPath.addLine(to: CGPoint(x: postX, y: pegY))
                        context.stroke(
                            stringPath,
                            with: .color(target == string ? accent : .white.opacity(left ? 0.72 : 0.52)),
                            style: StrokeStyle(
                                lineWidth: target == string ? 3.2 : Double(strings.count - string.id) * 0.28 + 0.65,
                                lineCap: .round,
                                lineJoin: .round
                            )
                        )
                    }

                    // Draw the posts over the string endpoints so the strings look
                    // inserted into—and wound around—the post instead of the key.
                    for string in strings {
                        let left = string.id < leftCount
                        let sideCount = left ? leftCount : rightCount
                        let row = left ? leftCount - 1 - string.id : string.id - leftCount
                        let pegY = sideCount <= 1
                            ? canvasSize.height / 2
                            : topPegY + Double(row) * (bottomPegY - topPegY) / Double(sideCount - 1)
                        let postX = left ? headX + 20 : headX + headWidth - 20
                        let isActive = target == string
                        let postCenter = CGPoint(x: postX, y: pegY)
                        let outerPost = Path(ellipseIn: CGRect(x: postX - 9, y: pegY - 9, width: 18, height: 18))
                        let postCap = Path(ellipseIn: CGRect(x: postX - 4, y: pegY - 4, width: 8, height: 8))

                        context.fill(outerPost, with: .color(Color(red: 0.28, green: 0.27, blue: 0.25)))
                        context.stroke(
                            outerPost,
                            with: .color(isActive ? accent : .white.opacity(0.78)),
                            lineWidth: isActive ? 3 : 2
                        )
                        context.fill(postCap, with: .color(.black.opacity(0.76)))

                        var winding = Path()
                        winding.addArc(
                            center: postCenter,
                            radius: 6.3,
                            startAngle: .degrees(left ? 205 : -25),
                            endAngle: .degrees(left ? 500 : 270),
                            clockwise: false
                        )
                        context.stroke(
                            winding,
                            with: .color(isActive ? accent : .white.opacity(0.72)),
                            style: StrokeStyle(lineWidth: isActive ? 2.2 : 1.35, lineCap: .round)
                        )
                    }

                    var nut = Path()
                    nut.move(to: CGPoint(x: headX + 13, y: canvasSize.height - 30))
                    nut.addLine(to: CGPoint(x: headX + headWidth - 13, y: canvasSize.height - 30))
                    context.stroke(nut, with: .color(.white.opacity(0.88)), lineWidth: 5)
                }

                VStack(spacing: 4) {
                    Image(systemName: symbol)
                        .font(.system(size: 20, weight: .bold))
                    Text("TUNE")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .tracking(1.4)
                }
                .foregroundStyle(accent.opacity(0.82))
                .position(x: size.width / 2, y: 104)

                ForEach(strings) { string in
                    let left = string.id < leftCount
                    let sideCount = left ? leftCount : rightCount
                    let row = left ? leftCount - 1 - string.id : string.id - leftCount
                    let pegY = sideCount <= 1
                        ? size.height / 2
                        : topPegY + Double(row) * (bottomPegY - topPegY) / Double(sideCount - 1)

                    HeadstockTuningKey(
                        string: string,
                        isActive: target == string,
                        isLocked: lockedString == string,
                        accent: accent,
                        action: { onSelect(string) }
                    )
                    .position(x: left ? 37 : size.width - 37, y: pegY)
                }
            }
        }
    }
}

private struct HeadstockTuningKey: View {
    let string: TunedString
    let isActive: Bool
    let isLocked: Bool
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(isActive ? accent : Color(red: 0.17, green: 0.17, blue: 0.18))
                    .shadow(color: isActive ? accent.opacity(0.55) : .black.opacity(0.35), radius: isActive ? 11 : 5, y: 3)
                Circle()
                    .stroke(isLocked ? Color.white.opacity(0.82) : Color.white.opacity(isActive ? 0.38 : 0.16), lineWidth: isLocked ? 2.5 : 1)
                VStack(spacing: -2) {
                    Text(string.name)
                        .font(.system(size: string.name.count > 1 ? 16 : 21, weight: .black, design: .rounded))
                    Text("\(string.octave)")
                        .font(.system(size: 8, weight: .bold, design: .rounded))
                        .opacity(0.7)
                }
                .foregroundStyle(isActive ? Color.black : Color.white)
            }
            .frame(width: 54, height: 54)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(string.displayName) tuning key, \(String(format: "%.2f", string.frequency)) hertz")
        .accessibilityHint("Double tap to \(isLocked ? "return to automatic detection" : "lock this string")")
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}

private struct InstrumentHeadstockShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addCurve(
            to: CGPoint(x: rect.maxX * 0.82, y: rect.height * 0.16),
            control1: CGPoint(x: rect.maxX * 0.72, y: rect.minY),
            control2: CGPoint(x: rect.maxX * 0.84, y: rect.height * 0.07)
        )
        path.addLine(to: CGPoint(x: rect.maxX * 0.92, y: rect.height * 0.72))
        path.addCurve(
            to: CGPoint(x: rect.maxX * 0.72, y: rect.maxY),
            control1: CGPoint(x: rect.maxX * 0.95, y: rect.height * 0.86),
            control2: CGPoint(x: rect.maxX * 0.82, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.maxX * 0.28, y: rect.maxY))
        path.addCurve(
            to: CGPoint(x: rect.maxX * 0.08, y: rect.height * 0.72),
            control1: CGPoint(x: rect.maxX * 0.18, y: rect.maxY),
            control2: CGPoint(x: rect.maxX * 0.05, y: rect.height * 0.86)
        )
        path.addLine(to: CGPoint(x: rect.maxX * 0.18, y: rect.height * 0.16))
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control1: CGPoint(x: rect.maxX * 0.16, y: rect.height * 0.07),
            control2: CGPoint(x: rect.maxX * 0.28, y: rect.minY)
        )
        path.closeSubpath()
        return path
    }
}

private struct PitchOffsetGauge: View {
    let cents: Double?
    let accent: Color

    var body: some View {
        GeometryReader { geometry in
            let sidePadding = 14.0
            let trackWidth = max(1, geometry.size.width - sidePadding * 2)

            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let midY = 27.0
                    var baseline = Path()
                    baseline.move(to: CGPoint(x: sidePadding, y: midY))
                    baseline.addLine(to: CGPoint(x: size.width - sidePadding, y: midY))
                    context.stroke(baseline, with: .color(.white.opacity(0.16)), lineWidth: 2)

                    for tick in -10...10 {
                        let fraction = Double(tick + 10) / 20
                        let x = sidePadding + trackWidth * fraction
                        let major = tick == 0 || tick % 5 == 0
                        var line = Path()
                        line.move(to: CGPoint(x: x, y: midY - (major ? 12 : 6)))
                        line.addLine(to: CGPoint(x: x, y: midY + (major ? 12 : 6)))
                        context.stroke(
                            line,
                            with: .color(tick == 0 ? accent.opacity(0.9) : .white.opacity(major ? 0.42 : 0.2)),
                            lineWidth: tick == 0 ? 3 : 1
                        )
                    }
                }

                if let cents {
                    let normalized = (max(-50, min(50, cents)) + 50) / 100
                    let x = sidePadding + trackWidth * normalized
                    VStack(spacing: 2) {
                        Image(systemName: "triangle.fill")
                            .font(.system(size: 11, weight: .black))
                            .rotationEffect(.degrees(180))
                        RoundedRectangle(cornerRadius: 2)
                            .frame(width: 4, height: 28)
                    }
                    .foregroundStyle(accent)
                    .shadow(color: accent.opacity(0.7), radius: 7)
                    .position(x: x, y: 20)
                    .animation(.spring(response: 0.22, dampingFraction: 0.78), value: cents)
                }

                HStack {
                    Text("−50")
                    Spacer()
                    Text("0")
                    Spacer()
                    Text("+50")
                }
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(.secondary)
                .padding(.horizontal, sidePadding - 1)
                .padding(.top, 52)
            }
        }
    }
}

private struct PitchHistoryChart: View {
    let values: [Double]
    let accent: Color

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Canvas { context, size in
                    for fraction in [0.0, 0.25, 0.5, 0.75, 1.0] {
                        let y = size.height * fraction
                        var line = Path()
                        line.move(to: CGPoint(x: 34, y: y))
                        line.addLine(to: CGPoint(x: size.width, y: y))
                        context.stroke(
                            line,
                            with: .color(fraction == 0.5 ? accent.opacity(0.72) : .white.opacity(0.08)),
                            style: StrokeStyle(lineWidth: fraction == 0.5 ? 1.5 : 1, dash: fraction == 0.5 ? [] : [4, 5])
                        )
                    }

                    guard !values.isEmpty else { return }
                    var path = Path()
                    let plotWidth = size.width - 38
                    for (index, value) in values.enumerated() {
                        let x = 34 + plotWidth * Double(index) / Double(max(values.count - 1, 1))
                        let y = size.height * (0.5 - max(-50, min(50, value)) / 100)
                        if index == 0 { path.move(to: CGPoint(x: x, y: y)) }
                        else { path.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    context.stroke(path, with: .color(accent.opacity(0.22)), lineWidth: 8)
                    context.stroke(path, with: .color(accent), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }

                VStack {
                    Text("HIGH")
                    Spacer()
                    Text("IN")
                    Spacer()
                    Text("LOW")
                }
                .font(.system(size: 8, weight: .black, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(.secondary)
                .frame(width: 29, height: geometry.size.height)

                if values.isEmpty {
                    Text("Pitch trace appears here")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(red: 0.09, green: 0.085, blue: 0.08), in: Capsule())
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                        .padding(.leading, 34)
                }
            }
        }
    }
}
