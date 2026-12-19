import Foundation

// MARK: - 音の名前

struct Note: Hashable {
    /// C D E F G A B のどれか（0...6）
    let letter: Int
    /// シャープの数（フラットは負）
    let accidental: Int

    static let letters = ["C", "D", "E", "F", "G", "A", "B"]
    static let naturals = [0, 2, 4, 5, 7, 9, 11]

    /// C を 0 とした音の高さ（0...11）
    var pitch: Int { ((Self.naturals[letter] + accidental) % 12 + 12) % 12 }
    var name: String {
        Self.letters[letter] + String(repeating: accidental >= 0 ? "♯" : "♭", count: abs(accidental))
    }

    /// ルートから数えた音。「何度か」で文字を決めるので、E♭ と D♯ を正しく書き分けられる。
    func adding(_ t: Tone) -> Note {
        let l = (letter + t.degree - 1) % 7
        var a = (pitch + t.semitones - Self.naturals[l]) % 12
        if a > 6 { a -= 12 }
        if a < -6 { a += 12 }
        return Note(letter: l, accidental: a)
    }
}

/// コードを作る音。ルートから半音いくつ分か、何度か。
struct Tone: Hashable {
    let semitones: Int
    let degree: Int
    /// 押さえきれないときに省いてよい音
    var optional = false
}

// MARK: - コードの種類

struct Quality: Hashable {
    let id: String
    /// 画面に出す書き方
    let label: String
    /// 打つときの書き方（最初のものが基本）
    let spellings: [String]
    let tones: [Tone]

    private static let r = Tone(semitones: 0, degree: 1)
    private static let M3 = Tone(semitones: 4, degree: 3), m3 = Tone(semitones: 3, degree: 3)
    private static let p5 = Tone(semitones: 7, degree: 5), o5 = Tone(semitones: 7, degree: 5, optional: true)
    private static let b5 = Tone(semitones: 6, degree: 5), s5 = Tone(semitones: 8, degree: 5)
    private static let six = Tone(semitones: 9, degree: 6), b7 = Tone(semitones: 10, degree: 7), M7 = Tone(semitones: 11, degree: 7)
    private static let two = Tone(semitones: 2, degree: 2), four = Tone(semitones: 5, degree: 4)

    static let all: [Quality] = [
        .init(id: "", label: "", spellings: ["", "M", "maj"], tones: [r, M3, p5]),
        .init(id: "m", label: "m", spellings: ["m", "min"], tones: [r, m3, p5]),
        .init(id: "7", label: "7", spellings: ["7"], tones: [r, M3, o5, b7]),
        .init(id: "M7", label: "M7", spellings: ["M7", "maj7"], tones: [r, M3, o5, M7]),
        .init(id: "m7", label: "m7", spellings: ["m7", "min7"], tones: [r, m3, o5, b7]),
        .init(id: "mM7", label: "mM7", spellings: ["mM7", "mmaj7"], tones: [r, m3, o5, M7]),
        .init(id: "6", label: "6", spellings: ["6"], tones: [r, M3, o5, six]),
        .init(id: "m6", label: "m6", spellings: ["m6"], tones: [r, m3, o5, six]),
        .init(id: "sus4", label: "sus4", spellings: ["sus4", "sus"], tones: [r, four, p5]),
        .init(id: "sus2", label: "sus2", spellings: ["sus2"], tones: [r, two, p5]),
        .init(id: "7sus4", label: "7sus4", spellings: ["7sus4", "7sus"], tones: [r, four, o5, b7]),
        .init(id: "add9", label: "add9", spellings: ["add9"], tones: [r, two, M3, o5]),
        .init(id: "madd9", label: "madd9", spellings: ["madd9"], tones: [r, two, m3, o5]),
        .init(id: "9", label: "9", spellings: ["9"], tones: [r, two, M3, o5, b7]),
        .init(id: "M9", label: "M9", spellings: ["M9", "maj9"], tones: [r, two, M3, o5, M7]),
        .init(id: "m9", label: "m9", spellings: ["m9"], tones: [r, two, m3, o5, b7]),
        .init(id: "69", label: "6(9)", spellings: ["69"], tones: [r, two, M3, o5, six]),
        .init(id: "13", label: "13", spellings: ["13"],
              tones: [r, Tone(semitones: 2, degree: 2, optional: true), M3, o5, six, b7]),
        .init(id: "7b9", label: "7(♭9)", spellings: ["7b9", "7-9"], tones: [r, Tone(semitones: 1, degree: 2), M3, o5, b7]),
        .init(id: "7#9", label: "7(♯9)", spellings: ["7#9", "7+9"], tones: [r, Tone(semitones: 3, degree: 2), M3, o5, b7]),
        .init(id: "dim", label: "dim", spellings: ["dim"], tones: [r, m3, b5]),
        .init(id: "dim7", label: "dim7", spellings: ["dim7"], tones: [r, m3, b5, Tone(semitones: 9, degree: 7)]),
        .init(id: "m7b5", label: "m7(♭5)", spellings: ["m7b5", "m7-5"], tones: [r, m3, b5, b7]),
        .init(id: "aug", label: "aug", spellings: ["aug", "+"], tones: [r, M3, s5]),
        .init(id: "5", label: "5", spellings: ["5"], tones: [r, p5]),
    ]
    static func named(_ id: String) -> Quality { all.first { $0.id == id } ?? all[0] }
}

