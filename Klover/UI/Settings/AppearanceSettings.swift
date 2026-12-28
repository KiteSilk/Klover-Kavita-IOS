import SwiftUI

struct AppearanceSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var s = model.settings
        Section("Theme") {
            ChoiceRow(title: "Theme", selection: $s.v.themeMode, segmented: true)
            VStack(alignment: .leading, spacing: 12) {
                Text("Accent colour")
                AccentSwatches(settings: s)
            }
            if s.v.accent == .custom {
                HueRow(hue: $s.v.accentHue)
            }
            SwitchRow(title: "True black", hint: "Pure black in the dark theme, saves battery on OLED", isOn: $s.v.amoled)
        }
        Section("Look") {
            ChoiceRow(title: "Corners", selection: $s.v.cornerStyle, segmented: true)
            ChoiceRow(title: "Font", selection: $s.v.appFont, segmented: true)
            SwitchRow(title: "Seasonal events", hint: "Decorations and a special profile border around holidays. Your colours never change.", isOn: $s.v.seasonalEvents)
        }
        Section("Library") {
            ChoiceRow(title: "Cover size", selection: $s.v.coverSize, segmented: true)
            SwitchRow(title: "Progress on covers", hint: "A thin bar under each cover you have started", isOn: $s.v.showProgress)
            ChoiceRow(title: "Grid spacing", selection: $s.v.gridSpacing, segmented: true)
            SwitchRow(title: "Made-up covers for text pages", hint: "Use a made-up cover with the title instead of a page from the book or PDF.", isOn: $s.v.textCoverPlaceholder)
                .id("ci-covers")
            SwitchRow(title: "Made-up covers for manga pages", hint: "Use a made-up cover with the title instead of a black and white page of manga panels. A real cover from MangaDex comes first when it has one.", isOn: $s.v.mangaPageCovers)
            SwitchRow(title: "Details under covers", hint: "The line under a title: library, number of new chapters…", isOn: $s.v.showSubtitles)
            ChoiceRow(title: "Sort by", selection: $s.v.librarySort)
            SwitchRow(title: "Download markers on covers", hint: "A badge on downloaded series and volumes", isOn: $s.v.downloadBadges)
            ChoiceRow(title: "Start tab", selection: $s.v.startTab)
        }
        Section("Home") {
            Toggle("Continue reading", isOn: $s.v.homeContinue)
                .id("ci-home")
            Toggle("Recently updated", isOn: $s.v.homeUpdated)
            Toggle("Recently added", isOn: $s.v.homeAdded)
            Toggle("Reading stats", isOn: $s.v.homeStats)
        }
        Section("Feel") {
            ChoiceRow(title: "Motion", selection: $s.v.motionStyle, segmented: true)
            SwitchRow(title: "Cover flight", hint: "The cover you tap flies to the series page", isOn: $s.v.coverFlight)
                .disabled(s.v.motionStyle == .reduced)
            SwitchRow(title: "Hold to peek", hint: "Hold a cover to lift it and see quick actions", isOn: $s.v.holdToPeek)
            Toggle("Haptic feedback", isOn: $s.v.haptics)
            if UIDevice.current.userInterfaceIdiom == .phone { TabBarShrinkRow(shrink: $s.v.tabBarShrink) }
        }
    }
}

// how small the tab bar gets while scrolling down; dragging it shows the result on the bar
struct TabBarShrinkRow: View {
    @Binding var shrink: Double
    @Environment(TabBarState.self) private var bar: TabBarState?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Tab bar shrink")
                Spacer()
                Group { if shrink > 0 { Text("\(Int((shrink * 100).rounded()))%") } else { Text("Off") } }
                    .foregroundStyle(.secondary).monospacedDigit()
            }
            Slider(value: $shrink, in: 0...0.3, step: 0.02) { editing in bar?.previewing = editing }
            Text("How much smaller the tab bar gets while you scroll down. Off keeps it as it is.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

struct AccentSwatches: View {
    @Bindable var settings: AppSettings

    var body: some View {
        FlowLayout(spacing: 14) {
            ForEach(Accent.allCases, id: \.self) { accent in
                let selected = settings.v.accent == accent
                Button { settings.v.accent = accent } label: {
                    Circle()
                        .fill(fill(accent))
                        .frame(width: 40, height: 40)
                        .overlay { if selected { Image(systemName: "checkmark").font(.headline).foregroundStyle(.white) } }
                        .padding(4)
                        .overlay { Circle().strokeBorder(selected ? Color.primary.opacity(0.7) : .clear, lineWidth: 2.5) }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(accent.title)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private func fill(_ accent: Accent) -> AnyShapeStyle {
        switch accent {
        case .system: AnyShapeStyle(Color.blue.gradient)
        case .custom: AnyShapeStyle(AngularGradient(colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red], center: .center))
        default: AnyShapeStyle(accent.color(hue: settings.v.accentHue).gradient)
        }
    }
}

struct HueRow: View {
    @Binding var hue: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Accent hue")
            Slider(value: $hue, in: 0...360)
                .tint(Accent.custom.color(hue: hue))
        }
    }
}

extension Accent {
    func color(hue: Double) -> Color {
        switch self {
        case .system: .blue
        case .custom: Color(hue: hue / 360, saturation: 0.55, brightness: 0.72)
        default:
            if let (r, g, b) = seed { Color(red: r / 255, green: g / 255, blue: b / 255) } else { .accentColor }
        }
    }
}
