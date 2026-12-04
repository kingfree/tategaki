// 古籍预设的排印断言。
//
// 约定：断言失败就 `panic`，编译不过 = 测试不过（见 `tests/common.typ`）。
// 量测结果用 `measure-log` 写成 metadata，`typst query <file> "<tategaki-measure>"` 读出。
//
// 编译：
//   typst compile tests/guji.typ --root <tategaki> --font-path <tategaki>/bench/fonts \
//     --font-path <fonts-local>
//
// 测的东西：
//  1. 几何模型：正文区宽 = 列数 × 行送 − 行间、高 = 每列字数 × 字号；页边距与版框自洽。
//  2. 界行与列位对齐：界行格心 = 列心（逐列）。
//  3. 版框与正文区对齐：版框内缘 = 正文区 ± 行间/2（+ 版心宽）。
//  4. `margin: auto` 时内核排出的第一列右缘 = 正文区右缘；列距 = 行送。
//  5. 回归：夹注 / 眉批 / 旁批 / 句读 / 着重圈 / 訓点 / 侧线 / 校勘符号都不撑厚行
//     （整行厚度仍是 1em，下一列仍在行送网格上）。
//  6. 行内盒厚度 = 1em；句读 / 眉批 / 旁批不占行内位置。
//  7. 汉数字、印式尺寸、抬頭、牌记、`guji-abs`、印泥色、版框各型的几何。
//  8. 版心位置按奇偶页镜像。
//
// 量列位用**段落分隔**（不是 `\`）：`here().position().x` 在段首等于该列的右缘（行顶），
// 换行之后会带上「行间 + 半个字」的偏移（实测 1.3em）。每个小节前 `pagebreak()`，
// 让它从页首第 0 列起。

#import "../presets/guji.typ": *
#import "../core.typ": inline-note
#import "common.typ": *

#let P = (size: 12pt, chars-per-line: 20, lines: 8, line-pitch: 1.8, banxin-width: 1.5)
#let PAGE = (148mm, 210mm)
#let G = guji-geometry(
  size: P.size,
  chars-per-line: P.chars-per-line,
  lines: P.lines,
  line-pitch: P.line-pitch,
  banxin-width: P.banxin-width,
  frame-gap: 1.5pt,
  page: PAGE,
)

#show: guji-book.with(
  paper: PAGE,
  font-size: P.size,
  chars-per-line: P.chars-per-line,
  lines: P.lines,
  line-pitch: P.line-pitch,
  banxin-width: P.banxin-width,
  paper-color: white,
)

// ── 1. 几何模型 ────────────────────────────────────────────────
#context {
  // 正文区宽 = 列数 × 行送 − 行间
  assert-near(G.w, P.lines * G.pitch - G.lead, msg: "正文区宽 = 列数 × 行送 − 行间")
  assert-near(G.lead, G.pitch - G.size, msg: "行间 = 行送 − 字号")
  assert-near(G.pitch, P.line-pitch * P.size, msg: "行送 = line-pitch × 字号")
  // 正文区高 = 每列字数 × 字号
  assert-near(G.h, P.chars-per-line * P.size, msg: "正文区高 = 每列字数 × 字号")
  assert-true(G.margin.top > G.margin.bottom, msg: "天头大于地脚")
  // 流式区域（正文区）在页面上的宽高 = 页面 − 页边距
  assert-near(G.pw - G.margin.inside - G.margin.outside, G.w, msg: "流式区域宽 = 页宽 − 内外页边距")
  assert-near(G.ph - G.margin.top - G.margin.bottom, G.h, msg: "流式区域高 = 页高 − 上下页边距")
  // 版框宽 = 列数 × 行送 + 版心宽 + 两侧内外线间距；版框高 = 正文区高 + 上下留白 + 内外线间距
  assert-near(G.frame-w, P.lines * G.pitch + G.bw + 3pt, msg: "版框宽 = 列数 × 行送 + 版心宽 + 两侧内外线间距")
  assert-near(G.frame-h, G.h + 3pt, msg: "版框高 = 正文区高 + 上下内外线间距")
  measure-log("geometry", (
    w: to-pt(G.w),
    h: to-pt(G.h),
    pitch: to-pt(G.pitch),
    lead: to-pt(G.lead),
    bw: to-pt(G.bw),
    frame-w: to-pt(G.frame-w),
    frame-h: to-pt(G.frame-h),
    margin: (
      top: to-pt(G.margin.top),
      bottom: to-pt(G.margin.bottom),
      inside: to-pt(G.margin.inside),
      outside: to-pt(G.margin.outside),
    ),
  ))
}

