// 古籍预设样张：《論語集註》与《金剛經》片段（公有领域）。
//
// 六页，每页一个独立作用域（`#{ show: guji-book.with(..) }`），所以版框／界行／
// 版心／天头地脚都按该页的参数重画；typst 会把不同 `set page` 的内容拆成独立的
// 「页段」，互不干扰。版框、版心、界行各型都各有一页：
//
// | 页 | 版框 | 版心 | 界行 | 内容 |
// |---|---|---|---|---|
// | 1 | 无（封面） | 无 | 无 | 题签、藏书印 |
// | 2 | 四周双边 | 细黑口 + 双鱼尾 | 乌丝栏 | 白文 + 夹注 + 眉批 + 圈点 + 书耳 + 字号印 |
// | 3 | 四周双边 | 大黑口 + 双鱼尾 | 朱丝栏 | 句读模式 + 自动拆行夹注 + 跨列续注 + 白文印 |
// | 4 | 左右双边 | 白口 + 单鱼尾 | 乌丝栏 | 校勘符号（脱 / 衍 / 倒 / 误 / 插入）+ 栏外与卷末校语 |
// | 5 | 单边 | 细黑口 + 单鱼尾 | 无界行 | 抬頭（平抬 / 空格 / 挪抬 / 单抬）+ 訓点 + 侧线 + 阙文 + 旁批 |
// | 6 | 四周双边 | 细黑口 + 双鱼尾 | 乌丝栏 | 卷末：牌记 + 三种印式 + 书影 + 现代标点 |
//
// 第 5 页用「无界行」：訓点（返り点 / 送り仮名）与旁批都写在行间，刻本里「有旁批的
// 评点本一般会取消栏线」（华东师大《论小说评点的「物质文化」》），否则小字会压到界行线上。
//
// 编译：
//   typst compile examples/guji.typ "examples/out/guji/{p}.png" --format png --ppi 200 \
//     --root <tategaki> --font-path <tategaki>/bench/fonts --font-path <fonts-local>
//
// 说明：这里直接从 `presets/guji.typ` 导入（正式发布时用 `#import "../lib.typ": …`），
// 这样样张不依赖其它预设的文件状态。

#import "../presets/guji.typ": *

// ── 第 1 页：封面（题签 + 藏书印）────────────────────────────────
#{
  show: guji-book.with(
    paper: "a5",
    font-size: 14pt,
    chars-per-line: 20,
    lines: 8,
    frame: none,
    banxin: false,
    rules: false,
    paper-color: white,
  )

  // 题签：封面左上角，离天头与前口各约 12–14 mm（中华书局：签条粘在封面左上角）。
  guji-tiqian[論語集註]

  // 藏书印（白文，四字两列），钤在封面左下。
  guji-seal-at("朱熹集註", preset: "cang", x: 14mm, y: 112mm)
}

// ── 第 2 页：四周双边 + 细黑口 + 双鱼尾 + 乌丝栏 ────────────────────
// 白文（无标点）+ 显式两列的夹注 + 眉批 + 句圈 / 读点 / 着重圈 / 朱笔圈 + 书耳。
#{
  show: guji-book.with(
    paper: "a5",
    font-size: 14pt,
    chars-per-line: 20,
    lines: 8,
    line-pitch: 1.8,
    title: [論語],
    juan: 1,
    frame: "double",
    banxin: "xiheikou",
    yuwei: "double",
    jiehang: "wu",
    punctuation: "none",
    paper-color: white,
  )

  // 书耳：版框上角（版心对侧），内刻篇名。
  guji-shuer[學而第一]

  [
    子曰#guji-meipi[朱筆眉批與正文同列]#guji-jiazhu[學之為言效也人性皆善][而覺有先後覺者必效先覺之所為]
    學而時習之#guji-judou-mark(kind: "circle")不亦說乎#guji-judou-mark(kind: "dot")
    有朋自遠方來不亦樂乎#guji-judou-mark(kind: "circle")
    人不知而不慍#guji-quandian([不亦君子乎], kind: "zhuozhong")#guji-quandian([], kind: "zhu")
  ]

  // 字号印（朱文，长方一列），钤在空列里。
  guji-seal-at("元晦", preset: "zi", x: 34mm, y: 70mm)
}

// ── 第 3 页：四周双边 + 大黑口 + 双鱼尾 + 朱丝栏 ────────────────────
// 句读模式（`punctuation: "judou"`）+ 自动拆行的夹注 + 跨列续注 + 白文印。
#{
  show: guji-book.with(
    paper: "a5",
    font-size: 14pt,
    chars-per-line: 20,
    lines: 8,
    line-pitch: 1.8,
    title: [論語],
    juan: 1,
    frame: "double",
    banxin: "daheikou",
    yuwei: "double",
    jiehang: "zhu",
    punctuation: "judou",
    paper-color: white,
  )

  [
    有子曰。其為人也孝弟。而好犯上者鮮矣。#guji-jiazhu[務本者君子之先務也]
    不好犯上而好作亂者未之有也。君子務本。本立而道生。
    #guji-jiazhu-xu[孝弟也者其為仁之本與孝弟為仁之本蓋人之所同得而不可失者]
    其為仁之本與。

    // 可断夹注（`breakable: true`，转调 `core.typ` 的 `inline-note`）：本列只剩 5 格、
    // 注长约 7 格，放不下——这一页的最终布局是整条注移到下一列列首（没有拆段，所以
    // typst 不报「did not converge」）。拆段的断言见 `tests/guji.typ` 第 9 节；
    // 拆段时 typst 会报 `metadata position did not stabilize`（core 的已知问题）。
    學而時習之，不亦說乎，有朋自遠方來。
    #guji-jiazhu([蓋人之所同得而不可失者而為仁之本也], breakable: true)
  ]

  // 白文印（红底白字），钤在版框左下的空列里。
  guji-seal-at("有子之印", preset: "name", kind: "baiwen", x: 8mm, y: 70mm)
}

