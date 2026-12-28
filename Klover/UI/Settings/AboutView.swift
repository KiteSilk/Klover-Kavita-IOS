import SwiftUI

struct AboutView: View {
    @Environment(AppModel.self) private var app
    @State private var report = false
    @State private var kavitaVersion = ""
    // CI-only hook (screenshots): not part of any PR diff
    @State private var ciScroll = ScrollPosition()

    var body: some View {
        let accuracy = overallProfile(app.services.accuracy.data.outcomes)
        List {
            Section {
                VStack(spacing: 8) {
                    AppIconMark(size: 96)
                    Text("Klover").font(.title.bold())
                    Text("A Kavita client for iPhone and iPad.").foregroundStyle(.secondary)
                    Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .listRowBackground(Color.clear)

            Section("Reading estimate") {
                if let accuracy {
                    LabeledContent("Accuracy") { Text("\(accuracy.0)%").foregroundStyle(.secondary) }
                } else {
                    LabeledContent("Accuracy") { Text("Still learning").foregroundStyle(.secondary) }
                }
                Text("How close the time-left estimate has been to how long chapters really took, from the ones you finished. It keeps learning as you read.")
                    .font(.footnote).foregroundStyle(.secondary)
            }

            Section("Your server") {
                LabeledContent("Address") { Text(app.session?.serverUrl ?? "—").lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary) }
                LabeledContent("Signed in as") { Text(app.session?.username ?? "—").foregroundStyle(.secondary) }
                LabeledContent("Kavita version") { Text(kavitaVersion.isEmpty ? String(localized: "Could not be asked") : kavitaVersion).foregroundStyle(.secondary) }
            }

            Section("This device") {
                LabeledContent("Device") { Text(UIDevice.current.model).foregroundStyle(.secondary) }
                LabeledContent("iOS") { Text(UIDevice.current.systemVersion).foregroundStyle(.secondary) }
                LabeledContent("Screen") {
                    let b = UIScreen.main.bounds, scale = UIScreen.main.scale
                    Text("\(Int(b.width * scale)) × \(Int(b.height * scale)) px").foregroundStyle(.secondary)
                }
            }

            Section("On this device") {
                LabeledContent("Downloads") { Text(ByteCountFormatter.string(fromByteCount: app.downloads.totalBytes, countStyle: .file)).foregroundStyle(.secondary) }
                    .id("ci-storage")
                LabeledContent("Image cache") { Text(ByteCountFormatter.string(fromByteCount: Int64(ImagePipeline.shared.diskUsage), countStyle: .file)).foregroundStyle(.secondary) }
            }

            Section {
                NavigationLink { PrivacyView() } label: { Label("Privacy", systemImage: "hand.raised") }
                Link(destination: URL(string: "https://www.kavitareader.com/")!) { Label("Kavita website", systemImage: "globe") }
                Link(destination: URL(string: "https://github.com/AnRomanianGuy/Klover-Kavita-IOS")!) { Label("Source code", systemImage: "chevron.left.forwardslash.chevron.right") }
            }

            Section {
                Text("Gathers what helps to find a bug: versions, your phone, your settings and the last failed requests. It is made on this phone when you ask, and the app never sends it.")
                    .font(.footnote).foregroundStyle(.secondary)
                Button { report = true } label: { Label("Make a report", systemImage: "exclamationmark.bubble") }
            } header: { Text("Report a problem") }

            Section("Built with") {
                credit("SwiftUI and UIKit", "Apple")
                credit("Core Text", "Apple · the EPUB pages")
                credit("PDFKit", "Apple · PDF pages")
                credit("AVFoundation and Natural Language", "Apple · read aloud")
                NavigationLink { LicenseText(title: "OpenDyslexic", file: "OpenDyslexic-OFL") } label: { credit("OpenDyslexic", "The reader font made for dyslexia · SIL Open Font License 1.1") }
            }

            Section {
                Text("Klover is an unofficial client and is not affiliated with Kavita. Made for people who like their books on a screen they can fold.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("Klover only talks to your Kavita server, and to MangaDex and AniList if you turn those features on. Nothing is sent anywhere else, and the app collects nothing about you.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("Klover was built with an AI coding assistant, Claude Code. The author decides what the app does, tests it and reviews every change.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text(verbatim: "© 2026 AnRomanianGuy")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .scrollPosition($ciScroll)
        .task {
            if ProcessInfo.processInfo.arguments.contains("-kloverAboutStorage") {
                try? await Task.sleep(for: .seconds(2))
                ciScroll.scrollTo(id: "ci-storage", anchor: .top)
            }
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $report) { DiagnosticsSheet() }
        .task {
            if let info: ServerInfoDto = try? await app.client.get("api/Server/server-info-slim") { kavitaVersion = info.kavitaVersion ?? "" }
        }
    }

    private func credit(_ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) { Text(title); Text(detail).font(.footnote).foregroundStyle(.secondary) }
    }
}

private struct LicenseText: View {
    let title: String
    let file: String
    var body: some View {
        ScrollView {
            Text((Bundle.main.url(forResource: file, withExtension: "txt")).flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "")
                .font(.footnote.monospaced()).padding()
        }
        .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
    }
}

// A diagnostic report on the phone, to read, copy and paste into an issue. Nothing is sent by the app.
struct DiagnosticsSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var includeServer = false
    @State private var text: String?
    @State private var copied = false

    private static let newIssue = URL(string: "https://github.com/AnRomanianGuy/Klover-Kavita-Android/issues/new?template=bug_report.md")!

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Read this before you share it. It can hold private details.", systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote).foregroundStyle(.orange)
                    Toggle("Include the server address", isOn: $includeServer)
                    if let text {
                        Text(text).font(.footnote.monospaced()).textSelection(.enabled)
                            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 12, style: .continuous))
                        HStack {
                            Button("Open an issue", systemImage: "arrow.up.right.square") { openURL(Self.newIssue) }
                            Spacer()
                            Button(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc") {
                                UIPasteboard.general.string = text
                                copied = true
                            }
                            .contentTransition(.symbolEffect(.replace))
                        }
                        .buttonStyle(.bordered)
                    } else {
                        HStack(spacing: 10) { ProgressView(); Text("Gathering the details…").foregroundStyle(.secondary) }
                            .frame(maxWidth: .infinity, minHeight: 160)
                    }
                }
                .padding(16)
                .animation(.smooth, value: text == nil)
            }
            .navigationTitle("Report a problem").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { if let text { ShareLink(item: text) } }
                ToolbarItem(placement: .confirmationAction) { ConfirmButton { dismiss() } }
            }
            .task(id: includeServer) {
                copied = false
                text = await DiagnosticsCollector.collect(app, includeServer: includeServer)
            }
        }
        .presentationDetents([.large])
        .presentationBackground(Color(.systemGroupedBackground))
    }
}
