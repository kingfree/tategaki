// 日文预设样张：`ja-book` + ルビ（モノ / 熟語 / グループ）+ 自動縦中横 + 割注 + 圏点
// + 柱 / ノンブル。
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
//          2 位数字縦中横与 3 位以上侧排、割注、圏点。
//
// 验收用的逐项结论见 `docs/preset-ja.md`。

#import "../lib.typ": ja-book, ja-ruby-mono, ja-ruby-jukugo, ja-ruby-group, ja-warichu, ja-kenten, tcy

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
#let paras = read("../bench/corpus/neko.txt").trim().split("\n\n")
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

【割注】これは#ja-warichu("割注とは行の途中に二行に割って插入する注である")の例。#ja-warichu(("二行の行長は", "そろえる"))。

【圏点】これは#ja-kenten("圏点")の例。#ja-kenten("ビュレット", mark: "•")も可。
