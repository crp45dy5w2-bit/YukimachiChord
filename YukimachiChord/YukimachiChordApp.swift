import SwiftUI

@main
struct YukimachiChordApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("Yukimachi Chord", id: "main") {
            ChordScreen().frame(minWidth: 370, minHeight: 680)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 380, height: 720)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

struct ChordScreen: View {
    @StateObject private var store = ChordStore()
    @AppStorage("night") private var night = false
    @AppStorage(Guitar.mutedKey) private var muted = false
    @State private var askingClear = false

    private var p: Palette { Palette(night: night) }

    var body: some View {
        ZStack {
            sky
            CityscapeView(night: night, level: 0.4)
            SnowView(strums: store.strums, night: night)

            VStack(spacing: 0) {
                title
                diagram.padding(.top, 6)
                roots.padding(.top, 12)
                Rectangle().fill(p.divider).frame(height: 1).padding(.vertical, 13)
                qualities
                memo.padding(.top, 14)
            }
            .frame(maxWidth: 460)
            .padding(.horizontal, 18)
            .padding(.top, 34)
            .padding(.bottom, 60)
            .frame(maxHeight: .infinity, alignment: .top)

            VStack {
                Spacer()
                HStack(spacing: 8) {
                    Spacer()
                    RoundButton(symbol: muted ? "speaker.slash" : "speaker.wave.2", help: muted ? "音を出す" : "音を消す") {
                        muted.toggle()
                        if muted { Guitar.shared.stop() }
                    }
                    RoundButton(symbol: night ? "moon.stars" : "sun.max", help: night ? "昼にする" : "夜にする") { night.toggle() }
                }
                .padding(16)
            }
        }
        .ignoresSafeArea()
        .environment(\.night, night)
        .preferredColorScheme(night ? .dark : .light)
        .background(WindowSetup(onKey: handle))
    }

    private var sky: some View {
        LinearGradient(colors: night ? [Palette.nightSkyTop, Palette.nightSkyBottom] : [.white, Color(red: 0.89, green: 0.92, blue: 0.97)],
                       startPoint: .top, endPoint: .bottom)
    }

    // MARK: 名前と図

    private var title: some View {
        VStack(spacing: 2) {
            Text(store.typing.isEmpty ? store.chord.name : store.typing + "…")
                .font(.system(size: 46, weight: .semibold, design: .rounded))
                .foregroundStyle(store.typing.isEmpty ? p.iconStrong : p.iconWeak)
                .lineLimit(1).minimumScaleFactor(0.5)
                .frame(height: 54)
            Text(store.chord.notes.map(\.name).joined(separator: "  "))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(p.icon)
                .opacity(store.typing.isEmpty ? 1 : 0.4)
        }
    }

    private var diagram: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                arrow("chevron.left", "前の押さえ方") { store.move(-1) }
                Button { store.strum() } label: {
                    FretboardView(voicing: store.voicing, chord: store.chord)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .focusable(false)
                .help("押すと鳴る（スペースキーでも）")
                .frame(width: 236, height: 236)
                .opacity(store.typing.isEmpty ? 1 : 0.35)
                arrow("chevron.right", "次の押さえ方") { store.move(1) }
            }
            HStack(spacing: 6) {
                ForEach(store.voicings.indices, id: \.self) { i in
                    Circle().fill(p.icon.opacity(i == store.index ? 0.9 : 0.28)).frame(width: 6, height: 6)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("押さえ方 \(store.index + 1) / \(store.voicings.count)")
        }
    }

