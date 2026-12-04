// 港台繁體預設（`presets/tw.typ`）的排印斷言。
//
// 斷言失敗 = 編譯失敗。量測結果用 `measure-log` 寫成 metadata，可用
// `typst query tests/tw.typ "<tategaki-measure>"` 讀出來。
//
// 坐標系（豎排）：`measure` 的 width = 沿行方向（頁面上向下），height = 行厚
// （頁面上自右向左的列寬）；頁面右 = 轉置 `-y`，頁面左 = `+y`。
// 頁面座標：`location().position()` 的 `x` 向右、`y` 向下。
//
// `side-note` / `emphasis-mark` 回傳的是 `context` 元素（沒有可讀的 `body` 欄位），
// 所以「注音在右、字號 1/2」這類不能靠 `measure` 看到的性質，改用放進文件裡的
// `metadata` 標籤 + `query(<label>).first().location().position()` 驗證。
#import "../core.typ": side-note, side-line, upright, tcy, tcy-rule
#import "../presets/tw.typ": (
  tw-punct-marks, tw-punct-upright, tw-punct-rotated, tw-punct-ink,
  tw-punct-target, tw-punct-shifts, tw-punct-shifts-for, tw-punct-shift,
  tw-xian, tw-siming, tw-shuming, tw-zhuozhong, tw-quandian,
  tw-bopomofo, tw-bopomofo-reading, tw-zhuyin, tw-tone-marks,
  tw-heading, tw-heading-sizes, tw-leading, tw-latin-gap,
  tw-figure, tw-image, tw-tcy-latin, tw-book,
)
#import "common.typ": *

#set page(paper: "a5", margin: 15mm)
#set text(font: "Noto Serif CJK TC", size: 10pt, dir: ttb, lang: "zh", region: "TW")
#set par(leading: 5pt, spacing: 5pt, first-line-indent: 0pt, justify: false)

/// 在 `measure` 的內容塊裡裝一條 show rule 再量（code block 裡的 `show` 會讓區塊變成內容）。
#let measured(rule, body) = vmeasure({
  show: rule
  body
})

