import AVFoundation
import SwiftUI

struct ReaderSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var s = model.settings
        Section("Pages") {
            ChoiceRow(title: "Style", selection: $s.v.readingStyle, segmented: true)
            SwitchRow(title: "Detect direction and style", hint: "Picks direction and style per series from its tags and pages. Off: use the choices below.", isOn: $s.v.autoDirection)
            SwitchRow(title: "Trim white borders for new series", hint: "Crops each page's empty margin so the art is bigger.", isOn: $s.v.imageTrim)
            SwitchRow(title: "Auto contrast for new series", hint: "Turns grey paper white and faded ink black, page by page.", isOn: $s.v.imageAutoContrast)
            ChoiceRow(title: "Direction", selection: $s.v.readingDirection, segmented: true)
            ChoiceRow(title: "Pages on screen", selection: $s.v.pageMode, segmented: true)
            SwitchRow(title: "Cover on its own", hint: "Show the first page alone, like a printed book", isOn: $s.v.coverAlone)
            ChoiceRow(title: "Background", selection: $s.v.readerBackground)
            ChoiceRow(title: "Page turn", selection: $s.v.pageTurn)
        }
        // only on a phone that folds
        if model.fold.available {
            Section("Foldable") {
                SwitchRow(title: "Tabletop mode", hint: "Stood like a laptop, the page stays in the upper half and the controls move to the lower. Held open like a book, books and comics show two pages.", isOn: $s.v.tabletopMode)
            }
        }
        Section("Behavior") {
            Toggle("Tap zones", isOn: $s.v.tapZones)
            if s.v.tapZones { ChoiceRow(title: "Tap zone size", selection: $s.v.tapZoneSize, segmented: true) }
            Toggle("Invert tap zones", isOn: $s.v.invertTapZones).disabled(!s.v.tapZones)
            Toggle("Turn pages with the volume buttons", isOn: $s.v.volumeKeys)
            SwitchRow(title: "Keep zoom between pages", hint: "A zoomed page stays zoomed in the same place on the next one. Not used in guided view.", isOn: $s.v.keepZoom)
            Toggle("Show page number", isOn: $s.v.showPageNumber)
            Toggle("Keep screen on", isOn: $s.v.keepScreenOn)
            SwitchRow(title: "Look up chapters online", hint: "Finds chapter names on MangaDex. Only the series title and volume number are sent.", isOn: $s.v.chapterLookup)
            VStack(alignment: .leading, spacing: 6) {
                ChoiceRow(title: "Real volume covers", selection: $s.v.mangaDexCovers)
                Text("Swaps a volume cover that is missing, or only a page of the manga, for the real cover. Pages only leaves colour covers alone, Always uses MangaDex whenever it has one. Only manga, comic and light novel libraries are asked, and only the series title is sent; nothing is asked with data saver.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Toggle("Hide the status bar", isOn: $s.v.immersive)
            SliderRow(title: "Brightness", value: $s.v.readerBrightness, range: 0...1) { $0 < 0.05 ? String(localized: "System") : "\(Int($0 * 100))%" }
            SliderRow(title: "Warm tint", value: $s.v.readerWarmth, range: 0...1) { "\(Int($0 * 100))%" }
            ChoiceRow(title: "Orientation", selection: $s.v.readerOrientation, segmented: true)
            Picker("Pages to preload", selection: $s.v.preloadScreens) {
                ForEach(1...4, id: \.self) { Text("\($0)").tag($0) }
            }
            ChoiceRow(title: "Double-tap zoom", selection: $s.v.doubleTapZoom, segmented: true)
        }
        Section {
            NavigationLink("Info bar") { InfoBarSettings() }
        } footer: {
            Text("A quiet line at the bottom of the reader. Each kind of reader has its own.")
        }
        Section("Read Aloud") {
            SliderRow(title: "Speed", value: $s.v.ttsSpeed, range: 0.6...2) { String(format: "%.2fx", $0) }
            VoiceLanguageRow(language: $s.v.ttsLanguage)
            SwitchRow(title: "Follow along", hint: "The page follows the voice", isOn: $s.v.ttsFollow)
            Toggle("Continue with the next section", isOn: $s.v.ttsAutoNext)
        }
        Section("Books") {
            BookPreview(values: s.v)
            SliderRow(title: "Text size", value: $s.v.bookFontScale, range: 0.7...2.2) { "\(Int($0 * 100))%" }
            SliderRow(title: "Line spacing", value: $s.v.bookLineSpacing, range: 1.2...2.2) { String(format: "%.1f", $0) }
            SliderRow(title: "Letter spacing", value: $s.v.bookLetterSpacing, range: 0...0.12) { String(format: "%.2f em", $0) }
            SliderRow(title: "Word spacing", value: $s.v.bookWordSpacing, range: 0...0.5) { String(format: "%.2f em", $0) }
            ChoiceRow(title: "Font", selection: $s.v.bookFont)
            ChoiceRow(title: "Weight", selection: $s.v.bookWeight, segmented: true)
            IntSliderRow(title: "Side margins", value: $s.v.bookMargin, range: 8...72)
            IntSliderRow(title: "Top margin", value: $s.v.bookTopPad, range: 0...80)
            IntSliderRow(title: "Bottom margin", value: $s.v.bookBottomPad, range: 0...80)
            Toggle("Justify text", isOn: $s.v.bookJustify)
            Toggle("Hyphenate", isOn: $s.v.bookHyphenate)
            SwitchRow(title: "Use the book's styles", hint: "Follow the book's margins, indents, colours and tables. Off: plain text.", isOn: $s.v.bookStyles)
            Toggle("Indent paragraphs", isOn: $s.v.bookIndent)
            ChoiceRow(title: "Paragraph spacing", selection: $s.v.bookParagraphs)
            ChoiceRow(title: "Page turn", selection: $s.v.pageTurn)
            BookThemeRows(values: $s.v)
        }
        Section {
            ExperimentalRows(values: $s.v)
        } header: {
            Text("Experimental")
        } footer: {
            Text("These can be slow or wrong. They are off by default.")
        }
    }
}

