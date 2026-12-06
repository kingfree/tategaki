// 可断夹注 / 割注（JLReq 3.4.3）的回归测试。
//
// 断言方式：编译必须成功；断行位置看 `examples/out/note-break-{p}.png`
// （`tools/run-tests.sh` 会把 `tests/*.typ` 编译成 `tests/out/<name>.pdf`）。
#import "../core.typ": *
#import "common.typ": *

#show: book.with(preset: "ja", paper: "a5", chars-per-line: 20, lines: 8)

// 情况 1：放得下 → 一个盒子。
あいうえお#inline-note("これは短い割注です", breakable: true)かきくけこ

// 情况 2：本行只剩 4 列 → 注按格切开、格间不加粘连，由行分割器断行：放得下的格紧跟前字
// 排在本行，放不下的格排满本行再换行（开括弧在第一格、闭括弧在末格，不会和注分家）。
あいうえおかきくけこさしすせそ#inline-note(
  "これはとても長い割注で、本行には収まりません。",
  breakable: true,
)なにぬねの

// 情况 3：一行也放不下 → 仍然只是切格（不切段、不另起一列），跨行 / 跨页由行分割器与
// 流式布局自然处理。
#inline-note(
  "これは非常に長い割注で、一行には到底収まらず、数行に分かれます。更に長くして、頁をまたぐ場合にも対応します。",
  breakable: true,
)

// 不可断（默认）：整块推到下一行。
あいうえおかきくけこさしすせそ#inline-note("これは長い割注です")なにぬねの