// ── 2. 界行与列位对齐 ──────────────────────────────────────────
#context {
  let f = guji-frame-now(G)
  assert-eq(f.n, P.lines, msg: "界行格数 = 列数")
  // 第 k 条界行线在 xr − k × 行送；第 k 列字面框的中心在 text-right − k × 行送 − 字号/2。
  // 界行格（线 k 与线 k+1 之间）的中心 = 线 k − 行送/2，应当正好等于列心。
  for k in range(0, f.n) {
    let cell-center = (f.xr - k * G.pitch) - G.pitch / 2
    let col-center = f.text-right - k * G.pitch - G.size / 2
    assert-near(cell-center, col-center, msg: "界行格心 = 列心（第 " + str(k) + " 列）")
  }
  measure-log("frame", (
    side: f.side,
    xr: to-pt(f.xr),
    xl: to-pt(f.xl),
    fx0: to-pt(f.fx0),
    fx1: to-pt(f.fx1),
    fy0: to-pt(f.fy0),
    fy1: to-pt(f.fy1),
    text-right: to-pt(f.text-right),
    text-left: to-pt(f.text-left),
  ))
}

// ── 3. 版框与正文区对齐 ────────────────────────────────────────
#context {
  let f = guji-frame-now(G)
  // 界行线在行间的正中：第 0 列的右格线 = 正文区右缘 + 行间/2。
  assert-near(f.xr, f.text-right + G.lead / 2, msg: "第 0 列右格线 = 正文区右缘 + 行间/2")
  assert-near(f.xl, f.text-left - G.lead / 2, msg: "最后一列左格线 = 正文区左缘 − 行间/2")
  // 版框内缘：上下 = 正文区上下；左右 = 列格 ± 版心宽（版心在书口侧）。
  assert-near(f.fy0, f.text-top, msg: "版框内缘上边 = 正文区上边")
  assert-near(f.fy1, f.text-bottom, msg: "版框内缘下边 = 正文区下边")
  if f.side == "left" {
    assert-near(f.fx0, f.xl - f.bw, msg: "版心在左：版框内缘左边 = 左格线 − 版心宽")
    assert-near(f.fx1, f.xr, msg: "版心在左：版框内缘右边 = 右格线")
  } else {
    assert-near(f.fx0, f.xl, msg: "版心在右：版框内缘左边 = 左格线")
    assert-near(f.fx1, f.xr + f.bw, msg: "版心在右：版框内缘右边 = 右格线 + 版心宽")
  }
}

// ── 4. margin: auto 时实际排出的列位 ───────────────────────────
#pagebreak()
#context {
  let f = guji-frame-now(G)
  let p = here().position()
  // 第 0 列的右缘（行顶）= 正文区右缘。
  assert-near(p.x, f.text-right, msg: "margin: auto：第 0 列右缘 = 正文区右缘")
  assert-near(p.y, f.text-top, msg: "margin: auto：第 0 列起点 = 正文区上边")
  measure-log("line0", (x: to-pt(p.x), y: to-pt(p.y)))
}
甲乙丙丁

#context {
  let f = guji-frame-now(G)
  let p = here().position()
  assert-near(p.x, f.text-right - G.pitch, msg: "第 1 列右缘 = 第 0 列右缘 − 行送")
  measure-log("line1", (x: to-pt(p.x), y: to-pt(p.y)))
}
戊己庚辛