    private func arrow(_ symbol: String, _ help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 18, weight: .medium)).foregroundStyle(p.icon)
                .frame(width: 34, height: 80).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusable(false).help(help).accessibilityLabel(help)
    }

    // MARK: ボタンで選ぶ

    private var roots: some View {
        HStack(spacing: 5) {
            ForEach(0..<7, id: \.self) { l in
                KeyButton(label: Note.letters[l], size: 16, height: 32, selected: store.chord.root.letter == l) {
                    store.pick(Chord(root: Note(letter: l, accidental: 0), quality: Quality.named("")))
                }
            }
            accidental("♭", -1)
            accidental("♯", 1)
        }
    }

    private func accidental(_ label: String, _ value: Int) -> some View {
        let root = store.chord.root
        return KeyButton(label: label, size: 16, height: 32, selected: root.accidental == value) {
            store.pick(Chord(root: Note(letter: root.letter, accidental: root.accidental == value ? 0 : value), quality: store.chord.quality))
        }
    }

    private var qualities: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 5) {
            ForEach(Quality.all, id: \.id) { q in
                KeyButton(label: q.id.isEmpty ? "メジャー" : q.label, size: q.label.count > 4 || q.id.isEmpty ? 10 : 12, height: 25,
                          selected: store.chord.quality == q) {
                    store.pick(Chord(root: store.chord.root, quality: q))
                }
            }
        }
    }

    // MARK: メモ

    private var memo: some View {
        HStack(alignment: .top, spacing: 8) {
            Button { store.addMemo() } label: {
                Image(systemName: "plus").font(.system(size: 13, weight: .semibold)).foregroundStyle(p.icon)
                    .frame(width: 30, height: 30)
                    .background(p.panel, in: Circle()).overlay(Circle().stroke(p.panelStroke)).contentShape(Circle())
            }
            .buttonStyle(.plain).focusable(false).help("いまのコードをメモに並べる（return キー）").accessibilityLabel("メモに並べる")

            if store.memos.isEmpty {
                Text("＋ で、コードをここに並べられます")
                    .font(.system(size: 12)).foregroundStyle(p.icon)
                    .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
            } else {
                ScrollView(.vertical) {
                    Flow(spacing: 6) {
                        ForEach(store.memos) { m in chip(m) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(1)
                }
                .scrollBounceBehavior(.basedOnSize)
                Button { askingClear = true } label: {
                    Image(systemName: "trash").font(.system(size: 12)).foregroundStyle(p.iconWeak)
                        .frame(width: 24, height: 30).contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusable(false).help("メモを全部消す").accessibilityLabel("メモを全部消す")
                .confirmationDialog("並べたコードを全部消しますか？", isPresented: $askingClear) {
                    Button("全部消す", role: .destructive) { store.clearMemos() }
                    Button("やめる", role: .cancel) {}
                }
            }
        }
    }

    private func chip(_ m: ChordStore.Memo) -> some View {
        let on = store.selectedMemo == m.id
        return Button { store.open(m); store.strum() } label: {
            Text(Chord(m.chord)?.name ?? m.chord)
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(p.iconStrong)
                .padding(.horizontal, 11).frame(height: 28)
                .background(p.panel, in: Capsule())
                .background(on ? p.selectedFill : .clear, in: Capsule())
                .overlay(Capsule().stroke(on ? p.icon : p.panelStroke, lineWidth: on ? 1.5 : 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain).focusable(false)
        .help("右クリックで、動かす・消す")
        .contextMenu {
            Button("左へ動かす") { store.shift(m, -1) }
            Button("右へ動かす") { store.shift(m, 1) }
            Divider()
            Button("消す", role: .destructive) { store.remove(m) }
        }
    }

    // MARK: キーボード

    /// 使ったキーなら true
    private func handle(_ e: NSEvent) -> Bool {
        switch e.keyCode {
        case 123: store.move(-1)
        case 124: store.move(1)
        case 125: store.stepMemo(1)
        case 126: store.stepMemo(-1)
        case 49: if !e.isARepeat { store.strum() }
        case 36, 76: if !e.isARepeat { store.addMemo() }
        case 51: store.deleteBackward()
        default: return e.characters.map { $0.count == 1 && store.type($0) } ?? false
        }
        return true
    }
}

// MARK: - 部品

struct KeyButton: View {
    let label: String
    let size: CGFloat
    let height: CGFloat
    let selected: Bool
    let action: () -> Void
    @Environment(\.night) private var night

    var body: some View {
        let p = Palette(night: night)
        Button(action: action) {
            Text(label)
                .font(.system(size: size, weight: selected ? .bold : .medium))
                .foregroundStyle(selected ? (night ? Color(red: 0.08, green: 0.10, blue: 0.18) : .white) : p.iconStrong)
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity).frame(height: height)
                .background(selected ? (night ? Color(red: 0.78, green: 0.85, blue: 1) : Color(red: 0.40, green: 0.50, blue: 0.66)) : p.panel,
                            in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.panelStroke))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// 左から並べて、入りきらなければ次の行へ
struct Flow: Layout {
    var spacing: CGFloat

    private func place(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], size: CGSize) {
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, points: [CGPoint] = []
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > width { x = 0; y += row + spacing; row = 0 }
            points.append(CGPoint(x: x, y: y))
            x += s.width + spacing
            row = max(row, s.height)
        }
        return (points, CGSize(width: width, height: y + row))
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        place(proposal.width ?? 300, subviews).size
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (v, q) in zip(subviews, place(bounds.width, subviews).points) {
            v.place(at: CGPoint(x: bounds.minX + q.x, y: bounds.minY + q.y), proposal: .unspecified)
        }
    }
}

struct RoundButton: View {
    let symbol: String
    let help: String
    var weak = false
    let action: () -> Void
    @Environment(\.night) private var night

    var body: some View {
        let p = Palette(night: night)
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(p.icon.opacity(weak ? 0.45 : 1))
                .frame(width: 28, height: 28)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .help(help)
        .accessibilityLabel(help)
        .padding(4)
        .background(p.panel, in: Circle())
        .overlay(Circle().stroke(p.panelStroke))
    }
}

/// 窓の見た目を整えて、打ったキーを受けとる。
/// 文字の欄を使わないので、日本語入力のままでも「Am7」と打てる。
struct WindowSetup: NSViewRepresentable {
    let onKey: (NSEvent) -> Bool

    func makeNSView(context: Context) -> WindowHook { WindowHook() }
    func updateNSView(_ view: WindowHook, context: Context) { view.onKey = onKey }

    final class WindowHook: NSView {
        var onKey: ((NSEvent) -> Bool)?
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            guard let window else { return }
            window.backgroundColor = .white
            window.titlebarAppearsTransparent = true
            window.isMovableByWindowBackground = true
            window.collectionBehavior.insert(.fullScreenPrimary)
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
                guard let self, let window = self.window, e.window === window, window.attachedSheet == nil,
                      e.modifierFlags.intersection([.command, .control, .option]).isEmpty,
                      self.onKey?(e) == true else { return e }
                return nil
            }
        }
    }
}
