// 日文预设的排印断言。断言失败 = `panic` = 编译失败，所以「`tests/ja.typ` 能编译」= 全部通过。
//
// 量测结果用 `measure-log` 写成 `<tategaki-measure>` metadata，可用
// `typst query tests/ja.typ "<tategaki-measure>"` 读出来。
//
// 坐标：竖排下 `measure` 的 width = 沿行方向（页面上向下），height = 行厚（列宽）。
//
// 编译：
//   typst compile tests/ja.typ "tests/out/ja.png" --root <tategaki> --font-path <tategaki>/bench/fonts
//
// 这里直接引 `core.typ` + `presets/ja.typ`（不引 `lib.typ`）：日文预设的测试不该依赖
// 其它预设（港台 / 古籍）能不能编译。

#import "../core.typ": *
#import "../presets/ja.typ": *
#import "common.typ": *

// ── 页面设置 ────────────────────────────────────────────────────────────────
// 竖排下内核把页面宽高互换：转置空间的「行方向长度」= page.height，
// 「block 方向（行送り方向）」= page.width。
// 18 行 × 行送 17pt − 行间 7pt = 299pt，正好是 18 行的版心。
#set page(width: 299pt, height: 440pt, margin: 0pt)
#set text(size: 10pt, lang: "ja", writing-mode: "vertical-rl")
#set par(leading: 7pt, justify: false, first-line-indent: 0em, spacing: 7pt)

#let size = 10pt
#let lead = 7pt
#let pitch = size + lead

/// n 行正文（每行 1 字，显式换行）。
#let nlines(n) = {
  let parts = ()
  for _ in range(n) { parts.push([あ]) }
  parts.join(linebreak())
}

// ── 1. 行取り在页首的占位（页码断言）────────────────────────────────────────
// 3 行取り + 15 行正文 = 正好 18 行 → 全部落在第 1 页。
// 3 行取り + 16 行正文 = 19 行 → 最后一行溢到第 3 页（第 2 页是起点）。
// 两条一起把「見出しの占位」夹在 (2 行送, 3 行送] 里；精确值由下面的 measure 断言给出。
#ja-heading(level: 1, [見出し])
#nlines(15)
#metadata("t1") <t1>
#pagebreak()

#ja-heading(level: 1, [見出し])
#nlines(16)
#metadata("t2") <t2>