// ── 5. 回归：行内构件不撑厚行 ──────────────────────────────────
#pagebreak()
#context {
  let e = em()
  // 行内构件都在同一行里，这一行的**厚度**（`measure` 的 height）必须还是 1em；
  // 撑厚了的话，后面的列会整体偏离界行（旧夹注用 `stack` 时就是 1.5em）。
  assert-near-pt(vmeasure([甲#guji-jiazhu[一二三四][甲乙丙]乙]).at(1), e, msg: "夹注不撑厚行：整行厚度 = 1em")
  assert-near-pt(
    vmeasure([甲#guji-meipi[眉批]#guji-pangpi[旁批]#guji-judou-mark()#guji-quandian([乙], kind: "zhuozhong")#guji-kaeri([丙], mark: "レ")#guji-okuri([丁], "て")#guji-xian([戊])#guji-jiaochou-yanwen[己]#guji-jiaochou-wuzi[庚]#guji-jiaochou-daowen[辛壬]癸]).at(1),
    e,
    msg: "眉批 / 旁批 / 句读 / 着重圈 / 訓点 / 侧线 / 校勘符号都不撑厚行",
  )
}
// 夹注（两小列 + 括弧）在第 0 列里，下一段从第 1 列起。
甲#guji-jiazhu[一二三四][甲乙丙]乙

#context {
  let f = guji-frame-now(G)
  let p = here().position()
  assert-near(p.x, f.text-right - G.pitch, msg: "夹注不撑厚行：下一列仍在行送网格上")
  measure-log("after-jiazhu", (x: to-pt(p.x), y: to-pt(p.y)))
}
丙丁

// ── 6. 行内盒的尺寸 ────────────────────────────────────────────
#pagebreak()
#context {
  let e = em()
  // 夹注：厚 1em；沿行长度 = 2 个括弧（各 1em）+ 最长小列（4 字 × 0.5em）。
  let jz = vmeasure(guji-jiazhu([一二三四], [甲乙丙]))
  assert-near-pt(jz.at(1), e, msg: "夹注盒厚 = 1em")
  assert-near-pt(jz.at(0), 2 * e + 4 * 0.5 * e, msg: "夹注沿行长度 = 括弧 2 格 + 小列 2 格")
  // 无括弧变体。
  let jz2 = vmeasure(guji-jiazhu([一二三四], [甲乙丙], bracket: none))
  assert-near-pt(jz2.at(0), 4 * 0.5 * e, msg: "无括弧夹注沿行长度 = 小列长度")
  assert-near-pt(jz2.at(1), e, msg: "无括弧夹注盒厚 = 1em")
  // 句读标记：零宽、1em 厚。
  let jm = vmeasure(guji-judou-mark())
  assert-near-pt(jm.at(0), 0, msg: "句读标记不占行内位置")
  assert-near-pt(jm.at(1), e, msg: "句读标记盒厚 = 1em")
  // 眉批 / 旁批：零宽、1em 厚（批注本身在盒外）。
  let mp = vmeasure(guji-meipi([眉批]))
  assert-near-pt(mp.at(0), 0, msg: "眉批不占行内位置")
  assert-near-pt(mp.at(1), e, msg: "眉批盒厚 = 1em")
  let pp = vmeasure(guji-pangpi([旁批]))
  assert-near-pt(pp.at(0), 0, msg: "旁批不占行内位置")
  assert-near-pt(pp.at(1), e, msg: "旁批盒厚 = 1em")
  // 着重圈：逐字盒，沿行长度 = 文字长度。
  let qd = vmeasure(guji-quandian([不亦君子乎], kind: "zhuozhong"))
  assert-near-pt(qd.at(0), 5 * e, msg: "着重圈沿行长度 = 文字长度")
  assert-near-pt(qd.at(1), e, msg: "着重圈盒厚 = 1em")
  // 侧线：逐字盒，沿行长度 = 文字长度。
  let xn = vmeasure(guji-xian([論語]))
  assert-near-pt(xn.at(0), 2 * e, msg: "侧线沿行长度 = 文字长度")
  assert-near-pt(xn.at(1), e, msg: "侧线盒厚 = 1em")
  // 訓点：返り点 / 送り仮名不改变字的占位。
  let kr = vmeasure(guji-kaeri([學], mark: "レ"))
  assert-near-pt(kr.at(0), e, msg: "返り点不改变字的占位")
  assert-near-pt(kr.at(1), e, msg: "返り点盒厚 = 1em")
  let ok = vmeasure(guji-okuri([習], "なら"))
  assert-near-pt(ok.at(0), e, msg: "送り仮名不改变字的占位")
  assert-near-pt(ok.at(1), e, msg: "送り仮名盒厚 = 1em")
  // 脱文 / 阙文：每字一格。
  let tw = vmeasure(guji-jiaochou-tuowen(n: 2))
  assert-near-pt(tw.at(0), 2 * e, msg: "脱文每字一格")
  let qw = vmeasure(guji-que(n: 3))
  assert-near-pt(qw.at(0), 3 * e, msg: "阙文每字一格")
  measure-log("inline", (jz: jz, jz2: jz2, jm: jm, mp: mp, pp: pp, qd: qd, xn: xn, kr: kr, ok: ok, tw: tw, qw: qw))
}

// ── 7. 抬頭 / 牌记 / 印章 / guji-abs / 版框各型 ─────────────────
#context {
  let e = em()
  // 空格抬頭：行内空 n 格。
  assert-near-pt(vmeasure(guji-taitou(kind: "space")).at(0), e, msg: "空格抬頭 = 1 格")
  assert-near-pt(vmeasure(guji-taitou(kind: "space", n: 2)).at(0), 2 * e, msg: "空格抬頭 n=2 = 2 格")
  // 平抬：换列（自身零宽）。
  assert-near-pt(vmeasure(guji-taitou(kind: "line")).at(0), 0, msg: "平抬自身零宽")
  // 牌记：块级，厚度 = 列数 × 行送 + 两侧留白；沿行长度 = 最长列 + 上下留白。
  // 「一二三四」按 cols: 2 拆成两列，每列 2 字。
  let pj = vmeasure(guji-paiji("一二三四", cols: 2, size: 1em, line-pitch: 1.6, pad: 0.3em))
  assert-near-pt(pj.at(1), 2 * 1.6 * e + 2 * 0.3 * e, msg: "牌记厚度 = 列数 × 行送 + 两侧留白")
  assert-near-pt(pj.at(0), 2 * e + 2 * 0.3 * e, msg: "牌记沿行长度 = 最长列 + 上下留白")
  // 印式：姓名印 2cm 见方；字号印长边 1.6cm、一列；藏书印 2.4cm。
  let s1 = vmeasure(guji-seal("金剛經印", preset: "name"))
  assert-near-pt(s1.at(0), 2cm / 1pt, msg: "姓名印边长 2cm")
  assert-near-pt(s1.at(1), 2cm / 1pt, msg: "姓名印边长 2cm（厚）")
  let s2 = vmeasure(guji-seal("元晦", preset: "zi"))
  assert-near-pt(s2.at(1), 1.6cm / 1pt, msg: "字号印长边 1.6cm")
  assert-near-pt(s2.at(0), 0.8cm / 1pt, msg: "字号印短边 = 长边 / 2")
  // 藏书印「般若波羅蜜」5 字 2 列 → 3 行，每格 0.8cm，印面 1.6cm × 2.4cm。
  let s3 = vmeasure(guji-seal("般若波羅蜜", preset: "cang"))
  assert-near-pt(s3.at(0), 1.6cm / 1pt, msg: "藏书印宽 = 2 列 × 0.8cm")
  assert-near-pt(s3.at(1), 2.4cm / 1pt, msg: "藏书印高 = 3 行 × 0.8cm")
  // guji-abs：相对长度按当前字号解析，绝对长度原样。
  assert-near(guji-abs(0.5em), 0.5 * text.size, msg: "guji-abs(0.5em) = 0.5 × 字号")
  assert-near(guji-abs(6pt), 6pt, msg: "guji-abs(6pt) = 6pt")
  assert-near(guji-abs(0.5em + 2pt), 0.5 * text.size + 2pt, msg: "guji-abs(0.5em + 2pt)")
  // 版框各型的几何：单边时内外线重合（gap = 0）。
  let g1 = guji-geometry(size: 12pt, lines: 8, line-pitch: 1.8, banxin-width: 1.5, frame-gap: 0pt, page: PAGE)
  let g2 = guji-geometry(size: 12pt, lines: 8, line-pitch: 1.8, banxin-width: 1.5, frame-gap: 1.5pt, page: PAGE)
  assert-near(g1.frame-w, 8 * g1.pitch + g1.bw, msg: "单边：版框宽 = 列数 × 行送 + 版心宽")
  assert-near(g2.frame-w, 8 * g2.pitch + g2.bw + 3pt, msg: "双边：版框宽多出两侧内外线间距")
  assert-near(g1.frame-h, g1.h, msg: "单边：版框高 = 正文区高")
  assert-near(g2.frame-h, g2.h + 3pt, msg: "双边：版框高多出上下内外线间距")
  measure-log("shapes", (pj: pj, s1: s1, s2: s2, s3: s3))
}

// 汉数字（不依赖上下文）。
#assert-eq(guji-hansu(0), "〇", msg: "hansu(0)")
#assert-eq(guji-hansu(1), "一", msg: "hansu(1)")
#assert-eq(guji-hansu(9), "九", msg: "hansu(9)")
#assert-eq(guji-hansu(10), "十", msg: "hansu(10)")
#assert-eq(guji-hansu(13), "十三", msg: "hansu(13)")
#assert-eq(guji-hansu(20), "二十", msg: "hansu(20)")
#assert-eq(guji-hansu(23), "二十三", msg: "hansu(23)")
#assert-eq(guji-hansu(100), "一百", msg: "hansu(100)")
#assert-eq(guji-hansu(105), "一百五", msg: "hansu(105)")
#assert-eq(guji-hansu(110), "一百一十", msg: "hansu(110)")
#assert-eq(guji-hansu(123), "一百二十三", msg: "hansu(123)")
#assert-eq(guji-hansu(1005), "一千〇五", msg: "hansu(1005)")
#assert-eq(guji-hansu(1050), "一千五十", msg: "hansu(1050)")
#assert-eq(guji-hansu(2024), "二千二十四", msg: "hansu(2024)")
#assert-eq(guji-hansu(12, formal: true), "拾贰", msg: "hansu(12, formal)")

// 印泥色预设。
#assert-eq(guji-ink("zhusha"), rgb("#C8102E"), msg: "印泥色 zhusha")
#assert-eq(guji-ink(rgb("#123456")), rgb("#123456"), msg: "印泥色：颜色原样")

// ── 8. 版心位置按奇偶页镜像 ────────────────────────────────────
#pagebreak()
#context {
  let f = guji-frame-now(G)
  let odd = calc.odd(here().page())
  assert-eq(f.side, if odd { "left" } else { "right" }, msg: "版心在书口侧（奇数页左、偶数页右）")
  assert-eq(f.ml, if odd { G.margin.outside } else { G.margin.inside }, msg: "左页边距按奇偶页镜像")
  assert-eq(f.mr, if odd { G.margin.inside } else { G.margin.outside }, msg: "右页边距按奇偶页镜像")
  measure-log("page", (page: here().page(), side: f.side, ml: to-pt(f.ml), mr: to-pt(f.mr)))
}

