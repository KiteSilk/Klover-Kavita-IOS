import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var minimumShown = false
    @State private var splashGone = false
    @State private var settled = false

    private var loading: Bool { if case .loading = model.phase { true } else { false } }

    var body: some View {
        ZStack {
            Group {
                switch model.phase {
                case .loading: Color(.systemBackground).ignoresSafeArea()
                case .signedOut: LoginView()
                case .signedIn: MainTabs()
                }
            }
            // the app comes forward a touch as the cover lifts, so it feels like it is arriving, not being uncovered
            .scaleEffect(settled || reduceMotion ? 1 : 1.03)
            // the launch screen carries on as a cover over the app and then dissolves
            if !splashGone {
                Splash(open: !loading && minimumShown, reduceMotion: reduceMotion, began: {
                    withAnimation(.timingCurve(0.16, 1, 0.3, 1, duration: 0.6)) { settled = true }
                }, finished: { splashGone = true })
            }
        }
        .task {
            // one frame of the splash is always seen, so what the launch screen showed hands over cleanly
            try? await Task.sleep(for: .milliseconds(150))
            minimumShown = true
            // CI-only hook (not part of the translation PR): auto sign-in to the demo library for screenshots
            let args = ProcessInfo.processInfo.arguments
            if args.contains("-kloverDemo") {
                try? await Task.sleep(for: .seconds(1))
                try? await model.signIn(server: DemoLibrary.host, username: DemoLibrary.username, password: DemoLibrary.password)
                if let idx = args.firstIndex(of: "-kloverTab"), idx + 1 < args.count, let tab = AppTab(rawValue: args[idx + 1]) {
                    model.tab = tab
                }
            }
        }
    }
}

// What the launch screen shows (the app's green with the white clover: the same size, place and colour, to the pixel). When
// the app is ready the clover swells a little and eases out, the green dissolves just behind it, and the app settles in.
struct Splash: View {
    let open: Bool
    let reduceMotion: Bool
    let began: () -> Void
    let finished: () -> Void
    @State private var scale: CGFloat = 1
    @State private var markOpacity = 1.0
    @State private var coverOpacity = 1.0
    @State private var started = false

    private let size: CGFloat = 202

    var body: some View {
        ZStack {
            Color("LaunchBackground").opacity(coverOpacity)
            CloverShape().fill(.white).frame(width: size, height: size).scaleEffect(scale).opacity(markOpacity)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onChange(of: open, initial: true) { _, ready in if ready { dissolve() } }
    }

    private func dissolve() {
        guard !started else { return }
        started = true
        began()
        if reduceMotion {
            withAnimation(.easeOut(duration: 0.2)) { markOpacity = 0; coverOpacity = 0 }
        } else {
            // quick to start and a long, soft landing; the mark leaves a beat before the green does
            withAnimation(.timingCurve(0.16, 1, 0.3, 1, duration: 0.6)) { scale = 1.2 }
            withAnimation(.easeIn(duration: 0.28).delay(0.04)) { markOpacity = 0 }
            withAnimation(.easeInOut(duration: 0.42).delay(0.06)) { coverOpacity = 0 }
        }
        Task {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 220 : 520))
            finished()
        }
    }
}

struct MainTabs: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var settings

    @State private var bar = TabBarState()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var activeEvent: ActiveEvent? { settings.v.seasonalEvents ? SeasonalEvents.active(.now) : nil }

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.tab) {
            Tab("Home", systemImage: "house", value: AppTab.home) { HomeView() }
            Tab("Library", systemImage: "books.vertical", value: AppTab.library) { LibraryView() }
            Tab("Want to Read", systemImage: "bookmark", value: AppTab.wantToRead) { LibraryView(wantToRead: true) }
            Tab("Downloads", systemImage: "arrow.down.circle", value: AppTab.downloads) { DownloadsView() }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) { SettingsView() }
        }
        // a sidebar on iPad, the tab bar on iPhone
        .tabViewStyle(.sidebarAdaptable)
        .tabBarNeverMinimizes()
        .environment(bar)
        .background { HingeReader(fold: model.fold).frame(width: 0, height: 0) }
        .onChange(of: model.tab) { bar.reset() }
        .onChange(of: bar.shown) { _, shown in TabBarScale.apply(compact: shown, shrink: settings.v.tabBarShrink, reduceMotion: reduceMotion) }
        .onChange(of: settings.v.tabBarShrink) { TabBarScale.apply(compact: bar.shown, shrink: settings.v.tabBarShrink, reduceMotion: reduceMotion) }
        .onAppear {
            TabBarScale.onTouch = { bar.touched() }
            TabBarScale.install()
        }
        // opened plainly: a zoom transition brings its own swipe-to-dismiss, and a swipe back a page near the edge closed the reader
        .fullScreenCover(item: Bindable(model).reading) { target in
            ReaderScreen(target: target).id(target.chapterId)
        }
        // every tap of feedback follows the Haptic feedback switch in Settings
        .sensoryFeedback(trigger: model.tab) { _, _ in settings.v.haptics ? .selection : nil }
        .sensoryFeedback(trigger: model.revision) { _, _ in settings.v.haptics ? .success : nil }
        .sensoryFeedback(trigger: model.wantToRead.count) { _, _ in settings.v.haptics ? .impact(weight: .light) : nil }
        .overlay { BadgeCelebrationLayer() }
        // what is already earned is noted at the start, silently, so the first badge that is earned later is celebrated and not swallowed
        .task(id: model.services.storage.key) { model.services.badges.check() }
        .onChange(of: model.reading == nil) { _, closed in if closed { model.services.badges.check() } }
        .overlay { if let event = activeEvent, model.reading == nil { SeasonalDecor(event: event.event) } }
        .environment(\.activeEvent, activeEvent)
    }
}