struct Chord: Hashable {
    var root: Note
    var quality: Quality
    /// 「C/G」の G。ふつうのコードなら nil
    var bass: Note?

    var name: String { root.name + quality.label + (bass.map { "/" + $0.name } ?? "") }
    /// 打ちこむときの書き方（保存にも使う）
    var text: String {
        func t(_ n: Note) -> String { n.name.replacingOccurrences(of: "♯", with: "#").replacingOccurrences(of: "♭", with: "b") }
        return t(root) + quality.spellings[0] + (bass.map { "/" + t($0) } ?? "")
    }
    var notes: [Note] { quality.tones.map { root.adding($0) } }
    /// その高さの音を、このコードの中での名前で呼ぶ
    func noteName(pitch: Int) -> String {
        (notes.first { $0.pitch == pitch } ?? (bass?.pitch == pitch ? bass : nil))?.name ?? "?"
    }

    // MARK: 文字から

    init(root: Note, quality: Quality, bass: Note? = nil) {
        self.root = root; self.quality = quality; self.bass = bass
    }

    init?(_ text: String) {
        guard let (root, rest) = Self.takeNote(Substring(text)) else { return nil }
        var body = rest
        var bass: Note?
        if let slash = rest.firstIndex(of: "/") {
            guard let (b, left) = Self.takeNote(rest[rest.index(after: slash)...]), left.isEmpty else { return nil }
            bass = b.pitch == root.pitch ? nil : b
            body = rest[..<slash]
        }
        guard let q = Quality.all.first(where: { $0.spellings.contains(String(body)) }) else { return nil }
        self.init(root: root, quality: q, bass: bass)
    }

    private static func takeNote(_ s: Substring) -> (Note, Substring)? {
        guard let c = s.first, let l = Note.letters.firstIndex(of: String(c).uppercased()) else { return nil }
        let rest = s.dropFirst()
        if rest.first == "#" { return (Note(letter: l, accidental: 1), rest.dropFirst()) }
        if rest.first == "b" { return (Note(letter: l, accidental: -1), rest.dropFirst()) }
        return (Note(letter: l, accidental: 0), rest)
    }

    /// 打っている途中の文字として、ありえるか（「Cad」は Cadd9 の途中なので true）
    static func canBegin(_ text: String) -> Bool {
        guard let (_, rest) = takeNote(Substring(text)) else { return false }
        if let slash = rest.firstIndex(of: "/") {
            let after = rest[rest.index(after: slash)...]
            guard Quality.all.contains(where: { $0.spellings.contains(String(rest[..<slash])) }) else { return false }
            return after.isEmpty || takeNote(after)?.1.isEmpty == true
        }
        return Quality.all.contains { $0.spellings.contains { $0.hasPrefix(rest) } }
    }
}

