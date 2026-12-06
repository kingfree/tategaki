// 日文预设样张：`ja-book` + ルビ（モノ / 熟語 / グループ / 青空文庫式）+ 自動縦中横
// + 割注 + 圏点（7 种）+ 圏点とルビ + 行取り見出し + 行間注 + 添え字 + 正立図版 + 柱 / ノンブル。
//
// 编译（`--root` 指向 tategaki 目录，`--font-path` 给 HaranoAjiMincho）：
//
//   typst compile examples/ja.typ "examples/out/ja/{p}.png" --format png --ppi 200 \
//     --root <tategaki> --font-path <tategaki>/bench/fonts
//
// 页面构成：
//
//   p1–p2  `bench/corpus/neko.txt` 的前 6 段（青空文库《吾輩は猫である》），
//          给「吾輩 / 見当 / 掌」加グループルビ——与 `bench/latex` 的变体 g
//          （jlreq + luatexja-ruby）同一语料、同一组ルビ，可直接对照。
//   p3     人工构造的用例：モノルビ / 熟語ルビ / グループルビ（含长度不等的 2:1 调整）、
//          2 位数字縦中横与 3 位以上侧排、割注（自動拆分 / 显式两行）、圏点。
//   p4     圏点の種類（ゴマ / 白ゴマ / 黒丸 / 白丸 / 二重丸 / 蛇の目 / ばつ点）と
//          圏点＋ルビの併用（圏点がルビの外側）。
//   p5     行取り見出し（3 / 2 / 2 行取り）、行間注、添え字（上付き＝右、下付き＝左）。
//   p6     正立図版（図題は図の下 / 図の右）、縦中横（2 位数字・西文缩写・3 位数字の方針）。
//   p7     青空文庫式の注音（`｜親文字《ルビ》` / `親文字《ルビ》`）を通した実テキスト。
//
// 验收用的逐项结论见 `docs/preset-ja.md`，排印断言见 `tests/ja.typ`。

#import "../lib.typ": ja-book, ja-ruby-mono, ja-ruby-jukugo, ja-ruby-group, ja-ruby-text, ja-warichu, ja-warichu-pair, ja-kenten, ja-bouten, ja-bousen, ja-kenten-ruby, ja-heading, ja-bochu, ja-super, ja-sub, ja-figure, ja-image, ja-upright, ja-tcy-latin, tcy

#show: ja-book.with(
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 44,
  lines: 18,
  line-pitch: 1.7,
  // 両柱方式（JLReq 2.6.3）：偶数页 = 書名，奇数页 = 章
  header-even: [吾輩は猫である],
  header-odd: [第一章],
  numbering: "1",
)

// ── 语料 ────────────────────────────────────────────────────────────────────
// 只在三个词上插ルビ（与 `bench/latex/tools/make_ruby_corpus.py` 相同的选择），
// 其余字节原样。show rule 必须收在作用域块里：柱 / ノンブル是横排的页边内容，
// 也会被全局 show rule 命中（柱里的「吾輩」会带上ルビ）。
#let paras = read("../bench/corpus/neko.txt").replace("\r\n", "\n").trim().split("\n\n")
#let corpus = paras.slice(1, 6).fold(paras.first(), (acc, p) => acc + parbreak() + p)

#{
  show "吾輩": it => ja-ruby-group("吾輩", "わがはい")
  show "見当": it => ja-ruby-group("見当", "けんとう")
  show "掌": it => ja-ruby-group("掌", "てのひら")
  corpus
}

// ── 人工用例 ────────────────────────────────────────────────────────────────
#pagebreak()

【モノルビ】#ja-ruby-mono("吾輩", ("わが", "はい"))は猫である。#ja-ruby-mono("掌", ("てのひら",))の裏で、#ja-ruby-mono("志", ("こころざし",))を問う。

【熟語ルビ】#ja-ruby-jukugo("漢字", ("かん", "じ"))と#ja-ruby-jukugo("見当", ("けん", "とう"))。#ja-ruby-jukugo("蝸牛", ("かた", "つむり"))は殻を背負う。