// ─────────────────────────────────────────────────────────────────────────────
// 1. 標點：27 個標點的朝向與位置規則
// ─────────────────────────────────────────────────────────────────────────────
#context {
  let em = em()

  // 1.1 27 個標點都在表裡
  let all = tw-punct-marks.values().flatten()
  assert-eq(all.len(), 27, msg: "27 個標點")
  assert-eq(all.sorted(), all.sorted().dedup(), msg: "標點不重複")

  // 1.2 每個標點在行中都與正立字同厚（1em）、佔一格（1em）：
  //     寫成「田 X 田」是為了讓標點落在行中，不觸發行首行末約物的壓縮。
  let plain = vmeasure[字]
  assert-near-pt(plain.at(0), em, msg: "正立字沿行長度")
  assert-near-pt(plain.at(1), em, msg: "正立字行厚")
  for c in all {
    let m = vmeasure[田#(c)田]
    assert-near-pt(m.at(0), 3 * em, msg: "標點 " + c + " 沿行長度（行中不壓縮）")
    assert-near-pt(m.at(1), em, msg: "標點 " + c + " 行厚（與正立字同厚）")
  }

  // 1.3 行首的開括號、行末的閉括號各被壓掉半個字（CLReq 6.3.2 行首行末約物）
  assert-near-pt(vmeasure[「田].at(0), 1.5 * em, msg: "行首開引號壓半格")
  assert-near-pt(vmeasure[田」].at(0), 1.5 * em, msg: "行末閉引號壓半格")
  assert-near-pt(vmeasure[（田].at(0), 1.5 * em, msg: "行首開括號壓半格")
  assert-near-pt(vmeasure[田）].at(0), 1.5 * em, msg: "行末閉括號壓半格")
  assert-near-pt(vmeasure[《田].at(0), 1.5 * em, msg: "行首書名號壓半格")
  assert-near-pt(vmeasure[田》].at(0), 1.5 * em, msg: "行末書名號壓半格")

  // 1.4 點號在 CNS 風格下不做行首行末壓縮、也不做連續約物壓縮
  assert-near-pt(vmeasure[田。].at(0), 2 * em, msg: "CNS：行末句號不壓縮")
  assert-near-pt(vmeasure[。田].at(0), 2 * em, msg: "CNS：行首句號不壓縮")
  assert-near-pt(vmeasure[田。」].at(0), 2.5 * em, msg: "CNS：連續約物不壓縮（只有行末的」壓半格）")

  // 1.5 直排時必須保持直立的點號（CLReq 2.1.2「直、橫排方向一致」、A.5：：；不旋轉）
  assert-eq(tw-punct-upright, ("：", "；"), msg: "直立點號清單")

  // 1.6 CLReq A.5：直排時右旋 90° 的標點
  for c in ("「", "」", "『", "』", "（", "）", "［", "］", "｛", "｝", "《", "》", "〈", "〉", "—", "…", "－", "﹏", "＿") {
    assert-true(tw-punct-rotated.contains(c), msg: "A.5 右旋：" + c)
  }
  for c in ("。", "，", "、", "；", "：", "？", "！", "．", "・", "／") {
    assert-true(not tw-punct-rotated.contains(c), msg: "A.5 不旋轉：" + c)
  }

  // 1.7 兩種風格的目標位置與位移表
  assert-eq(tw-punct-target("centered", 0.3, 0.3), (0.0, 0.0), msg: "centered 目標 = 字面正中")
  let corner = tw-punct-target("corner", 0.3, 0.3)
  assert-true(calc.abs(corner.at(0) - (0.5 - 0.08 - 0.15)) < 0.0001, msg: "corner 目標 x")
  assert-true(calc.abs(corner.at(1) + (0.5 - 0.08 - 0.15)) < 0.0001, msg: "corner 目標 y")
  // Noto Serif CJK TC 的點號本來就居中：centered 幾乎不用動，corner 要往行首（頁面上）與頁面右移
  let s-center = tw-punct-shifts-for(tw-punct-ink.noto, style: "centered")
  let s-corner = tw-punct-shifts-for(tw-punct-ink.noto, style: "corner")
  for c in tw-punct-marks.stop {
    let d = s-center.at(c)
    assert-true(calc.abs(d.at(0)) < 0.15 and calc.abs(d.at(1)) < 0.15, msg: "noto centered 位移應很小：" + c)
    let e = s-corner.at(c)
    assert-true(e.at(0) < 0, msg: "corner：dx 應為負（往行首／頁面上）：" + c)
    assert-true(e.at(1) < 0, msg: "corner：dy 應為負（往頁面右）：" + c)
  }
  // 向量表與 `tw-punct-shifts` 一致
  assert-eq(tw-punct-shifts.noto, s-center, msg: "tw-punct-shifts = centered 位移表")
  // 舊式 API：直接給 (dx, dy) 位移表
  assert-eq(tw-punct-shifts-for(("。": (0.1, 0.2)), style: "centered").at("。"), (0.1, 0.2), msg: "舊式位移表")

  // 1.8 `tw-punct-shift` 只挪字形、不改佔位寬度。位移表裡只有**點號**與間隔號
  // （引號、括號交給字體的 `vert` 字形），所以 `田。」` 仍是 2.5 格：
  // 句號盒化後佔整格（1 格），行末的 」 照樣被內核壓半格。
  let with-shift = measured(tw-punct-shift.with(font: "noto", style: "centered"), [田。」])
  assert-near-pt(with-shift.at(0), 2.5 * em, msg: "punct-shift：點號佔位不變，」 仍被內核壓半格")
  let with-corner = measured(tw-punct-shift.with(font: "noto", style: "corner"), [田。」])
  assert-near-pt(with-corner.at(0), 2.5 * em, msg: "corner：佔位同樣不變")
  // 標點不會被擠到下一列（`move` 是塊級元素，不包盒子就會斷列）。
  let nobreak = measured(tw-punct-shift.with(font: "noto", style: "centered"), [田。甲])
  assert-near-pt(nobreak.at(0), 3 * em, msg: "punct-shift：標點仍在同一列")

  measure-log("punct", (em: em, stop: tw-punct-marks.stop, noto-centered: s-center.at("。"), noto-corner: s-corner.at("。")))
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. 專名號 / 私名號 / 書名號
// ─────────────────────────────────────────────────────────────────────────────
#context {
  let em = em()

  // 2.1 `tw-xian` 走 `side-line(side: "left")` = `overline`（豎排下畫在列的左側），
  //     不改變佔位、不撐厚行
  let x = tw-xian[專名]
  assert-eq(repr(x.func()), repr(overline), msg: "tw-xian 應是 overline（左線）")
  assert-near(x.offset, 0.12em, tol: 0.001em, msg: "tw-xian 的線距")
  assert-near-pt(vmeasure(x).at(0), 2 * em, msg: "專名號不改沿行長度")
  assert-near-pt(vmeasure(x).at(1), em, msg: "專名號不撐厚行")
  assert-eq(repr(tw-siming[私名].func()), repr(overline), msg: "tw-siming 應是 overline")
  assert-eq(repr(tw-siming(double: true)[私名].func()), repr(overline), msg: "雙線外層應是 overline")
  assert-near-pt(vmeasure(tw-siming(double: true)[私名]).at(1), em, msg: "雙線不撐厚行")
  assert-eq(repr(side-line[傍線].func()), repr(overline), msg: "side-line(left) = overline")
  assert-eq(repr(side-line(side: "right")[傍線].func()), repr(underline), msg: "side-line(right) = underline")

  // 2.2 行間線可跨列斷開：3em 寬的盒子裡「田田專名田田」，
  //     可斷的 overline 排成 2 行（2em + 行間 5pt），不可斷的盒子會排成 3 行
  let wrap-xian = vmeasure(box(width: 3em, height: auto)[田田#tw-xian[專名]田田])
  assert-near-pt(wrap-xian.at(1), 2 * em + 5, msg: "專名號應可跨列斷開（2 行）")
  let wrap-box = vmeasure(box(width: 3em, height: auto)[田田#box[專名]田田])
  assert-near-pt(wrap-box.at(1), 3 * em + 10, msg: "對照：不可斷的盒子是 3 行")

  // 2.3 書名號甲式（波浪線）：逐字簇盒子，同樣可跨列斷開、不撐厚行
  let sh = tw-shuming[書名]
  assert-near-pt(vmeasure(sh).at(0), 2 * em, msg: "書名號不改沿行長度")
  assert-near-pt(vmeasure(sh).at(1), em, msg: "書名號不撐厚行")
  let wrap-shu = vmeasure(box(width: 3em, height: auto)[田田#tw-shuming[專名]田田])
  assert-near-pt(wrap-shu.at(1), 2 * em + 5, msg: "書名號應可跨列斷開（2 行）")

  // 2.4 專名號長度與文字外框一致（CLReq 5.6.1；相鄰專名的縮短由使用者自行處理）
  assert-near-pt(vmeasure(tw-xian[孔子]).at(0), 2 * em, msg: "專名號長度與文字外框一致")

  measure-log("lines", (wrap-xian: wrap-xian, wrap-box: wrap-box, wrap-shu: wrap-shu))
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. 注音
// ─────────────────────────────────────────────────────────────────────────────
#context {
  let em = em()

  // 3.1 注音不撐厚行；group 注音在注文比基字長時按 2:1 規則撐開基字，
  //     所以只斷言「不撐厚行」與「沿行長度 ≥ 基字」；逐字注音用 `tw-zhuyin` 不撐開
  let b = tw-bopomofo("中文", "ㄓㄨㄥ ㄨㄣˊ")
  assert-true(vmeasure(b).at(0) >= 2 * em, msg: "注音不改基字佔位（2:1 規則只會撐開）")
  assert-near-pt(vmeasure(b).at(1), em, msg: "注音不撐厚行")
  // 3.2 注音字號 = 1/2：單字 + 三個注音符號時，注文（3 × 1/2 em）比基字（1em）長，
  //     2:1 規則把盒子撐到注文的長度 1.5em（`size: 1em` 時會是 3em）
  assert-near-pt(vmeasure(tw-bopomofo("中", "ㄓㄨㄥ")).at(0), 1.5 * em, msg: "注音字號應為 1/2（三個符號 1.5em）")
  assert-near-pt(vmeasure(tw-bopomofo("中", "ㄓㄨㄥ", size: 1em)).at(0), 3 * em, msg: "size: 1em 時是 3em")

  // 3.2 聲調組字串（教育部《國語注音符號手冊》調號說明表）
  assert-eq(tw-bopomofo-reading(("ㄓㄨㄥ", "ㄨㄣ"), tones: (1, 2)), "ㄓㄨㄥ ㄨㄣˊ", msg: "二聲在音節後")
  assert-eq(tw-bopomofo-reading(("ㄕㄤ", "ㄕㄥ"), tones: (3, 4)), "ㄕㄤˇ ㄕㄥˋ", msg: "三四聲在音節後")
  assert-eq(tw-bopomofo-reading("ㄉㄜ", tones: 5), "˙ㄉㄜ", msg: "輕聲在音節前")
  assert-eq(tw-bopomofo-reading("ㄧㄣ", tones: 1), "ㄧㄣ", msg: "陰平不標")
  assert-eq(tw-tone-marks.at("1"), "", msg: "陰平無調號")

  // 3.3 `tw-zhuyin`：每個字一個盒子，不撐開基字、不撐厚行
  let z = tw-zhuyin("中", ("ㄓㄨㄥ",), tones: (2,))
  assert-near-pt(vmeasure(z).at(0), em, msg: "tw-zhuyin 不改基字佔位")
  assert-near-pt(vmeasure(z).at(1), em, msg: "tw-zhuyin 不撐厚行")
  let z2 = tw-zhuyin("中文", ("ㄓㄨㄥ", "ㄨㄣ"), tones: (1, 2))
  assert-near-pt(vmeasure(z2).at(0), 2 * em, msg: "多字注音佔位")
  assert-near-pt(vmeasure(z2).at(1), em, msg: "多字注音不撐厚行")
  let z5 = tw-zhuyin("的", ("ㄉㄜ",), tones: (5,))
  assert-near-pt(vmeasure(z5).at(0), em, msg: "輕聲注音佔位")
  assert-near-pt(vmeasure(z5).at(1), em, msg: "輕聲注音不撐厚行")

  measure-log("bopomofo", (group: vmeasure(b), mono: vmeasure(z2)))
}

// 3.4 注音在字**右**：`side-note` 把注音層 `place` 到盒外（不進 `measure`），
//     所以位置只能看樣張（`examples/tw.typ` 第 5 頁）；這裡只量基字標籤與注音標籤的相對位置，
//     確認注音層確實被放到基字右側（頁面 x 較大）而不是左側。
#metadata("base") <b-base>
#tw-bopomofo("中文", [#metadata("n1") <b-n1> ㄓㄨㄥ])
#context {
  let p-base = query(<b-base>).first().location().position()
  let p1 = query(<b-n1>).first().location().position()
  assert-true(p1.x > p-base.x, msg: "注音應在基字右側（頁面 x 較大）")
  measure-log("bopomofo-pos", (base: (to-pt(p-base.x), to-pt(p-base.y)), n1: (to-pt(p1.x), to-pt(p1.y))))
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. 標題占行
// ─────────────────────────────────────────────────────────────────────────────
#context {
  let em = em()
  let leading = to-pt(tw-leading())
  assert-near(leading, 5, tol: 0.05, msg: "tw-leading 量到的行間")

  // 4.1 單行標題占三行（CLReq 7.1.3「單行標題占三行」）
  let h1 = vmeasure(box(width: 20em, height: auto)[#tw-heading(level: 1)[標題]])
  assert-near-pt(h1.at(1), 3 * (em + 5) - 5, msg: "單行標題占三行")
  // 4.2 雙行標題占五行
  let h2 = vmeasure(box(width: 6em, height: auto)[#tw-heading(level: 1)[標題標題標題標]])
  assert-near-pt(h2.at(1), 5 * (em + 5) - 5, msg: "雙行標題占五行")
  // 4.3 明確指定行數
  let h3 = vmeasure(box(width: 20em, height: auto)[#tw-heading(level: 2, lines: 4)[標題]])
  assert-near-pt(h3.at(1), 4 * (em + 5) - 5, msg: "lines: 4")
  // 4.4 占位與 line-pitch 一致：標題 + 正文，後面的行仍在格子上
  let h4 = vmeasure(box(width: 20em, height: auto)[#tw-heading(level: 1)[標題]正文])
  assert-near-pt(h4.at(1), 3 * (em + 5) - 5 + 5 + em, msg: "標題後的正文行位置不變")
  // 4.5 字級倍率（CLReq 7.1.3.2：正文 9pt、小標 10pt、中標 12pt、大標 14pt）
  assert-true(calc.abs(tw-heading-sizes.at("1") - 14 / 9) < 0.0001, msg: "大標字級")
  assert-true(calc.abs(tw-heading-sizes.at("2") - 12 / 9) < 0.0001, msg: "中標字級")
  assert-true(calc.abs(tw-heading-sizes.at("3") - 10 / 9) < 0.0001, msg: "小標字級")

  measure-log("heading", (h1: h1, h2: h2, h3: h3, h4: h4))
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. 中西文間距
// ─────────────────────────────────────────────────────────────────────────────
#context {
  let em = em()

  // 5.1 內核自動間距（1/4 em，CLReq 2.1.3）
  assert-near-pt(vmeasure([字A]).at(0), 2.25 * em, msg: "內核自動 1/4 em")
  // 5.2 `tw-latin-gap` 預設 1/4 em，與內核一致
  let g25 = measured(tw-latin-gap.with(amount: 0.25em), [字A])
  assert-near-pt(g25.at(0), 2.25 * em, msg: "tw-latin-gap 0.25em")
  // 5.3 自訂間距
  let g50 = measured(tw-latin-gap.with(amount: 0.5em), [字A])
  assert-near-pt(g50.at(0), 2.5 * em, msg: "tw-latin-gap 0.5em")
  // 5.4 數字也算、西文在後也算
  let g1 = measured(tw-latin-gap.with(amount: 0.25em), [字1])
  assert-near-pt(g1.at(0), 2.25 * em, msg: "漢字與數字")
  let g2 = measured(tw-latin-gap.with(amount: 0.25em), [A字])
  assert-near-pt(g2.at(0), 2.25 * em, msg: "西文與漢字")
  // 5.5 `amount: auto` 不裝規則（沿用內核）
  let ga = measured(tw-latin-gap.with(amount: auto), [字A])
  assert-near-pt(ga.at(0), 2.25 * em, msg: "auto 沿用內核")
  // 5.6 行首行尾不插（weak 空白在行邊界收掉）：1em 寬的盒子裡「字A」排成兩行
  let gwrap = measured(tw-latin-gap.with(amount: 0.25em), box(width: 1em, height: auto)[字A])
  assert-near-pt(gwrap.at(1), 2 * em + 5, msg: "行尾的間距應收掉（兩行）")

  measure-log("latin-gap", (g25: g25, g50: g50, gwrap: gwrap))
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. 正立圖表
// ─────────────────────────────────────────────────────────────────────────────
#context {
  let em = em()

  // 6.1 圖表內容正立：4em × 2em 的盒子轉正後，沿行 2em、厚 4em（寬高互換）
  let f = vmeasure(tw-figure(box(width: 4em, height: 2em)[圖]))
  assert-near-pt(f.at(0), 2 * em, msg: "正立圖表沿行長度 = 原高度")
  assert-near-pt(f.at(1), 4 * em, msg: "正立圖表行厚 = 原寬度")
  // 6.2 `tw-image`：`width` 是頁面上的寬度（橫跨幾列）
  let img = vmeasure(tw-image("../bench/figs/bench-p1-side-by-side.png", width: 4em))
  assert-near-pt(img.at(1), 4 * em, msg: "圖片頁面寬度 = 行厚")
  assert-true(img.at(0) > 0, msg: "圖片沿行長度 > 0")

  measure-log("figure", (fig: f, image: img))
}

// 6.3 標題在圖的右側 / 左側（CLReq 2.1.2）：用兩個 marker 的頁面 x 座標判斷
#tw-figure(
  box(width: 4em, height: 2em)[#metadata("fig") <m-fig> 圖],
  caption: [#metadata("cap") <m-cap> 圖一],
  caption-side: "right",
)
#tw-figure(
  box(width: 4em, height: 2em)[#metadata("fig") <m-fig> 圖],
  caption: [#metadata("cap") <m-cap> 圖一],
  caption-side: "left",
)
#context {
  let figs = query(<m-fig>).map(e => e.location().position())
  let caps = query(<m-cap>).map(e => e.location().position())
  assert-eq(figs.len(), 2, msg: "兩個圖表 marker")
  assert-true(caps.at(0).x > figs.at(0).x, msg: "caption-side: right → 標題在圖的右側（頁面 x 較大）")
  assert-true(caps.at(1).x < figs.at(1).x, msg: "caption-side: left → 標題在圖的左側")
  measure-log("figure-side", (fig-right: to-pt(figs.at(0).x), cap-right: to-pt(caps.at(0).x), fig-left: to-pt(figs.at(1).x), cap-left: to-pt(caps.at(1).x)))
}

// ─────────────────────────────────────────────────────────────────────────────
// 7. 著重號 / 圈點
// ─────────────────────────────────────────────────────────────────────────────
#context {
  let em = em()

  // 7.1 著重號：不改佔位、不撐厚行；`str` 與內容塊寫法結果相同
  let z = tw-zhuozhong[重要]
  assert-near-pt(vmeasure(z).at(0), 2 * em, msg: "著重號不改佔位")
  assert-near-pt(vmeasure(z).at(1), em, msg: "著重號不撐厚行")
  assert-eq(vmeasure(tw-zhuozhong("重要")), vmeasure(z), msg: "str 與內容塊寫法一致")
  // 7.2 圈點：位置與大小同著重號
  let q = tw-quandian[圈點]
  assert-near-pt(vmeasure(q).at(0), 2 * em, msg: "圈點不改佔位")
  assert-near-pt(vmeasure(q).at(1), em, msg: "圈點不撐厚行")
  assert-eq(vmeasure(tw-quandian("圈點")), vmeasure(q), msg: "str 與內容塊寫法一致")

  measure-log("emphasis", (zhuozhong: vmeasure(z), quandian: vmeasure(q)))
}

// ─────────────────────────────────────────────────────────────────────────────
// 8. 縦中横
// ─────────────────────────────────────────────────────────────────────────────
#context {
  let em = em()

  // 8.1 `tcy` 嚴格 1zw × 1zw
  let t = vmeasure(tcy[38])
  assert-near-pt(t.at(0), em, msg: "tcy 沿行 1zw")
  assert-near-pt(t.at(1), em, msg: "tcy 行厚 1zw")
  let t4 = vmeasure(tcy[2026])
  assert-near-pt(t4.at(0), em, msg: "tcy 四位數也縮到 1zw")
  assert-near-pt(t4.at(1), em, msg: "tcy 四位數行厚 1zw")

  // 8.2 `tw-book` 的 2–3 位數字自動縦中横，前後各留 1/4 em（`tcy-rule(gap:)`）
  let a = measured(tcy-rule.with(enable: true, digits: 3, min-digits: 2, gap: 0.25em), [西元38年])
  assert-near-pt(a.at(0), 4 * em + 0.5 * em, msg: "38 做縦中横 + 前後各 1/4 em")
  let b = measured(tcy-rule.with(enable: true, digits: 3, min-digits: 2, gap: 0.25em), [西元2026年])
  assert-true(b.at(0) > a.at(0), msg: "四位數不做縦中横（側排）")
  let c = measured(tcy-rule.with(enable: true, digits: 3, min-digits: 2, gap: 0pt), [西元38年])
  assert-near-pt(c.at(0), 4 * em, msg: "gap: 0pt 時前後不留")

  // 8.3 西文縮寫逐字母正立（CLReq 2.1.3）：兩個字母佔 2em、1em 厚
  let p = vmeasure(tw-tcy-latin[PC])
  assert-near-pt(p.at(0), 2 * em, msg: "縮寫逐字母正立（每字母 1em）")
  assert-near-pt(p.at(1), em, msg: "縮寫行厚 1em")
  assert-eq(vmeasure(tw-tcy-latin("PC")), p, msg: "str 與內容塊寫法一致")
  // 對照：側排的 PC 只有約 1.2em
  let side = vmeasure[PC]
  assert-true(side.at(0) < 2 * em, msg: "側排的 PC 較短")

  measure-log("tcy", (tcy38: t, with-gap: a, no-gap: c, latin: p, side: side))
}

// ─────────────────────────────────────────────────────────────────────────────
// 9. 避頭尾（CLReq 6.1.1）
// ─────────────────────────────────────────────────────────────────────────────
// 9.1 閉括號不得出現在行首：2em 寬的盒子裡「田田」田」。
//     行首禁則生效時 」不能獨自起一行 → 斷成「田 / 田」 / 田」三行（3em + 2 × 行間）；
//     不生效時是「田田 / 」田」兩行（2em + 行間）。
#context {
  let em = em()
  let k1 = vmeasure(box(width: 2em, height: auto)[田田」田])
  assert-near-pt(k1.at(1), 3 * em + 10, msg: "閉括號不得在行首（應排成三行）")
  // 9.2 點號同樣不得在行首（CLReq 6.1.1「基本處理」：點號、結束引號、結束括號、結束書名號、
  //     連接號、間隔號、分隔號不能出現在一行的開頭）：「田田。田」排成「田 / 田。 / 田」三行
  let k2 = vmeasure(box(width: 2em, height: auto)[田田。田])
  assert-near-pt(k2.at(1), 3 * em + 10, msg: "句號不得在行首（應排成三行）")
  measure-log("kinsoku", (closing: k1, period: k2))
}

// ─────────────────────────────────────────────────────────────────────────────
// 10. 行距（`tw-book(spread:)`）
// ─────────────────────────────────────────────────────────────────────────────
#pagebreak()
#{
  show: tw-book.with(paper: "a5", chars-per-line: 10, lines: 5, spread: "single", font: ("Noto Serif CJK TC",), punct: none, tcy: false)
  context {
    let m = vmeasure(box(width: 1em, height: auto)[田田])
    assert-near-pt(m.at(1), 2 * 10 + 5, msg: "單面裝 1.5zw：兩行厚 25pt")
    measure-log("spread-single", m)
  }
}
#pagebreak()
#{
  show: tw-book.with(paper: "a5", chars-per-line: 10, lines: 5, spread: "double", font: ("Noto Serif CJK TC",), punct: none, tcy: false)
  context {
    let m = vmeasure(box(width: 1em, height: auto)[田田])
    assert-near-pt(m.at(1), 2 * 10 + 6.25, msg: "雙面裝 1.625zw：兩行厚 26.25pt")
    measure-log("spread-double", m)
  }
}

