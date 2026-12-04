// 港台繁體預設樣張：把 presets/tw.typ 的全部功能排一遍。
// 編譯：
//   typst-vertical compile examples/tw.typ "examples/out/tw/tw-{p}.png" --format png --ppi 200 \
//     --root . --font-path bench/fonts --font-path ../fonts-local
#import "../presets/tw.typ": (
  tw-book, tw-punct-shift, tw-punct-marks, tw-xian, tw-siming, tw-shuming,
  tw-zhuozhong, tw-quandian, tw-bopomofo, tw-zhuyin, tw-heading,
  tw-latin-gap, tw-figure, tw-image, tw-tcy-latin,
)

#show: tw-book.with(
  paper: "a5",
  chars-per-line: 28,
  lines: 13,
  spread: "double",
  title: [港台繁體預設樣張],
  font: ("Noto Serif CJK TC",),
  punct: "noto",
  punct-style: "centered",
)

#let cell(body, w: 1em) = box(
  width: w,
  height: 1em,
  stroke: 0.3pt + luma(60%),
  inset: 0pt,
  align(center + horizon, body),
)

// 行中的標號：前後各放一個「田」，讓標號落在行中（不觸發行首行末約物的壓縮）
#let mid(c) = cell(w: 3em)[田#(c)田]

// ── 一、標點總表 ────────────────────────────────────────────────────────────
#tw-heading(level: 1)[標點]

#tw-heading(level: 2)[二十七個標點]

點號：#cell[。]#cell[，]#cell[、]#cell[；]#cell[：]#cell[？]#cell[！]#cell[．]\
引號：#mid[「]#mid[」]#mid[『]#mid[』]\
夾注：#mid[（]#mid[）]#mid[［]#mid[］]#mid[｛]#mid[｝]\
書名：#mid[《]#mid[》]#mid[〈]#mid[〉]\
破折#cell[—]刪節#cell[…]間隔#cell[・]連接#cell[－]分隔#cell[／]

如是我聞：一時，佛在舍衛國祇樹給孤獨園，與大比丘眾千二百五十人俱。\
他說：「學而時習之，不亦說乎？」又云：『不亦樂乎？』\
註解（夾注甲式）與〔乙式──破折號〕，以及《書名號乙式》〈篇名號〉；\
「引號」『雙引號』，還有……刪節號、——破折號、臺北・臺中、臺北－左營、姓名／稱謂。

#tw-heading(level: 3)[兩種風格]

臺灣式（點號居中）：\
#box(width: 100%)[
  #show: tw-punct-shift.with(font: "noto", style: "centered")
  句號。逗號，頓號、分號；冒號：問號？驚嘆號！
]

日式・大陸式（點號貼角）：\
#box(width: 100%)[
  #show: tw-punct-shift.with(font: "noto", style: "corner")
  句號。逗號，頓號、分號；冒號：問號？驚嘆號！
]

#pagebreak()

// ── 二、行間線與著重號 ─────────────────────────────────────────────────────
#tw-heading(level: 1)[行間線]

#tw-heading(level: 2)[專名號・私名號・書名號]

#tw-xian[孔子]與#tw-xian[孟子]皆為#tw-xian[儒家]代表；\
#tw-siming[李白]與#tw-siming(double: true)[杜甫]（雙線為歷史上的「地名用雙線」分工）；\
#tw-shuming[金剛般若波羅蜜經]是#tw-shuming[大般若經]的一分，\
卷首有#tw-shuming[如是我聞]一段。

長專名可以跨列斷開：#tw-xian[臺北市立中山女子高級中學]與\
#tw-shuming[中國國民黨革命委員會]都是長名字，線會跟著文字斷開。

乙式書名號：《論語》〈學而〉。

#tw-heading(level: 2)[著重號・圈點]

這一段有#tw-zhuozhong[著重號]與#tw-quandian[圈點]，兩者都在字的右側、字號的一半。

#pagebreak()

// ── 三、注音 ────────────────────────────────────────────────────────────────
#tw-heading(level: 1)[注音]

#tw-heading(level: 2)[注音符號]

#tw-bopomofo("中文", "ㄓㄨㄥ ㄨㄣˊ")書寫及排印方式。\
#tw-bopomofo("注音", "ㄓㄨˋ ㄧㄣ")在字的右側。

#pagebreak()

#tw-heading(level: 2)[聲調位置]

#tw-zhuyin("陰平", ("ㄧㄣ", "ㄆㄧㄥˊ"), tones: (1, 2))\
#tw-zhuyin("上聲", ("ㄕㄤˇ", "ㄕㄥˋ"), tones: (3, 4))\
#tw-zhuyin("輕聲", ("ㄉㄜ˙", "ㄒㄧ"), tones: (5, 1))\
#tw-zhuyin("東西南北", ("ㄉㄨㄥ", "ㄒㄧ", "ㄋㄢˊ", "ㄅㄟˇ"), tones: (1, 1, 2, 3))

#pagebreak()

// ── 四、中西文混排 ──────────────────────────────────────────────────────────
#tw-heading(level: 1)[混排]

#tw-heading(level: 2)[間距與縦中横]

西元2026年12月，臺北市信義區；公元1905年（明治38年）。\
#tw-tcy-latin[PC]與#tw-tcy-latin[DNA]是西文縮寫，逐字母正立。\
#tw-tcy-latin[GDP]、#tw-tcy-latin[API]亦然。

#pagebreak()

#tw-heading(level: 3)[自訂間距]

#[
  #show: tw-latin-gap.with(amount: 0.25em)
  漢字與西文ABC、數字123之間插入四分之一字寬；行首行尾的空白會自動收掉。
]

#pagebreak()

// ── 五、圖表 ────────────────────────────────────────────────────────────────
#tw-heading(level: 1)[圖表]

#tw-heading(level: 2)[正立圖片與標題]

#tw-figure(
  tw-image("../bench/figs/bench-p1-side-by-side.png", width: 7em),
  caption: [圖一　正立圖片（`rotate(-90deg, reflow: true)` 抵消頁面旋轉），標題在右側],
  caption-side: "right",
)

#tw-figure(
  tw-image("../bench/figs/bench-p1-side-by-side.png", width: 5em),
  caption: [圖二　標題在左側],
  caption-side: "left",
)
