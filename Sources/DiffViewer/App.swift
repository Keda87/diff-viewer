import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}

@main
struct DiffViewerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    var body: some Scene {
        WindowGroup("Diff Viewer") { ContentView().preferredColorScheme(.light) }
            .defaultSize(width: 1100, height: 800)
    }
}

/// Plain-text NSTextView: no smart quotes/dashes/autocorrect, so pasted text stays byte-exact.
struct PlainTextEditor: NSViewRepresentable {
    @Binding var text: String

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        let tv = scroll.documentView as! NSTextView
        tv.delegate = context.coordinator
        tv.isRichText = false
        tv.allowsUndo = true
        tv.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        tv.textContainerInset = NSSize(width: 4, height: 6)
        tv.isAutomaticQuoteSubstitutionEnabled = false
        tv.isAutomaticDashSubstitutionEnabled = false
        tv.isAutomaticTextReplacementEnabled = false
        tv.isAutomaticSpellingCorrectionEnabled = false
        tv.isAutomaticTextCompletionEnabled = false
        tv.isAutomaticLinkDetectionEnabled = false
        tv.isAutomaticDataDetectionEnabled = false
        tv.isContinuousSpellCheckingEnabled = false
        tv.string = text
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        let tv = scroll.documentView as! NSTextView
        if tv.string != text { tv.string = text }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: PlainTextEditor
        init(_ parent: PlainTextEditor) { self.parent = parent }
        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView else { return }
            parent.text = tv.string
        }
    }
}

struct ContentView: View {
    @State private var a = ""
    @State private var b = ""
    @State private var mode = Mode.word
    @State private var rows: [Row] = []
    @State private var stats = ""
    @State private var gutter: CGFloat = 36

    func compare() {
        let r = buildRows(a, b, mode)
        rows = r.rows
        let maxNum = r.rows.reduce(0) { max($0, $1.ln ?? 0, $1.rn ?? 0) }
        gutter = CGFloat(max(2, String(maxNum).count)) * 9 + 16
        stats = r.changed > 0 ? "\(r.changed) baris beda" : "Identik ✓"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 16) {
                editor("Text A (asli)", $a)
                editor("Text B (baru)", $b)
            }.frame(height: 180)
            HStack(spacing: 12) {
                Button("Bandingkan", action: compare).keyboardShortcut(.return, modifiers: .command)
                Button("Tukar A/B") {
                    swap(&a, &b)
                    compare()
                }
                Picker("Highlight dalam baris", selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue) }
                }.pickerStyle(.segmented).frame(maxWidth: 320)
                    .onChange(of: mode) { _ in compare() }
                Text(stats)
            }
            ScrollView([.vertical]) {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(rows) { RowView(row: $0, gutter: gutter) }
                }
            }
            .background(Color(nsColor: .textBackgroundColor))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(.quaternary))
        }.padding(16)
    }

    func editor(_ title: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading) {
            Text(title).font(.headline)
            PlainTextEditor(text: text)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.quaternary))
        }
    }
}

struct RowView: View {
    let row: Row
    let gutter: CGFloat

    func side(_ n: Int?, _ t: AttributedString?, _ tint: Color) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text(n.map(String.init) ?? "")
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)
                .frame(width: gutter, alignment: .trailing)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(Color.gray.opacity(0.07))
            Text(t ?? AttributedString(" "))
                .textSelection(.enabled)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(t == nil ? Color.gray.opacity(0.15) : (row.changed ? tint : .clear))
        }
        .frame(maxWidth: .infinity)
    }

    var body: some View {
        // fixedSize(vertical) makes the row as tall as its taller side; both sides then fill it.
        HStack(spacing: 0) {
            side(row.ln, row.left, .red.opacity(0.10))
            Rectangle().fill(.quaternary).frame(width: 4)
            side(row.rn, row.right, .green.opacity(0.10))
        }
        .fixedSize(horizontal: false, vertical: true)
        .font(.system(size: 13, design: .monospaced))
    }
}