// MARK: - 押さえ方

struct Voicing: Hashable {
    /// 6弦（太い）から1弦（細い）の順。-1 は鳴らさない、0 は開放弦
    let frets: [Int]
    /// 押さえる指（1 = 人さし指 … 4 = 小指、0 = 押さえない）
    let fingers: [Int]

    /// 標準のチューニング（6弦から E A D G B E）
    static let tuning = [40, 45, 50, 55, 59, 64]

    /// 鳴る音（MIDI の番号）。鳴らさない弦は nil
    var pitches: [Int?] { zip(Self.tuning, frets).map { $1 < 0 ? nil : $0 + $1 } }
    var pressed: [Int] { frets.filter { $0 > 0 } }
    var lowestFret: Int { pressed.min() ?? 0 }
    var highestFret: Int { pressed.max() ?? 0 }

    /// ひとつの指で複数の弦を押さえているところ
    var barres: [(finger: Int, fret: Int, from: Int, to: Int)] {
        (1...4).compactMap { f in
            let s = fingers.indices.filter { fingers[$0] == f }
            guard let a = s.first, let b = s.last, a != b else { return nil }
            return (f, frets[a], a, b)
        }
    }

    /// 指が足りて押さえられる形だけを作る
    init?(_ frets: [Int]) {
        guard let fingers = Self.assignFingers(frets) else { return nil }
        self.frets = frets
        self.fingers = fingers
    }

    private static func assignFingers(_ frets: [Int]) -> [Int]? {
        let pressed = frets.indices.filter { frets[$0] > 0 }
        var out = [Int](repeating: 0, count: 6)
        guard let low = pressed.map({ frets[$0] }).min(), let high = pressed.map({ frets[$0] }).max() else { return out }
        guard high - low <= 4 else { return nil }

        // 人さし指で何本かまとめて押さえる（セーハ）か
        let lows = pressed.filter { frets[$0] == low }
        let a = lows.first!, b = lows.last!
        let clear = !(a...b).contains { frets[$0] == 0 }   // あいだに開放弦があると、押さえられない
        let hasOpen = frets.contains(0)
        let neighbors = b - a + 1 == lows.count
        var barre = lows.count >= 2 && clear && (!hasOpen || pressed.count > 4 || (neighbors && low == 1))
        // 3本以下で押さえられる小さな形なら、ふつうに1本ずつ
        if barre && !hasOpen && pressed.count <= 4 && !neighbors && frets[a...b].contains(-1) { barre = false }

        var finger = 1
        var rest = pressed
        if barre {
            lows.forEach { out[$0] = 1 }
            rest = pressed.filter { frets[$0] != low }
            finger = 2
        } else if pressed.count == 2, hasOpen, lows.count == 2, low == 2 {
            finger = 2   // Em のような形は、中指と薬指で
        }
        rest.sort { (frets[$0], $0) < (frets[$1], $1) }

        // 指が足りないときは、いちばん高いフレットの隣りあう弦を、ひとつの指でまとめる
        if rest.count > 5 - finger {
            // （C9 の x32333 のように、離れた弦は別の指で押さえる）
            var tops: [Int] = []
            for s in rest.filter({ frets[$0] == high }).reversed() where tops.isEmpty || tops.last! == s + 1 { tops.append(s) }
            guard tops.count >= 2, rest.count - tops.count + 1 <= 5 - finger else { return nil }
            for s in rest where !tops.contains(s) { out[s] = finger; finger += 1 }
            let f = min(4, max(finger, 3))
            tops.forEach { out[$0] = f }
            return out
        }
        for s in rest { out[s] = finger; finger += 1 }
        return out
    }
}

// MARK: - 押さえ方をさがす

enum VoicingBook {
    private static var cache: [Chord: [Voicing]] = [:]