【グループルビ】#ja-ruby-group("紫陽花", "あじさい")と#ja-ruby-group("向日葵", "ひまわり")。#ja-ruby-group("市", "バザール")へ行く。#ja-ruby-group("吾輩", "わがはい")。

【縦中横】明治38年12月31日、2026年、1905年、3.14、1,234。#tcy[38]は明示指定。

【割注】これは#ja-warichu("割注とは行の途中に二行に割って插入する注である")の例。#ja-warichu-pair("二行の行長は", "そろえる")も同じ。

【圏点】これは#ja-kenten("圏点")の例。#ja-kenten("ビュレット", mark: "•")も可。

// ── 圏点の種類 ──────────────────────────────────────────────────────────────
#pagebreak()

【圏点の種類】JLReq 3.3.9 は縦組のゴマ点﹅と横組のビュレット•を挙げる．他の種類は JIS X 4051 の圏点用文字（白ゴマ﹆・黒丸●・白丸○・二重丸◎・蛇の目◉）と出版慣行のばつ点×による．文字サイズは親文字の 1/2，位置は親文字の右，接して中心そろえ（JLReq 3.3.9）．

ゴマ点#ja-bouten("強調する語句")、白ゴマ#ja-bouten("強調する語句", kind: "shirogoma")、黒丸#ja-bouten("強調する語句", kind: "maru")、白丸#ja-bouten("強調する語句", kind: "shiro")。

二重丸#ja-bouten("強調する語句", kind: "nijumaru")、蛇の目#ja-bouten("強調する語句", kind: "janome")、ばつ点#ja-bouten("強調する語句", kind: "batsu")、記号指定#ja-bouten("強調する語句", mark: "▲")。

慣行として圏点は句読点類・括弧類には付けない（JLReq 3.3.9 注）。

【傍線】傍線（又は下線）も強調の方法の一つ（JLReq 3.3.9 注）．縦組では親文字の右側（ルビ・圏点と同じ側）か左側に引き、行は厚くしない（JLReq 2.4.2 注）．#ja-bousen("右側に引く傍線")と#ja-bousen("左側に引く傍線", side: "left")。取消線は#strike[取消線]（列軸を通る）。

【圏点とルビの併用】ルビと圏点が重なるときは圏点を外側（縦組では右方向）へ動かす（jlreq-d §5.6.2）．#ja-kenten-ruby("吾輩", "わがはい")は猫である。#ja-kenten-ruby("掌", "てのひら", kind: "janome")の裏。#ja-kenten-ruby("紫陽花", "あじさい", kind: "nijumaru", ruby-kind: "group")。

// ── 行取り見出し / 行間注 / 添え字 ─────────────────────────────────────────
#pagebreak()

#ja-heading(level: 1, [第一章　吾輩は猫である])

吾輩は猫である。名前はまだ無い。どこで生れたかとんと見当がつかぬ。何でも薄暗いじめじめした所でニャーニャー泣いていた事だけは記憶している。

#ja-heading(level: 2, [中見出し（二行取り）])

吾輩はここで始めて人間というものを見た。しかもあとで聞くとそれは書生という人間中で一番獰悪な種族であったそうだ。

#ja-heading(level: 3, [小見出し（二行取り）])

この書生というのは時々我々を捕えて煮て食うという話である。しかしその当時は何という考もなかったから別段恐しいとも思わなかった。

【行間注】行間注は本文の列の右側の行間に小字で組む．行は厚くならず，行位置も変らない（JLReq 2.5.2）．語句#ja-bochu[この語句に掛ける注記]の続き．別の語句#ja-bochu([前の語句に掛ける注記], align: "end")の続き．#ja-bochu([注だけの例], base: "吾輩")は親文字と 2:1 で長さをそろえる。

【添え字】上付きは親文字の右（行間），下付きは左．字号は親文字の 0.7 倍（JLReq 3.7.1 は 60% 前後を推奨）．H#ja-super[2]O、CO#ja-sub[2]、面積#ja-super[2]、#ja-super([2], base: "H")#ja-sub([2], base: "O")は親文字と一体で分割禁止．なお JLReq 3.7.1 注は「縦組では添え字付きの文字列を時計回り 90° 回転して配置する」としているので、H₂O のように書けばカーネルが側排にする。