struct InfoBarSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var s = model.settings
        Form {
            bar("Books", $s.v.infoBook)
            bar("PDFs", $s.v.infoPdf)
            bar("Comics and manga", $s.v.infoPages)
            bar("Webtoons", $s.v.infoWebtoon)
        }
        .navigationTitle("Info bar")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func bar(_ title: LocalizedStringKey, _ binding: Binding<InfoBar>) -> some View {
        Section(title) {
            Toggle("Title", isOn: binding.title)
            Toggle("Progress", isOn: binding.progress)
            Toggle("Battery", isOn: binding.battery)
            Toggle("Clock", isOn: binding.clock)
        }
    }
}

struct VoiceLanguageRow: View {
    @Binding var language: String

    private var languages: [String] {
        Array(Set(AVSpeechSynthesisVoice.speechVoices().map(\.language))).sorted()
    }

    var body: some View {
        Picker("Voice language", selection: $language) {
            Text("Follow the book").tag("")
            ForEach(languages, id: \.self) { code in
                Text(Locale.current.localizedString(forIdentifier: code) ?? code).tag(code)
            }
        }
    }
}

struct BookPreview: View {
    let values: SettingsValues

    var body: some View {
        let palette = BookPalette(values: values)
        Text("It was the best of times, it was the worst of times, it was the age of wisdom, it was the age of foolishness.")
            .font(values.bookFont.swiftUI(size: 17 * values.bookFontScale, weight: values.bookWeight))
            .lineSpacing(values.bookLineSpacing * 4)
            .tracking(values.bookLetterSpacing * 17)
            .multilineTextAlignment(values.bookJustify ? .leading : .leading)
            .foregroundStyle(palette.text)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.background, in: .rect(cornerRadius: 12, style: .continuous))
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
    }
}

struct BookThemeRows: View {
    @Binding var values: SettingsValues

    var body: some View {
        ChoiceRow(title: "Page colour", selection: $values.bookTheme)
            .id("ci-pagecolor")
        if values.bookTheme == .custom {
            ColorPicker("Background", selection: color(\.bookCustomBackground), supportsOpacity: false)
            ColorPicker("Text", selection: color(\.bookCustomText), supportsOpacity: false)
            ColorPicker("Links", selection: color(\.bookCustomLink), supportsOpacity: false)
        }
    }

