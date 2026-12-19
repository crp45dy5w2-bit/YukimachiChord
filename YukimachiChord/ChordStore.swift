import SwiftUI

/// いま見ているコードと、並べたメモ
final class ChordStore: ObservableObject {
    struct Memo: Codable, Identifiable, Equatable {
        var id = UUID()
        var chord: String
        var frets: [Int]
    }

    @Published private(set) var chord: Chord
    @Published private(set) var index = 0
    /// 打っている途中の文字。コードとして読めたら空のまま
    @Published private(set) var typing = ""
    @Published private(set) var memos: [Memo] = [] { didSet { save() } }
    @Published private(set) var selectedMemo: UUID?
    /// 鳴らすたびに増える（雪が舞う合図）
    @Published private(set) var strums = 0

    private static let memoKey = "memos", chordKey = "lastChord"
    private var typed = ""
    private var typedAt = Date.distantPast

    init() {
        let d = UserDefaults.standard
        chord = d.string(forKey: Self.chordKey).flatMap(Chord.init) ?? Chord("C")!
        if let data = d.data(forKey: Self.memoKey), let m = try? JSONDecoder().decode([Memo].self, from: data) {
            memos = m.filter { Chord($0.chord) != nil }
        }
    }

    var voicings: [Voicing] { VoicingBook.voicings(for: chord) }
    var voicing: Voicing { voicings[min(index, voicings.count - 1)] }

    // MARK: 選ぶ

    func show(_ c: Chord) {
        chord = c
        index = 0
        typing = ""
        selectedMemo = nil
        UserDefaults.standard.set(c.text, forKey: Self.chordKey)
    }

    func pick(_ c: Chord) { typed = ""; show(c) }

    func move(_ step: Int) {
        let n = voicings.count
        index = (index + step + n) % n
        selectedMemo = nil
    }

    func strum() {
        typedAt = .distantPast
        strums += 1
        Guitar.shared.strum(voicing)
    }

    // MARK: 打つ

    /// 使った文字なら true
    func type(_ s: String) -> Bool {
        // ひと息おいてから音の名前を打ったら、新しいコードのはじまり
        let fresh = Date().timeIntervalSince(typedAt) > 2 && "ABCDEFGabcdefg".contains(s)
        if !fresh && !typed.isEmpty && Chord.canBegin(typed + s) { typed += s }
        else if Chord.canBegin(s) { typed = s }
        else { return false }
        typedAt = Date()
        readTyped()
        return true
    }

    func deleteBackward() {
        guard !typed.isEmpty else { return }
        typed.removeLast()
        typedAt = Date()
        if typed.isEmpty { typing = "" } else { readTyped() }
    }

    private func readTyped() {
        if let c = Chord(typed) { show(c) }
        else { typing = typed.prefix(1).uppercased() + typed.dropFirst() }
    }

    // MARK: メモ

    func addMemo() {
        let m = Memo(chord: chord.text, frets: voicing.frets)
        // 選んでいるときは、そのすぐ次に入れる
        if let i = memos.firstIndex(where: { $0.id == selectedMemo }) { memos.insert(m, at: i + 1) } else { memos.append(m) }
        typedAt = .distantPast
    }

    func open(_ m: Memo) {
        guard let c = Chord(m.chord) else { return }
        pick(c)
        index = voicings.firstIndex { $0.frets == m.frets } ?? 0
        selectedMemo = m.id
    }

    /// メモの中で、次や前のコードへ
    func stepMemo(_ step: Int) {
        guard !memos.isEmpty else { return }
        guard let i = memos.firstIndex(where: { $0.id == selectedMemo }) else { return open(step > 0 ? memos[0] : memos[memos.count - 1]) }
        open(memos[(i + step + memos.count) % memos.count])
    }

    func remove(_ m: Memo) {
        memos.removeAll { $0.id == m.id }
        if selectedMemo == m.id { selectedMemo = nil }
    }

    func shift(_ m: Memo, _ step: Int) {
        guard let i = memos.firstIndex(of: m), memos.indices.contains(i + step) else { return }
        memos.swapAt(i, i + step)
    }

    func clearMemos() { memos = []; selectedMemo = nil }

    private func save() {
        if let d = try? JSONEncoder().encode(memos) { UserDefaults.standard.set(d, forKey: Self.memoKey) }
    }
}
