// 公共层 `core.typ` 的排印测试。
//
// 约定：断言失败 = 编译失败。量测用 `common.typ` 的 `vmeasure`（返回 `(沿行, 厚)`，单位 pt）。
#import "../core.typ": *
#import "common.typ": *

#set page(paper: "a5", margin: 2cm)
#set text(size: 10pt, lang: "ja", font: ("Harano Aji Mincho", "Noto Serif CJK JP"))
#show: tate

#context {
  let em = em()
  assert-near-pt(em, 10, msg: "字號")

  // ── 縦中横 ────────────────────────────────────────────────────────────────
  // 2 位数字：正好 1zw × 1zw。
  let t2 = vmeasure(tcy[38])
  measure-log("tcy-2", t2)
  assert-near-pt(t2.at(0), 10, msg: "縦中横 2 位：沿行 1zw")
  assert-near-pt(t2.at(1), 10, msg: "縦中横 2 位：厚 1zw")

  // 内容比 1zw 宽时等比缩小，盒子仍是 1zw × 1zw。
  let t4 = vmeasure(tcy[2026])
  measure-log("tcy-4", t4)
  assert-near-pt(t4.at(0), 10, msg: "縦中横 4 位：沿行 1zw")
  assert-near-pt(t4.at(1), 10, msg: "縦中横 4 位：厚 1zw")

  // `fit: "extend"` 不缩放，厚度取内容自然宽度（会向行间突出）。
  let te = vmeasure(tcy([2026], fit: "extend"))
  measure-log("tcy-extend", te)
  assert-near-pt(te.at(0), 10, msg: "縦中横 extend：沿行 1zw")
  assert-true(te.at(1) > 10, msg: "縦中横 extend：厚 > 1zw")

  // ── 简单注音 `ruby` ───────────────────────────────────────────────────────
  // 注音占行内位置：厚度 = 注音字号 + 正文字号。
  let r = vmeasure(ruby("漢字", "かんじ"))
  measure-log("ruby", r)
  assert-near-pt(r.at(1), 15, msg: "ruby：厚 = 1em + 0.5em")
  assert-near-pt(r.at(0), 20, msg: "ruby：沿行 = 亲文字长度")

  // ── 旁注引擎 `side-note` ─────────────────────────────────────────────────
  // 注音不撑厚行、不改变行位置。
  let s = vmeasure(side-note("漢字", "かんじ"))
  measure-log("side-note", s)
  assert-near-pt(s.at(1), 10, msg: "side-note：不撑厚行")
  assert-near-pt(s.at(0), 20, msg: "side-note：沿行 = 亲文字长度")

  // モノルビ / 熟語ルビ / グループルビ 的行厚都不变。
  for (name, body) in (
    ("mono", side-note("漢字", ("か", "ん"), kind: "mono")),
    ("jukugo", side-note("漢字", ("かん", "じ"), kind: "jukugo")),
    ("group", side-note("漢字", "かんじ", kind: "group")),
  ) {
    let m = vmeasure(body)
    measure-log("side-note-" + name, m)
    assert-near-pt(m.at(1), 10, msg: "side-note " + name + "：不撑厚行")
  }

  // `offsets` 只挪字形，不改变盒子的尺寸（注音符号的声调符号靠它定位）。
  let so = vmeasure(side-note("漢字", "かんじ", offsets: ((-0.5, -0.5), (0, 0), (0, 0), (0, 0))))
  measure-log("side-note-offsets", so)
  assert-near-pt(so.at(0), 20, msg: "side-note offsets：沿行不变")
  assert-near-pt(so.at(1), 10, msg: "side-note offsets：不撑厚行")

  // ── 自动縦中横 `tcy-rule` ────────────────────────────────────────────────
  // `gap` 在盒子前后各加一段（弱空格，行首行末自动消失）。
  let no-gap = vmeasure({
    show: tcy-rule.with(digits: 2)
    "西元38年"
  })
  let with-gap = vmeasure({
    show: tcy-rule.with(digits: 2, gap: 2.5pt)
    "西元38年"
  })
  measure-log("tcy-rule", no-gap)
  measure-log("tcy-rule-gap", with-gap)
  assert-near-pt(with-gap.at(0) - no-gap.at(0), 5, msg: "tcy-rule gap：前后各加 2.5pt")

  // ── 行内双行小注 `inline-note` ───────────────────────────────────────────
  // 两行小字、行间 0：厚度 = 2 × 注文字号 = 1em（默认注文字号 0.5em）。
  let w = vmeasure(inline-note("これは割注です"))
  measure-log("inline-note", w)
  assert-near-pt(w.at(1), 10, msg: "inline-note：厚 = 2 × 0.5em")
  assert-near-pt(w.at(0), 30, msg: "inline-note：沿行 = 6 字 × 0.5em")

  // 显式两行。
  let w2 = vmeasure(inline-note(("第一行", "第二行")))
  measure-log("inline-note-2", w2)
  assert-near-pt(w2.at(1), 10, msg: "inline-note 显式两行：厚")

  // 括弧：`bracket-box: true` 时放进固定宽度的盒子（始终占整格）；
  // 默认当普通文本排，行首 / 行末会被内核压成半格（合计 1 格）。
  let wb = vmeasure(inline-note(("一二三四", "甲乙丙"), row-align: "start", bracket-box: true))
  measure-log("inline-note-bracket-box", wb)
  assert-near-pt(wb.at(0), 2 * 10 + 2 * 10, msg: "inline-note（bracket-box）：小列 2 格 + 括弧 2 格")
  let wt = vmeasure(inline-note(("一二三四", "甲乙丙"), row-align: "start"))
  measure-log("inline-note-bracket-text", wt)
  assert-near-pt(wt.at(0), 2 * 10 + 1 * 10, msg: "inline-note（默认）：括弧被内核压成合计 1 格")

  // ── 着重号 `emphasis-mark` ───────────────────────────────────────────────
  let e = vmeasure(emphasis-mark("漢字"))
  measure-log("emphasis-mark", e)
  assert-near-pt(e.at(1), 10, msg: "emphasis-mark：不撑厚行")
  assert-near-pt(e.at(0), 20, msg: "emphasis-mark：沿行 = 2 字")

  // ── 标点位置校正 `punct-shift` ───────────────────────────────────────────
  // 位移值的单位是 em 的数字（不是长度）；标点被包进显式宽度的盒子，占位仍是它的自然宽度，
  // 行厚不变（代价：不再参与内核的标点挤压，见 `core.typ` 的说明）。
  let plain = vmeasure[あ。]
  let p = vmeasure(punct-shift(("。": (0.5, 0)), "あ。"))
  measure-log("punct-plain", plain)
  measure-log("punct-shift", p)
  assert-near-pt(p.at(0), plain.at(0), msg: "punct-shift：占位不变")
  assert-near-pt(p.at(1), plain.at(1), msg: "punct-shift：行厚不变")
  // 标点不会被挤到下一列（`move` 是块级元素，不包盒子就会断列）。
  let q = vmeasure(punct-shift(("。": (0.5, 0)), "あ。い"))
  assert-near-pt(q.at(0), 30, msg: "punct-shift：标点仍在同一列（不撑断行）")

  // ── 竖排作用域 ───────────────────────────────────────────────────────────
  let inside = vmeasure[字]
  measure-log("tate", inside)
  assert-near-pt(inside.at(0), 10, msg: "tate：沿行 1em")
  assert-near-pt(inside.at(1), 10, msg: "tate：厚 1em")
}

// 横排下的对照：`tate` 之外是横排。
#context {
  let h = measure[字]
  measure-log("horizontal", (to-pt(h.width), to-pt(h.height)))
}