    private func color(_ key: WritableKeyPath<SettingsValues, Int>) -> Binding<Color> {
        Binding(get: { Color(argb: values[keyPath: key]) }, set: { values[keyPath: key] = $0.argb })
    }
}

struct ExperimentalRows: View {
    @Binding var values: SettingsValues

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ChoiceRow(title: "Vertical text", selection: $values.verticalText)
            Text("Lay text out in columns running from the right, as in Japanese books. Off, only for books that ask for it, or all text.")
                .font(.footnote).foregroundStyle(.secondary)
        }
        if values.verticalText != .off {
            ChoiceRow(title: "English in vertical text", selection: $values.verticalEnglish)
        }
        SwitchRow(title: "Guided view", hint: "Zooms a comic page to one panel at a time. Tap the edges to go to the next panel.", isOn: $values.guidedView)
        if values.guidedView {
            SwitchRow(title: "Outline the panels it finds", hint: "Draws what was found and in what order, to check a page.", isOn: $values.outlinePanels)
        }
    }
}

extension Color {
    init(argb: Int) {
        self.init(.sRGB, red: Double((argb >> 16) & 0xFF) / 255, green: Double((argb >> 8) & 0xFF) / 255,
                  blue: Double(argb & 0xFF) / 255, opacity: 1)
    }

    var argb: Int {
        let c = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        return 0xFF000000 | (Int((r * 255).rounded()) << 16) | (Int((g * 255).rounded()) << 8) | Int((b * 255).rounded())
    }
}

extension BookFont {
    func swiftUI(size: Double, weight: BookWeight) -> Font {
        let w: Font.Weight = switch weight { case .light: .light; case .regular: .regular; case .medium: .medium; case .bold: .bold }
        switch self {
        case .serif: return .system(size: size, weight: w, design: .serif)
        case .sans: return .system(size: size, weight: w, design: .default)
        case .mono: return .system(size: size, weight: w, design: .monospaced)
        case .dyslexic: return .custom("OpenDyslexic", size: size).weight(w)
        }
    }
}

// the page and text colours of a book theme
struct BookPalette {
    let background: Color
    let text: Color
    let link: Color

    // The reader forces a dark environment for its own chrome, so a dynamic colour read inside it always resolves dark. Anything that
    // should follow the app (the "App" page colour, the "Theme" reader background) is resolved against this instead: the Theme
    // setting, or the screen's real appearance when that is System.
    static func appearance(_ mode: ThemeMode) -> UIUserInterfaceStyle {
        switch mode {
        case .light: return .light
        case .dark: return .dark
        case .system:
            _ = AppearanceWatch.shared.revision   // a change of the system appearance redraws whatever asked
            let screen = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.screen }.first
            return screen?.traitCollection.userInterfaceStyle == .light ? .light : .dark
        }
    }

    static func appBackground(_ mode: ThemeMode) -> Color {
        Color(UIColor.systemBackground.resolvedColor(with: UITraitCollection(userInterfaceStyle: appearance(mode))))
    }

    init(values: SettingsValues) {
        switch values.bookTheme {
        case .app:
            let traits = UITraitCollection(userInterfaceStyle: Self.appearance(values.themeMode))
            (background, text, link) = (Color(UIColor.systemBackground.resolvedColor(with: traits)), Color(UIColor.label.resolvedColor(with: traits)), .accentColor)
        case .paper: (background, text, link) = (Color(argb: 0xFFFAF6EC), Color(argb: 0xFF2B2B2B), Color(argb: 0xFF1E6FB8))
        case .sepia: (background, text, link) = (Color(argb: 0xFFF1E4C8), Color(argb: 0xFF4A3B26), Color(argb: 0xFF8A5A1A))
        case .dark: (background, text, link) = (Color(argb: 0xFF1F2430), Color(argb: 0xFFDDE1EA), Color(argb: 0xFF8AB4F8))
        case .black: (background, text, link) = (.black, Color(argb: 0xFFC8C8C8), Color(argb: 0xFF8AB4F8))
        case .custom:
            (background, text, link) = (Color(argb: values.bookCustomBackground), Color(argb: values.bookCustomText), Color(argb: values.bookCustomLink))
        }
    }
}