// ── 図版 / 縦中横 ───────────────────────────────────────────────────────────
#pagebreak()

【正立図版】図版は `rotate(-90deg, reflow: true, …)` でページの回転を打ち消して正立させる．図題は既定で図の下，占める行送り方向の量は行送りの整数倍に切り上げて後続の行の位置を変えない。

#let demo-fig = box(width: 50mm, height: 28mm, fill: luma(245), stroke: 0.5pt, {
  place(center + horizon, circle(radius: 8mm, stroke: 0.7pt))
  place(left + bottom, dx: 4mm, dy: -4mm, line(length: 42mm, angle: 15deg, stroke: 0.7pt))
})

#ja-figure(ja-upright(demo-fig), caption: [図1　図題は図の下（既定）])

図版の後の本文は基本版面の行位置にそろう。上の図版は 4 行取りの領域に収まっている。

#ja-figure(ja-upright(demo-fig), caption: [図2　図題は図の右], caption-side: "right")

#ja-figure(ja-image("../bench/figs/bench-p2-line4-zoom.png", width: 45mm), caption: [図3　`ja-image` による画像])

【縦中横】2 位数字は自動で縦中横，3 位以上は側排（`ja-book` の既定 `tcy-digits: 2`）．明治38年、2026年、1905年、#tcy[123]（3 位も 1zw に縮める）、#tcy([123], fit: "extend")（縮めず行間に突き出す）。西文略語は#ja-tcy-latin("PC")、#ja-tcy-latin("AI")、#ja-tcy-latin("PDF")、#ja-tcy-latin("PC", fit: "extend")。

// ── 段組み ──────────────────────────────────────────────────────────────────
#pagebreak()

【段組み】`columns(n, gutter:, separator:)` は縦組でも使える：段は塊軸（行送り）方向に積み重なり、第 1 段が右、separator は行方向に走る．段組みの中の行位置は段ごとに独立なので、基本版面の行位置とそろえるには段数と行送りを合わせること。

#columns(2, gutter: 1em)[
  吾輩は猫である。名前はまだ無い。どこで生れたかとんと見当がつかぬ。何でも薄暗いじめじめした所でニャーニャー泣いていた事だけは記憶している。吾輩はここで始めて人間というものを見た。

  しかもあとで聞くとそれは書生という人間中で一番獰悪な種族であったそうだ。この書生というのは時々我々を捕えて煮て食うという話である。しかしその当時は何という考もなかったから別段恐しいとも思わなかった。
]

// ── 青空文庫式の注音 ────────────────────────────────────────────────────────
#pagebreak()

#{
  show: ja-ruby-text
  [　吾輩《わがはい》は猫である。名前はまだ無い。どこで生れたかとんと見当《けんとう》がつかぬ。何でも薄暗いじめじめした所でニャーニャー泣いていた事だけは記憶している。吾輩《わがはい》はここで始めて人間というものを見た。しかもあとで聞くとそれは書生という人間中で一番獰悪な種族であったそうだ。この書生というのは時々我々を捕えて煮て食うという話である。しかしその当時は何という考もなかったから別段恐しいとも思わなかった。]
}

【注記の形式】`｜` で親文字を明示する：｜吾輩《わがはい》、｜紫陽花《あじさい》（熟字訓は `kind: "group"` を明示）、｜掌《てのひら》。`｜` なしは直前の漢字連続が親文字（青空文庫の慣行）：見当《けんとう》、書生《しょせい》。

#{
  show: ja-ruby-text
  [｜吾輩《わがはい》と｜紫陽花《あじさい》と｜掌《てのひら》．]
}

#{
  show: ja-ruby-text.with(kind: "group")
  [熟字訓はグループルビに固定：｜紫陽花《あじさい》、｜向日葵《ひまわり》。]
}

#{
  show: ja-ruby-text.with(auto-base: "kanji-kana")
  [`auto-base: "kanji-kana"` は直前の漢字・仮名連続を親文字にする：このとき《このとき》。]
}