    /// よく使う順
    static func voicings(for chord: Chord) -> [Voicing] {
        if let c = cache[chord] { return c }
        let v = build(chord)
        cache[chord] = v
        return v
    }

    /// 音が正しいか：コードの音だけでできていて、省けない音が全部あり、いちばん低い音がルート（か指定のベース）
    static func isCorrect(_ v: Voicing, _ chord: Chord) -> Bool {
        let sounding = v.pitches.compactMap { $0 }
        guard let lowest = sounding.min() else { return false }
        let bass = (chord.bass ?? chord.root).pitch
        guard lowest % 12 == bass else { return false }
        let have = Set(sounding.map { $0 % 12 })
        let root = chord.root.pitch
        let allowed = Set(chord.quality.tones.map { (root + $0.semitones) % 12 }).union([bass])
        let required = Set(chord.quality.tones.filter { !$0.optional }.map { (root + $0.semitones) % 12 })
        return have.isSubset(of: allowed) && required.isSubset(of: have)
    }

    private static func build(_ chord: Chord) -> [Voicing] {
        var out: [Voicing] = []
        func add(_ v: Voicing) {
            guard isCorrect(v, chord) else { return }
            // ほとんど同じ形（鳴らさない弦がちがうだけ）は、はぶく
            let same = out.contains { o in zip(o.frets, v.frets).allSatisfy { $0 == $1 || $0 < 0 || $1 < 0 } }
            if !same { out.append(v) }
        }
        // 1. だれもが最初におぼえる形
        for s in openShapes[chord.text] ?? [] { if let v = parse(s) { add(v) } }
        // 2. ずらして使える定番の形。低いところから
        if chord.bass == nil {
            var moved: [(cost: Int, voicing: Voicing)] = []
            for (shape, string, penalty) in movable[chord.quality.id] ?? [] {
                let open = Voicing.tuning[string]
                let first = ((chord.root.pitch - open) % 12 + 12) % 12
                for r in [first, first + 12] {
                    let frets = shape.map { $0 == X ? -1 : $0 + r }
                    guard zip(shape, frets).allSatisfy({ $0 == X || $1 >= 0 }), frets.max()! <= 15, let v = Voicing(frets) else { continue }
                    moved.append((r + penalty, v))
                }
            }
            moved.sort { $0.cost < $1.cost }
            moved.forEach { add($0.voicing) }
        }
        // 3. 足りなければ、押さえられる形を全部ためしてさがす
        if out.count < 4 && chord.quality.id != "5" || out.isEmpty {
            for v in search(chord) where out.count < 4 { add(v) }
        }
        return Array(out.prefix(7))
    }

    private static func parse(_ s: String) -> Voicing? {
        Voicing(s.map { $0 == "x" ? -1 : Int(String($0))! })
    }

    private static func search(_ chord: Chord) -> [Voicing] {
        let root = chord.root.pitch, bass = (chord.bass ?? chord.root).pitch
        let allowed = Set(chord.quality.tones.map { (root + $0.semitones) % 12 }).union([bass])
        var found: [Voicing: Double] = [:]

        for p in 1...10 {
            let choices: [[Int]] = Voicing.tuning.map { open in
                var c = [-1]
                if p <= 4 && allowed.contains(open % 12) { c.append(0) }
                for f in p...(p + 3) where allowed.contains((open + f) % 12) { c.append(f) }
                return c
            }
            var frets = [Int](repeating: -1, count: 6)
            func go(_ s: Int, _ started: Bool, _ inner: Int) {
                if s == 6 {
                    let sounding = frets.filter { $0 >= 0 }.count
                    guard sounding >= 4, let v = Voicing(frets), isCorrect(v, chord) else { return }
                    let tail = frets.reversed().prefix { $0 < 0 }.count
                    let innerMutes = inner - tail
                    guard innerMutes <= 1, tail <= 1 else { return }
                    let used = Set(v.fingers.filter { $0 > 0 }).count
                    var cost = Double(v.lowestFret) + Double(used) * 0.6 + Double(v.highestFret - v.lowestFret) * 0.8
                    cost += Double(innerMutes) * 2.5 + Double(tail) * 1.5 - Double(sounding) * 0.5
                    cost += Double(v.barres.count) * 0.8
                    // 高いところで開放弦をまぜるのは、あとまわし
                    if frets.contains(0) && v.highestFret > 4 { cost += 3 }
                    found[v] = min(found[v] ?? .infinity, cost)
                    return
                }
                for f in choices[s] {
                    if !started && f >= 0 && (Voicing.tuning[s] + f) % 12 != bass { continue }
                    frets[s] = f
                    go(s + 1, started || f >= 0, inner + (started && f < 0 ? 1 : 0))
                }
                frets[s] = -1
            }
            go(0, false, 0)
        }
        return found.sorted { ($0.value, $0.key.frets.description) < ($1.value, $1.key.frets.description) }.map(\.key)
    }

