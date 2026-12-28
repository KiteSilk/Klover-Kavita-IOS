import SwiftUI

// Three tabs, as on Android: Account, Appearance and Reader, each a grouped list.
struct SettingsView: View {
    enum Page: String, CaseIterable, Identifiable {
        case account = "Account", appearance = "Appearance", reader = "Reader"
        var id: String { rawValue }
    }

    @State private var page = Page.account
    // CI-only hooks (screenshots): not part of any PR diff
    @State private var ciScroll = ScrollPosition()
    @State private var ciAbout = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            Form {
                Section {
                    Picker("Settings", selection: $page) {
                        ForEach(Page.allCases) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                switch page {
                case .account: AccountSettings()
                case .appearance: AppearanceSettings()
                case .reader: ReaderSettings()
                }
            }
            .tabBarScroll()
            .scrollPosition($ciScroll)
            .navigationDestination(isPresented: $ciAbout) { AboutView() }
            .task {
                let args = ProcessInfo.processInfo.arguments
                if let idx = args.firstIndex(of: "-kloverSettings"), idx + 1 < args.count,
                   let p = Page(rawValue: args[idx + 1]) { page = p }
                if args.contains("-kloverCovers") {
                    page = .appearance
                    try? await Task.sleep(for: .seconds(2))
                    ciScroll.scrollTo(id: "ci-covers", anchor: .top)
                    proxy.scrollTo("ci-covers", anchor: .top)
                    try? await Task.sleep(for: .seconds(2))
                    proxy.scrollTo("ci-covers", anchor: .top)
                }
                if args.contains("-kloverHome") {
                    page = .appearance
                    try? await Task.sleep(for: .seconds(2))
                    proxy.scrollTo("ci-home", anchor: .top)
                    try? await Task.sleep(for: .seconds(2))
                    proxy.scrollTo("ci-home", anchor: .top)
                }
                if args.contains("-kloverReaderMid") {
                    page = .reader
                    try? await Task.sleep(for: .seconds(2))
                    proxy.scrollTo("ci-pagecolor", anchor: .top)
                    try? await Task.sleep(for: .seconds(2))
                    proxy.scrollTo("ci-pagecolor", anchor: .top)
                }
                if args.contains("-kloverAbout") {
                    try? await Task.sleep(for: .seconds(1))
                    ciAbout = true
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { AboutView() } label: { Label("About", systemImage: "info.circle") }
                }
            }
            }
        }
    }
}

// A symbol on a coloured rounded square, the way the Settings app draws its rows.
struct SettingsLabel: View {
    let title: LocalizedStringKey
    let symbol: String
    var color: Color = .accentColor

    var body: some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 29, height: 29)
                .background(color.gradient, in: .rect(cornerRadius: 7, style: .continuous))
        }
    }
}
