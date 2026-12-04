// 可断夹注 / 割注（JLReq 3.4.3）的回归测试。
//
// 断言方式：编译必须成功；断行位置看 `examples/out/note-break-{p}.png`
// （`tools/run-tests.ps1` 会把 `tests/*.typ` 编译成 `tests/out/<name>.pdf`）。
#import "../core.typ": *
#import "common.typ": *

#show: book.with(preset: "ja", paper: "a5", chars-per-line: 20, lines: 8)

// 情况 1：放得下 → 一个盒子。
あいうえお#inline-note("これは短い割注です", breakable: true)かきくけこ

// 情况 2：本行只剩 4 列 → 第一段（带开括弧）排在本行末尾，第二段（带闭括弧）从下一行行首接着排。
あいうえおかきくけこさしすせそ#inline-note(
  "これはとても長い割注で、本行には収まりません。",
  breakable: true,
)なにぬねの

// 情况 3：一行也放不下 → 按整行切段，跨行 / 跨页由流式布局自然处理。
#inline-note(
  "これは非常に長い割注で、一行には到底収まらず、数行に分かれます。更に長くして、頁をまたぐ場合にも対応します。",
  breakable: true,
)

// 不可断（默认）：整块推到下一行。
あいうえおかきくけこさしすせそ#inline-note("これは長い割注です")なにぬねの