    // MARK: 定番の形

    private static let X = -99
    /// （6弦から1弦の形、ルートのある弦、あとまわしの度合い）
    private static let movable: [String: [([Int], Int, Int)]] = [
        "": [([0, 2, 2, 1, 0, 0], 0, 0), ([X, 0, 2, 2, 2, 0], 1, 0), ([X, X, 0, 2, 3, 2], 2, 6)],
        "m": [([0, 2, 2, 0, 0, 0], 0, 0), ([X, 0, 2, 2, 1, 0], 1, 0), ([X, X, 0, 2, 3, 1], 2, 6)],
        "7": [([0, 2, 0, 1, 0, 0], 0, 0), ([X, 0, 2, 0, 2, 0], 1, 0), ([X, X, 0, 2, 1, 2], 2, 6)],
        "m7": [([0, 2, 0, 0, 0, 0], 0, 0), ([X, 0, 2, 0, 1, 0], 1, 0), ([X, X, 0, 2, 1, 1], 2, 6)],
        "M7": [([0, X, 1, 1, 0, X], 0, 1), ([X, 0, 2, 1, 2, 0], 1, 0), ([X, X, 0, 2, 2, 2], 2, 5)],
        "mM7": [([0, 2, 1, 0, 0, 0], 0, 0), ([X, 0, 2, 1, 1, 0], 1, 0), ([X, X, 0, 2, 2, 1], 2, 6)],
        "6": [([0, X, -1, 1, 0, X], 0, 1), ([X, 0, 2, 2, 2, 2], 1, 0), ([X, X, 0, 2, 0, 2], 2, 6)],
        "m6": [([0, X, -1, 0, 0, X], 0, 0), ([X, 0, X, -1, 1, 0], 1, 1), ([X, X, 0, 2, 0, 1], 2, 6)],
        "sus4": [([0, 2, 2, 2, 0, 0], 0, 0), ([X, 0, 2, 2, 3, 0], 1, 0), ([X, X, 0, 2, 3, 3], 2, 6)],
        "sus2": [([X, 0, 2, 2, 0, 0], 1, 0), ([X, X, 0, 2, 3, 0], 2, 6)],
        "7sus4": [([0, 2, 0, 2, 0, 0], 0, 0), ([X, 0, 2, 0, 3, 0], 1, 0), ([X, X, 0, 2, 1, 3], 2, 6)],
        "9": [([X, 0, -1, 0, 0, 0], 1, 0), ([0, 2, 0, 1, 0, 2], 0, 1)],
        "m9": [([X, 0, -2, 0, 0, 0], 1, 0), ([0, 2, 0, 0, 0, 2], 0, 1)],
        "M9": [([X, 0, -1, 1, 0, X], 1, 0)],
        "69": [([X, 0, -1, -1, 0, 0], 1, 0)],
        "13": [([0, X, 0, 1, 2, X], 0, 0)],
        "7b9": [([X, 0, -1, 0, -1, X], 1, 0)],
        "7#9": [([X, 0, -1, 0, 1, X], 1, 0)],
        "dim": [([X, 0, 1, 2, 1, X], 1, 0)],
        "dim7": [([X, 0, 1, -1, 1, X], 1, 0), ([0, X, -1, 0, -1, X], 0, 0), ([X, X, 0, 1, 0, 1], 2, 1)],
        "m7b5": [([X, 0, 1, 0, 1, X], 1, 0), ([0, X, 0, 0, -1, X], 0, 0), ([X, X, 0, 1, 1, 1], 2, 3)],
        "aug": [([X, 0, -1, -2, -2, X], 1, 0), ([0, X, 2, 1, 1, X], 0, 1), ([X, X, 0, 3, 3, 2], 2, 2)],
        "5": [([0, 2, 2, X, X, X], 0, 0), ([X, 0, 2, 2, X, X], 1, 0), ([X, X, 0, 2, 3, X], 2, 4)],
    ]

