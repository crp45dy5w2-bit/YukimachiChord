<p align="center">
  <img src="docs/icon.png" width="128" alt="Yukimachi Chord のアイコン">
</p>

<h1 align="center">Yukimachi Chord</h1>

<p align="center">鳴らすと、雪が舞う。<br>雪の町のギターコード帳「ゆきまちこーど」（macOS）</p>

---

## できること

- **打てばすぐ出る** — `Am7` や `F#m` と打つだけ。日本語入力のままでも打てます。ボタンでも選べます
- **大きな図** — 押さえる指の番号と、鳴る音の名前つき。ルートの音は色がちがいます
- **ほかの押さえ方** — ← → で切り替え
- **ジャラーンと鳴る** — 図を押すかスペースキーで。音は弦のふるえをその場で計算していて、録音は使っていません
- **コードを並べてメモ** — 曲の進行を並べておいて、↓ ↑ で順番に見られます
- **昼と夜** — 夜にすると空が紺色になり、町の窓に灯りがともります

コードの種類は25個。`G/B` のような分数コードは、打って出せます。

## ダウンロード

[Releases](../../releases/latest) から `YukimachiChord.zip` をダウンロードしてください。macOS 14 以降（Apple シリコン / Intel）。

Apple の有料の署名を受けていないため、**はじめて開くときだけ** Mac が確認の画面を出します。
一度開こうとしたあと、**システム設定 → プライバシーとセキュリティ** のいちばん下にある **「このまま開く」** を押してください。
くわしい手順は[配布ページ](https://crp45dy5w2-bit.github.io/YukimachiChord/)にあります。

## 押さえ方について

- 標準のチューニング（E A D G B E）の、右利き用の図です。左が6弦（太い弦）です
- おなじみの形は表で持ち、足りない分は計算でさがしています。どの形も、鳴る音がコードの音と合っているかを計算で確かめています
- 指の番号は計算で決めた目安です。弾きやすい指でどうぞ

## 自分でビルドする

1. Xcode（16 以降）で `YukimachiChord.xcodeproj` を開く
2. ⌘R で実行

コマンドでビルドする場合:

```bash
xcodebuild -project YukimachiChord.xcodeproj -scheme YukimachiChord -configuration Release build
```

## フォルダの中身

| 場所 | 中身 |
| --- | --- |
| `YukimachiChord/YukimachiChordApp.swift` | 画面とキー操作（SwiftUI） |
| `YukimachiChord/Chord.swift` | コードの読みとりと、押さえ方をさがすしくみ |
| `YukimachiChord/ChordStore.swift` | いまのコードとメモ |
| `YukimachiChord/FretboardView.swift` | 押さえ方の図 |
| `YukimachiChord/Guitar.swift` | ギターの音 |
| `YukimachiChord/SnowView.swift` | 降る雪 |
| `YukimachiChord/CityscapeView.swift` | 町並みと、積もった雪 |
| `docs/` | 配布ページ（GitHub Pages） |
| `Tools/make_icon.swift` | アイコンを描くスクリプト |
| `Tools/package_free.sh` | 配布用の zip を作るスクリプト |

姉妹アプリ：[Yukimachi](https://github.com/crp45dy5w2-bit/Yukimachi)（書く）、[Yukimachi Bunko](https://github.com/crp45dy5w2-bit/YukimachiBunko)（読む）、[Yukimachi Timer](https://github.com/crp45dy5w2-bit/YukimachiTimer)（はかる）、[Yukimachi Monitor](https://github.com/crp45dy5w2-bit/YukimachiMonitor)（見る）、[Yukimachi Tantei](https://github.com/crp45dy5w2-bit/YukimachiTantei)（さがす）、[Yukimachi Kissa](https://github.com/crp45dy5w2-bit/YukimachiKissa)（話す）、[Yukimachi Kamenoko](https://github.com/crp45dy5w2-bit/YukimachiKamenoko)（眺める）、[Yukimachi Yozora](https://github.com/crp45dy5w2-bit/YukimachiYozora)（見上げる）、[Yukimachi micro.](https://github.com/crp45dy5w2-bit/YukimachiMicro)（のぞく）、[Yukimachi cosmos.](https://github.com/crp45dy5w2-bit/YukimachiCosmos)（見届ける）、[Yukimachi atom.](https://github.com/crp45dy5w2-bit/YukimachiAtom)（くっつける）、[Yukimachi quanta.](https://github.com/crp45dy5w2-bit/YukimachiQuanta)（そそぐ）、[Yukimachi Law](https://github.com/crp45dy5w2-bit/YukimachiLaw)（引く）

## ライセンス

[MIT License](LICENSE)

---

<p align="center"><sub>POWERED BY CLAUDE CODE</sub></p>
