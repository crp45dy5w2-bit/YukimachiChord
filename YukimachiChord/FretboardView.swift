import SwiftUI

/// 押さえ方の図。左が6弦（太い弦）、上がヘッド側。
struct FretboardView: View {
    let voicing: Voicing
    let chord: Chord
    @Environment(\.night) private var night

    private let rows = 5

    var body: some View {
        let p = Palette(night: night)
        let first = voicing.highestFret <= rows ? 1 : voicing.lowestFret
        GeometryReader { geo in
            let left: CGFloat = 34, right: CGFloat = 34, top: CGFloat = 26, bottom: CGFloat = 24
            let dx = (geo.size.width - left - right) / 5, dy = (geo.size.height - top - bottom) / CGFloat(rows)
            let dot = min(dx, dy) * 0.78
            let x = { (s: Int) in left + dx * CGFloat(s) }
            let y = { (fret: Int) in top + dy * (CGFloat(fret - first) + 0.5) }
            let accent = night ? Color(red: 0.78, green: 0.85, blue: 1) : Color(red: 0.40, green: 0.50, blue: 0.66)
            let deep = night ? Color(red: 1.0, green: 0.82, blue: 0.52) : Color(red: 0.25, green: 0.33, blue: 0.49)

            // フレットと弦
            Path { q in
                for r in 0...rows {
                    q.move(to: CGPoint(x: x(0), y: top + dy * CGFloat(r)))
                    q.addLine(to: CGPoint(x: x(5), y: top + dy * CGFloat(r)))
                }
            }
            .stroke(p.handle.opacity(0.55), lineWidth: 1)
            ForEach(0..<6, id: \.self) { s in
                Path { q in
                    q.move(to: CGPoint(x: x(s), y: top))
                    q.addLine(to: CGPoint(x: x(s), y: top + dy * CGFloat(rows)))
                }
                .stroke(p.handle.opacity(voicing.frets[s] < 0 ? 0.4 : 0.9), lineWidth: 2.2 - CGFloat(s) * 0.26)
            }
            if first == 1 {
                Capsule().fill(p.iconStrong.opacity(0.7))
                    .frame(width: dx * 5 + 6, height: 5).position(x: x(0) + dx * 2.5, y: top - 1)
            } else {
                Text("\(first)f").font(.system(size: 13, weight: .semibold)).foregroundStyle(p.icon)
                    .frame(width: 30).position(x: 11, y: y(first))
            }

            // セーハ
            ForEach(Array(voicing.barres.enumerated()), id: \.offset) { _, b in
                Capsule().fill(accent.opacity(0.45))
                    .frame(width: x(b.to) - x(b.from) + dot, height: dot)
                    .position(x: (x(b.from) + x(b.to)) / 2, y: y(b.fret))
            }
            ForEach(0..<6, id: \.self) { s in
                let f = voicing.frets[s]
                if f > 0 {
                    ZStack {
                        Circle().fill(isRoot(s) ? deep : accent)
                        Text("\(voicing.fingers[s])").font(.system(size: dot * 0.56, weight: .bold))
                            .foregroundStyle(night ? Color(red: 0.08, green: 0.10, blue: 0.18) : .white)
                    }
                    .frame(width: dot, height: dot)
                    .position(x: x(s), y: y(f))
                } else {
                    Group {
                        if f == 0 {
                            Circle().stroke(isRoot(s) ? deep : accent, lineWidth: 2).frame(width: 11, height: 11)
                        } else {
                            Image(systemName: "xmark").font(.system(size: 11, weight: .semibold)).foregroundStyle(p.iconWeak)
                        }
                    }
                    .position(x: x(s), y: 11)
                }
                if let pitch = voicing.pitches[s] {
                    Text(chord.noteName(pitch: pitch % 12))
                        .font(.system(size: 12, weight: isRoot(s) ? .bold : .medium))
                        .foregroundStyle(isRoot(s) ? deep : p.icon)
                        .position(x: x(s), y: geo.size.height - 9)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(chord.name) の押さえ方、6弦から " + voicing.frets.map { $0 < 0 ? "鳴らさない" : $0 == 0 ? "開放" : "\($0)フレット" }.joined(separator: "、"))
    }

    private func isRoot(_ s: Int) -> Bool { voicing.pitches[s].map { $0 % 12 == chord.root.pitch } ?? false }
}