// ── 9. 可断夹注（`breakable: true`）─────────────────────────────
// 本列 20 格：15 字 + 注长 19 字（约 7 格）→ 放不下，拆成两段跨列；下一段仍在行送网格上。
// （不要在文档里 `measure` 一个**可断**夹注：`inline-note(breakable: true)` 会
// `note-counter.step()`，被量过但没排进文档的夹注会让后面所有夹注的序号错位、
// 退化成不可断，还会让 introspection 不收敛——实测会出
// 「document did not converge within five attempts」警告。）
// 这一段要排在**页首**：`note-line-info` 取的是页面上第一个段落探针，如果页面上的第一段
// 是无文本的 `#context {}` 块，量到的「本行剩余」会不稳（同样会不收敛）。
#pagebreak()
學而時習之不亦說乎有朋自遠方來#guji-jiazhu([蓋人之所同得而不可失者而為仁之本也], breakable: true)

#context {
  let f = guji-frame-now(G)
  let p = here().position()
  let k = (f.text-right - p.x) / G.pitch
  assert-near-pt(k, calc.round(k), tol: 0.01, msg: "可断夹注之后下一段仍在行送网格上（不撑厚行）")
  assert-true(k >= 1, msg: "可断夹注跨到下一列")
  measure-log("after-breakable", (x: to-pt(p.x), k: k))
}
壬癸子丑

#pagebreak()
#context {
  let e = em()
  // 不可断的 core `inline-note`（`row-align: "start"`，两小列齐头）：厚 1em。
  // `bracket-box: true` 时括弧放进固定宽度的盒子（始终占整格），
  // 沿行长度 = 小列 2 格 + 括弧 2 格，与 `guji-jiazhu` 的不可断版本一致；
  // 不给 `bracket-box` 时括弧当普通文本，行首 / 行末会被内核压成半格。
  let jb = vmeasure(inline-note(("一二三四", "甲乙丙"), row-align: "start", bracket-box: true))
  assert-near-pt(jb.at(1), e, msg: "core inline-note 盒厚 = 1em")
  assert-near-pt(jb.at(0), 2 * e + 2 * e, msg: "core inline-note（bracket-box）沿行 = 小列 2 格 + 括弧 2 格")
  let jc = vmeasure(inline-note(("一二三四", "甲乙丙"), row-align: "start"))
  assert-near-pt(jc.at(0), 2 * e + 1 * e, msg: "core inline-note（默认）括弧被内核压成合计 1 格")
  measure-log("inline-note-start", jb)
}
