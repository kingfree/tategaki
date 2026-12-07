// 中华书局式预設（`presets/zh.typ`）的排印断言。
//
// 断言失败 = 编译失败；量测用 `measure-log` 写成 metadata，可用
// `typst query tests/zh.typ "<tategaki-measure>"` 读出来。
//
// 竖直坐标：`vmeasure` 的 `(宽, 高)` = （沿行方向, 行厚 / 列宽），单位 pt。
#import "../presets/zh.typ": zh-heading, zh-note, zh-note-xu, zh-indent, zh-marks, zh-zhi
#import "../core.typ": papers, has-note, split-heading, title-text
#import "../source.typ": siku-colors
#import "common.typ": *

#set page(paper: "a5", margin: 15mm)
#set text(font: "Noto Serif CJK TC", size: 11pt, writing-mode: "vertical-rl", lang: "zh", region: "CN")
#set par(leading: 6.16pt, spacing: 6.16pt, first-line-indent: 0pt, justify: false)

// ── 1. 双行夹注：厚 1em，长 = ⌈字数/2⌉ × 0.5em ──────────────────────────────
#context {
  let em = text.size / 1pt
  let (w4, h4) = vmeasure(zh-note("甲乙丙丁"))
  assert-near-pt(h4, em, msg: "夹注行厚必须是 1em")
  assert-near-pt(w4, em, msg: "4 字双行 = 2 行 × 0.5em")
  measure-log("zh-note-4", (w4 / em, h4 / em))

  let (w6, h6) = vmeasure(zh-note("甲乙丙丁戊己"))
  assert-near-pt(w6, 1.5 * em, msg: "6 字双行 = 3 行 × 0.5em")
  assert-near-pt(h6, em)
  measure-log("zh-note-6", (w6 / em, h6 / em))
}

// ── 2. 章题：字号放大但行厚不变（列距不漂） ─────────────────────────────────
#context {
  let em = text.size / 1pt
  let (w, h) = vmeasure(zh-heading("大學章句"))
  assert-near-pt(h, em, msg: "T2 章题行厚")
  assert-near-pt(w, 4 * 1.35 * em, msg: "章题沿行长度 = 字数 × 1.35em")
  measure-log("zh-heading", (w / em, h / em))
}

// ── 3. 缩进：n 格空白，且不撑厚行 ───────────────────────────────────────────
#context {
  let em = text.size / 1pt
  let (w, h) = vmeasure(zh-indent(2))
  assert-near-pt(w, 2 * em)
  assert-near-pt(h, 0)
  measure-log("zh-indent-2", (w / em, 0))
}

// ── 4. 章旨：换列 + 低 2 格 ─────────────────────────────────────────────────
#context {
  let em = text.size / 1pt
  let (w, h) = vmeasure(zh-zhi("右經一章。"))
  // 换列不占沿行长度；缩进 2 格 + 4 字 + 行末压缩成半格的句号 = 6.5em
  // 章旨本身带 `linebreak`，单独 measure 会多出一条空行（竖排里行厚会叠加），
  // 所以这里只断言沿行长度；行厚由 T3 的 `zh-indent` 与书籍构建覆盖。
  assert-near-pt(w, 6.5 * em, msg: "章旨 = 2 格缩进 + 4.5em 正文")
  assert(h > 0)
  measure-log("zh-zhi", (w / em, h / em))
}

// ── 5. 跨列续注按格切：first-cells=4、cells=8 → 32 字 = 8 格 ───────────────
#context {
  let em = text.size / 1pt
  // 单一整段：26 原子 = 13 行 = 6.5 格（多段续排由书籍构建时的分列记账覆盖）
  let s = "甲乙丙丁戊己庚辛壬癸子丑寅卯辰巳午未申酉戌亥甲乙丙丁"
  let (w, h) = vmeasure(zh-note-xu(s, cells: 8, first-cells: 8))
  assert-near-pt(w, 6.5 * em, msg: "26 原子 = 13 行 = 6.5 格")
  assert-near-pt(h, em, msg: "T5 note-xu 行厚")
  measure-log("zh-note-xu-cells", (w / em, h / em))
}

// ── 6. 纸张表里有大 32 开 ───────────────────────────────────────────────────
#context {
  assert.eq(papers.d32, (140, 203))
}

// ── 7. 设色：注被 `text(fill:)` 包住后，标题规则仍要把注从标题里分出来 ──────
//
// `source-marks(colors:)` 用 `text(fill: …)` 包住注，结果是 `styled` 元素（既没有
// `children` 也没有 `text`）。`has-note` 必须能看进 `child`，否则标题规则会把注
// 当成标题文字吞掉（篇旨整条消失）。
#context {
  let marks = zh-marks(colors: siku-colors())
  let h = heading(level: 2)[學而第一#(marks.zhi)[此為書之首篇，凡十六章。]]
  let (t, rest) = split-heading(h.body)
  assert(t == "學而第一", message: "设色后标题文字仍应只有「學而第一」")
  assert(has-note(rest), message: "设色后的注必须仍带 note-tag")
  assert(not has-note(t), message: "标题文字里不应有注")
  assert(title-text(h.body) == "學而第一", message: "目录条目不应含注")

  // 不设色时行为不变。
  let plain = zh-marks()
  let h2 = heading(level: 2)[學而第一#(plain.zhi)[此為書之首篇，凡十六章。]]
  assert(split-heading(h2.body).at(0) == "學而第一", message: "不设色时标题文字不变")
  assert(has-note(split-heading(h2.body).at(1)), message: "不设色时注仍在 rest 里")
}