// ── 2. 量测与断言 ──────────────────────────────────────────────────────────
#context {
  let e = em()
  let p = to-pt(pitch)
  let l = to-pt(lead)
  measure-log("em", e)
  measure-log("pitch", p)

  // —— 縦中横（JLReq 3.2.5）——
  let t38 = vmeasure(tcy[38])
  assert-near-pt(t38.at(0), e, msg: "2 位縦中横：沿行 1zw")
  assert-near-pt(t38.at(1), e, msg: "2 位縦中横：厚 1zw")
  let t4 = vmeasure(tcy[2026])
  assert-near-pt(t4.at(0), e, msg: "4 位縦中横：沿行 1zw")
  assert-near-pt(t4.at(1), e, msg: "4 位縦中横：厚 1zw")
  let te = vmeasure(tcy([2026], fit: "extend"))
  assert-near-pt(te.at(0), e, msg: "fit: extend：沿行仍是 1zw")
  assert-true(te.at(1) > e, msg: "fit: extend：向行间突出")
  let pc = vmeasure(ja-tcy-latin("PC"))
  assert-near-pt(pc.at(0), e, msg: "西文缩写縦中横：沿行 1zw")
  assert-near-pt(pc.at(1), e, msg: "西文缩写縦中横：厚 1zw")
  measure-log("tcy-38", t38)
  measure-log("tcy-2026", t4)
  measure-log("tcy-extend", te)

  // 自动縦中横：2 位 → 1zw（2em = 1zw + 1 字）；3 位 → 不动（侧排）
  let with-rule = body => { show: tcy-rule.with(digits: 2); body }
  assert-near-pt(vmeasure(with-rule([38年])).at(0), 2 * e, msg: "2 位数字自动縦中横")
  assert-near-pt(
    vmeasure(with-rule([380年])).at(0),
    vmeasure([380年]).at(0),
    msg: "3 位数字不自动縦中横",
  )

  // —— 圏点（JLReq 3.3.9）——
  for (k, v) in ja-bouten-marks {
    assert-eq(v.clusters().len(), 1, msg: "圏点 " + k + " は 1 字簇")
  }
  let bt = vmeasure(ja-bouten("強調"))
  assert-near-pt(bt.at(0), 2 * e, msg: "圏点は親文字の幅を変えない")
  assert-near-pt(bt.at(1), e, msg: "圏点は行を厚くしない（JLReq 2.5.2）")
  for k in ("goma", "shirogoma", "maru", "shiro", "nijumaru", "janome", "batsu") {
    assert-near-pt(vmeasure(ja-bouten("強調", kind: k)).at(1), e, msg: "圏点 " + k + " は行を厚くしない")
  }
  let kr = vmeasure(ja-kenten-ruby("吾輩", "わがはい"))
  assert-near-pt(kr.at(0), 2 * e, msg: "圏点＋ルビ：親文字の幅")
  assert-near-pt(kr.at(1), e, msg: "圏点＋ルビ：行を厚くしない")
  measure-log("bouten", bt)
  measure-log("kenten-ruby", kr)

  // —— 傍線（JLReq 3.3.9 注 / 2.4.2 注）——
  assert-near-pt(vmeasure(ja-bousen("傍線")).at(1), e, msg: "傍線（右）は行を厚くしない")
  assert-near-pt(vmeasure(ja-bousen("傍線", side: "left")).at(1), e, msg: "傍線（左）は行を厚くしない")
  assert-near-pt(vmeasure(ja-bousen("傍線")).at(0), 2 * e, msg: "傍線は親文字の幅を変えない")

  // —— 行取り（JLReq 4.1.6 / 2.5.2）——
  // 見出しの占位 = N × 行送；ブロックの厚み = N × 行送 − 行間。
  let base = [あ#linebreak()い]
  let m0 = measure(base).height
  for (lv, n) in ((1, 3), (2, 2), (3, 2)) {
    let h = ja-heading(level: lv, [見出し])
    let m1 = measure(base + h + [う]).height
    assert-near-pt(to-pt(m1 - m0 - pitch), n * p, msg: "行取り " + str(lv) + "：占位 = " + str(n) + " 行送")
    assert-near-pt(vmeasure(h).at(1), n * p - l, msg: "行取り " + str(lv) + "：厚み")
  }
  assert-near-pt(
    vmeasure(ja-heading(level: 1, lines: 1, [見出し])).at(1),
    p - l,
    msg: "lines: 1 は 1 行分",
  )
  // 页码断言（行取り不改变后面行的位置）
  assert-eq(query(<t1>).first().location().page(), 1, msg: "3 行取り + 15 行 = 正好 18 行（第 1 页）")
  assert-eq(query(<t2>).first().location().page(), 3, msg: "3 行取り + 16 行 = 溢出到第 3 页")

  // —— 行間注（JLReq 4.2.1 注 / 2.5.2）——
  let bc = vmeasure(ja-bochu[注記です])
  assert-near-pt(bc.at(0), 0, msg: "行間注は行内に占位しない")
  assert-near-pt(bc.at(1), e, msg: "行間注は行を厚くしない")
  assert-near-pt(vmeasure(ja-bochu([注記です], base: "吾輩")).at(1), e, msg: "行間注（親文字あり）は行を厚くしない")
  measure-log("bochu", bc)

  // —— 添え字（JLReq 3.7.1）——
  assert-near-pt(vmeasure(ja-super[2]).at(1), e, msg: "上付きは行を厚くしない")
  assert-near-pt(vmeasure(ja-sub[2]).at(1), e, msg: "下付きは行を厚くしない")
  assert-near-pt(vmeasure(ja-super([2], base: "H")).at(1), e, msg: "上付き（親文字あり）は行を厚くしない")
  assert-near-pt(vmeasure(ja-sub([2], base: "O")).at(1), e, msg: "下付き（親文字あり）は行を厚くしない")

  // —— 割注（JLReq 3.4.2）——
  assert-near-pt(vmeasure(ja-warichu-pair("二行の行長は", "そろえる")).at(1), e, msg: "割注は行を厚くしない")

  // —— 図版（JLReq 4.3.3）——
  // ja-upright / ja-image が rotate(-90deg, reflow: true, …) で正立させる。
  // ja-figure 自身は回転しない（二重に回転すると横倒しになる）。
  let raw = vmeasure(ja-upright(rect(width: 60pt, height: 30pt)))
  assert-near-pt(raw.at(0), 30, msg: "正立図版：沿行 = ページ上の高さ")
  assert-near-pt(raw.at(1), 60, msg: "正立図版：厚 = ページ上の幅")
  let fg = vmeasure(ja-figure(ja-upright(rect(width: 60pt, height: 30pt))))
  assert-near-pt(fg.at(0), 30, msg: "図版：沿行")
  // 厚 = k × 行送 − 行間，k = ceil((60 + 2×7 − 7) / 17) = 4
  assert-near-pt(fg.at(1), 4 * p - l, msg: "図版は行送の整数倍に切り上がる（後続の行の位置を変えない）")
  measure-log("figure", fg)

  // —— 青空文庫式の注音 ——
  let rt = s => { show: ja-ruby-text; s }
  assert-near-pt(vmeasure(rt[｜吾輩《わがはい》]).at(1), e, msg: "ルビは行を厚くしない")
  assert-near-pt(vmeasure(rt[｜吾輩《わがはい》]).at(0), 2 * e, msg: "熟語ルビ（各 2 字）はモノルビ")
  assert-near-pt(vmeasure(rt[｜漢字《かんじ》]).at(0), 2 * e, msg: "熟語ルビ（2+1 字）はモノルビ")
  assert-near-pt(vmeasure(rt[｜蝸牛《かたつむり》]).at(0), 2.5 * e, msg: "注音 3 字以上はグループルビ（2:1 で親文字を広げる）")
  assert-near-pt(vmeasure(rt[｜は《わ》]).at(0), e, msg: "親文字 1 字はモノルビ")
  assert-true(
    vmeasure(rt[このとき《このとき》]).at(0) > 5 * e,
    msg: "｜なしは漢字連続だけ（仮名は親文字にしない）",
  )
  let rt2 = s => { show: ja-ruby-text.with(auto-base: "kanji-kana"); s }
  assert-near-pt(vmeasure(rt2[このとき《このとき》]).at(0), 4 * e, msg: "auto-base: kanji-kana は仮名も親文字")
  let rt3 = s => { show: ja-ruby-text.with(kind: "group"); s }
  // 紫陽花（3 字 = 3em）に注音あじさい（4 字 = 2em）：注音のほうが短いので
  // 注音側を 2:1 で広げて親文字の長さにそろえる（JLReq 3.3.6）。親文字の幅は 3em のまま。
  assert-near-pt(vmeasure(rt3[｜紫陽花《あじさい》]).at(0), 3 * e, msg: "kind: group は熟字訓をそのままグループルビ")

  // —— 段落字下げ（JLReq 3.5.1）：竖排下 = 列首缩进一格 ——
  // （外层是 first-line-indent: 0em，所以这里在作用域里重新打开）
  let ind = {
    set par(first-line-indent: (amount: 1em, all: true))
    [あ] + parbreak() + [い]
  }
  assert-near-pt(vmeasure(ind).at(0), 2 * e, msg: "段落字下げ：2 段目以降は列首 1 字下げ")

  // —— 約物（JLReq 3.1.2 / 3.1.5 / 3.1.9）——
  // 行中：句読点・括弧類は全角（字幅半角 + 二分アキ）
  assert-near-pt(vmeasure([あ。ああああああああ]).at(0), 10 * e, msg: "行中の句点：全角扱い（後ろ二分アキ）")
  assert-near-pt(vmeasure([あ」ああああああああ]).at(0), 10 * e, msg: "行中の終わり括弧：全角扱い")
  assert-near-pt(vmeasure([あ「ああああああああ]).at(0), 10 * e, msg: "行中の始め括弧：全角扱い（前二分アキ）")
  assert-near-pt(vmeasure([あ・ああああああああ]).at(0), 10 * e, msg: "行中の中点：全角扱い（前後四分アキ）")
  // 行頭：始め括弧類は天付き（前の二分アキを詰める、JLReq 3.1.5 ①）
  assert-near-pt(vmeasure([「あああああああああ]).at(0), 9.5 * e, msg: "行頭の始め括弧：天付き")
  // 行末：読点・終わり括弧はベタ組（JIS X 4051）。句点は JIS X 4051 では二分アキ必須だが、
  // 現状はベタ組（JLReq 3.1.9 は「行の調整処理の詰める場合の対象にしてベタ組としてもよい」
  // とする）。値は記録だけして断定しない（docs/preset-ja.md「既知の限界」参照）。
  assert-near-pt(vmeasure([あああああああああ、]).at(0), 9.5 * e, msg: "行末の読点：ベタ組")
  assert-near-pt(vmeasure([あああああああああ」]).at(0), 9.5 * e, msg: "行末の終わり括弧：ベタ組")
  measure-log("tail-kuten", vmeasure([あああああああああ。]))
  measure-log("tail-nakaguro", vmeasure([あああああああああ・]))
  measure-log("head-toten", vmeasure([、あああああああああ]))

  // —— ノンブル ——
  // typst 的 numbering 支持漢数字「一」（全角数字「１」不支持）。
  measure-log("num-kanji", repr(counter(page).display("一")))
  measure-log("num-kanji-12", repr(counter(page).display("一、2")))
  measure-log("num-roman", repr(counter(page).display("i")))
}