// ── 第 4 页：左右双边 + 白口 + 单鱼尾 + 乌丝栏 ──────────────────────
// 校勘符号（脱文 □ / 衍文旁点 / 倒文乙 / 误字圈 / 插入 ∧）+ 校语（栏外天头、栏外地脚、卷末）。
#{
  show: guji-book.with(
    paper: "a5",
    font-size: 14pt,
    chars-per-line: 20,
    lines: 8,
    line-pitch: 1.8,
    title: [論語],
    juan: 2,
    frame: "left-right",
    banxin: "baikou",
    yuwei: "single",
    jiehang: "wu",
    punctuation: "none",
    paper-color: white,
  )

  [
    子曰#guji-jiaochou-tuowen(n: 2)學而時習之#guji-jiaochou-yanwen[衍文]#guji-jiaochou-daowen[倒文]
    #guji-jiaochou-wuzi[誤]#guji-jiaochou-charu[添入]不亦說乎有朋自遠方來不亦樂乎 \
    #guji-jiaochou([欄外校語：天頭], where: "lanwai", pos: "tiantou")
    人不知而不慍不亦君子乎 \
    #guji-jiaochou([欄外校語：地腳], where: "lanwai", pos: "dijiao") \
    #guji-jiaochou([此處脫二字，據別本補。衍文當刪。倒文當乙。], where: "juanmo", heading: [校勘記])
  ]
}

// ── 第 5 页：单边 + 细黑口 + 单鱼尾 + 无界行 ───────────────────────
// 抬頭（平抬 / 空格 / 挪抬 / 单抬）+ 訓点（返り点 / 送り仮名）+ 侧线 + 阙文 + 旁批。
#{
  show: guji-book.with(
    paper: "a5",
    font-size: 14pt,
    chars-per-line: 20,
    lines: 8,
    line-pitch: 1.8,
    title: [論語],
    juan: 3,
    frame: "single",
    banxin: "xiheikou",
    yuwei: "single",
    jiehang: none,
    punctuation: "modern",
    paper-color: white,
  )

  [
    子曰#guji-taitou(kind: "line")學而時習之 \
    #guji-taitou(kind: "space")空格抬頭 \
    #guji-taitou(kind: "shift")挪抬
    #guji-taitou(kind: "single")單抬 \
    #guji-kunten([學], kana: "まな")而#guji-kunten([時], kana: "とき")
    #guji-kunten([習], kana: "なら", mark: "レ")#guji-kunten([之], kana: "これ")
    #guji-kunten([不], kana: "しから", mark: "二")亦#guji-kunten([說], kana: "よろこ")乎。 \
    #guji-xian([論語], side: "right")#guji-xian([孔子], side: "left")#guji-pangpi[旁批] \
    #guji-que(n: 3)#guji-kaeri([上], mark: "上")#guji-kaeri([中], mark: "中")
    #guji-kaeri([下], mark: "下")#guji-kaeri([甲], mark: "甲")#guji-kaeri([乙], mark: "乙")
  ]
}

// ── 第 6 页：卷末（牌记 + 三种印式 + 书影 + 现代标点）───────────────
#{
  show: guji-book.with(
    paper: "a5",
    font-size: 14pt,
    chars-per-line: 20,
    lines: 8,
    line-pitch: 1.8,
    title: [金剛經],
    juan: 1,
    frame: "double",
    banxin: "xiheikou",
    yuwei: "double",
    jiehang: "wu",
    punctuation: "modern",
    paper-color: white,
  )

  [
    佛言：「善哉，善哉。須菩提！如汝所說：如來善護念諸菩薩，善付囑諸菩薩。」
  ]

  // 牌记：卷末的刻书牌记（两列，带墨框）。
  guji-paiji("延祐甲寅良月麻沙萬卷堂刊", cols: 2, size: 0.8em)

  // 书影：竖排流里正立放置（这里用一块底色示意）。
  guji-image(rect(width: 14mm, height: 20mm, fill: rgb("#efe6d2"), stroke: 0.4pt + black))

  // 三种印式：姓名印（朱文方印）、字号印（朱文长方）、藏书印（白文方印），钤在空列里。
  guji-seal-at("金剛經印", preset: "name", x: 6mm, y: 62mm)
  guji-seal-at("羅什", preset: "zi", x: 32mm, y: 66mm)
  guji-seal-at("般若波羅蜜", preset: "cang", x: 6mm, y: 26mm)
}