    /// 開放弦を使う、おなじみの形（6弦から1弦）
    private static let openShapes: [String: [String]] = [
        "C": ["x32010"], "D": ["xx0232"], "E": ["022100"], "G": ["320003", "320033"], "A": ["x02220"],
        "Dm": ["xx0231"], "Em": ["022000"], "Am": ["x02210"],
        "C7": ["x32310"], "D7": ["xx0212"], "E7": ["020100", "022130"], "G7": ["320001"], "A7": ["x02020"], "B7": ["x21202"],
        "CM7": ["x32000"], "DM7": ["xx0222"], "EM7": ["021100"], "FM7": ["xx3210"], "GM7": ["320002"], "AM7": ["x02120"],
        "Dm7": ["xx0211"], "Em7": ["022030", "020000"], "Am7": ["x02010"],
        "DmM7": ["xx0221"], "EmM7": ["021000"], "AmM7": ["x02110"],
        "C6": ["x32210"], "D6": ["xx0202"], "E6": ["022120"], "G6": ["320000"], "A6": ["x02222"],
        "Dm6": ["xx0201"], "Em6": ["022020"], "Am6": ["x02212"],
        "Csus4": ["x33011"], "Dsus4": ["xx0233"], "Esus4": ["022200"], "Gsus4": ["330013"], "Asus4": ["x02230"],
        "Csus2": ["x30013"], "Dsus2": ["xx0230"], "Esus2": ["024400"], "Gsus2": ["300033"], "Asus2": ["x02200"],
        "D7sus4": ["xx0213"], "E7sus4": ["020200"], "G7sus4": ["330011"], "A7sus4": ["x02030"],
        "Cadd9": ["x32030"], "Dadd9": ["xx0252"], "Eadd9": ["024100"], "Fadd9": ["xx3213"], "Gadd9": ["320203"], "Aadd9": ["x02420"],
        "Amadd9": ["x02410"], "Emadd9": ["024000"],
        "E9": ["020102"], "A9": ["x02423"], "Am9": ["x02413"], "Em9": ["020002"], "CM9": ["x32430"],
        "Caug": ["x32110"],
        // ベースを変えた形
        "C/G": ["332010"], "C/E": ["032010"], "C/D": ["xx0010"], "C/Bb": ["x1x010"], "C/B": ["x22010"],
        "D/F#": ["200232"], "D/A": ["x00232"], "D/C": ["x30232"], "E/G#": ["422100"], "E/B": ["x22100"],
        "F/C": ["x33211"], "F/A": ["x03211"], "F/G": ["3x3211"], "G/B": ["x20003", "x20033"], "G/D": ["xx0003"], "G/F": ["1x0003"],
        "G/A": ["x00003"], "A/C#": ["x42220"], "A/E": ["002220"], "A/G": ["3x2220"],
        "Am/G": ["302210"], "Am/E": ["002210"], "Am/C": ["x32210"], "Am/F#": ["2x2210"], "Em/D": ["xx0000"], "Em/B": ["x22000"], "Em/G": ["322000"],
        "Dm/C": ["x30231"], "Dm/A": ["x00231"], "Dm/F": ["1x0231"],
    ]
}
