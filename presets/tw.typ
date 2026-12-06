//! 港台繁體中文預設（`tw`）。
//!
//! 只保留港台特有的東西，其餘全部用 `core.typ`：
//!
//! - `tw-book`：繁體書籍模板（CLReq 行距下限、右裝訂、奇數頁在左、書眉在書口側、頁碼在下方）
//! - 27 個標點的位置規則與 `tw-punct-shift`（臺灣式「點號居中」／日式・大陸式「點號貼角」）
//! - `tw-xian`（專名號）、`tw-siming`（私名號）、`tw-shuming`（書名號甲式波浪線）——行間線在字左
//! - `tw-zhuozhong`（著重號）、`tw-quandian`（圈點）——在字右
//! - `tw-bopomofo` / `tw-zhuyin`（注音符號，在右）
//! - `tw-heading`（標題占行）、`tw-latin-gap`（中西文間距）、`tw-figure` / `tw-image`（正立圖表）、
//!   `tw-tcy-latin`（西文縮寫逐字母正立）
//!
//! 依據：W3C CLReq https://www.w3.org/TR/clreq/ 、教育部《重訂標點符號手冊》
//! https://language.moe.gov.tw/001/Upload/FILES/SITE_CONTENT/M0001/HAU/h3.htm 、
//! 教育部《國語注音符號手冊》
//! https://language.moe.gov.tw/001/Upload/files/SITE_CONTENT/M0001/deploy/html_ch/index.html
//!
//! ```typst
//! #import "tategaki/lib.typ": tw-book, tw-zhuozhong, tw-xian, tw-bopomofo
//! #show: tw-book.with(paper: "a5", title: [金剛經])
//! #tw-xian[孔子]#tw-zhuozhong[重要]，#tw-bopomofo("中文", "ㄓㄨㄥ ㄨㄣˊ")。
//! ```

#import "../core.typ": book, book-mark, marginal-off, side-note, emphasis-mark, tcy-rule, tcy, tcy-off, upright, side-line, layout-geom, page-fore, regex-quote, plain-str, em-abs, inline-note-line
#import "../marks.typ": as-note, heading-rule, quote-block, shuming-rule, xian-mark
#import "../source.typ": source-marks

// ─────────────────────────────────────────────────────────────────────────────
// 字體
// ─────────────────────────────────────────────────────────────────────────────

/// 繁體字體候選鏈。標點位置由字體的 `vert` 字形決定；臺灣式「點號居中」需要字體
/// 本身提供相應字形，否則用下面的校正表。
#let tw-fonts = (
  "Noto Serif CJK TC",
  "Noto Serif TC",
  "Source Han Serif TC",
  "PMingLiU",
  "MingLiU",
  "新細明體",
  "Microsoft JhengHei",
)

// ─────────────────────────────────────────────────────────────────────────────
// 標點：27 個標點的位置規則
// ─────────────────────────────────────────────────────────────────────────────

/// 27 個標點（依教育部《重訂標點符號手冊》與 CLReq 附錄 A 分組）。
///
/// - `stop`：點號（句號、逗號、頓號、分號、冒號、問號、驚嘆號、全形句點）——
///   臺灣式居中、日式／大陸式貼右上角（CLReq 2.1.2）。
/// - `quote` / `bracket` / `title`：引號、夾注號、書名號乙式——直排時右旋 90°（CLReq A.5），
///   位置與字形由字體的 `vert` 提供（開引號貼著後面的字、閉引號貼著前面的字）。
/// - `dash` / `ellipsis` / `connector`：破折號、刪節號、連接號——直排時右旋 90°（CLReq A.5）。
/// - `interpunct`：間隔號——不旋轉，位於字面正中。
/// - `solidus`：分隔號（全形斜線）——CLReq A.5 不旋轉。
#let tw-punct-marks = (
  stop: ("。", "，", "、", "；", "：", "？", "！", "．"),
  quote: ("「", "」", "『", "』"),
  bracket: ("（", "）", "［", "］", "｛", "｝"),
  title: ("《", "》", "〈", "〉"),
  dash: ("—",),
  ellipsis: ("…",),
  interpunct: ("・",),
  connector: ("－",),
  solidus: ("／",),
)

/// 直排時必須保持直立（不隨字體 `vert` 旋轉）的點號：冒號與分號。
///
/// CLReq 2.1.2「點號……直、橫排方向一致」；CLReq A.5 的「直排時右旋 90°」欄裡
/// U+FF1A（：）與 U+FF1B（；）是空的；教育部《重訂標點符號手冊》h5.htm 的直式說明圖
/// 冒號是直立兩點居中。內核在 CNS 風格下不會旋轉它們（2026-12-04 起），
/// 這裡只是把規則記下來，供 `tw-punct-shift` 與測試使用。
#let tw-punct-upright = ("：", "；")

/// 直排時右旋 90° 的標點（CLReq A.5）。字體有 `vert` 就用字體的旋轉字形，
/// 沒有就由內核的豎排字形回退自動側排。
#let tw-punct-rotated = (
  "「", "」", "『", "』", "（", "）", "［", "］", "｛", "｝", "《", "》", "〈", "〉",
  "—", "…", "－", "﹏", "＿",
)

/// 標點墨跡實測表：`字體鍵 -> (字符 -> (cx, cy, 墨寬, 墨高))`，單位 em。
///
/// `cx`（頁面右為正）／`cy`（頁面下為正）是**墨跡中心相對 1em 字面框中心的偏移**，
/// 頁面座標。量測腳本：`examples/out/tw/_measure-shift.typ` + `_measure-shift.py`
/// （40pt、200ppi、每個字符一頁；黃色塊 = 1em 字面框）。
///
/// - `noto`：Noto Serif CJK TC。八個點號本來就居中，只需極小校正。
/// - `harano`：Harano Aji Mincho（日文）。。，、．在右上角，；：？！居中。
/// - `jhenghei`：Microsoft JhengHei UI。，在右上角，；：？！在右半、垂直居中。
/// - `pmingliu`：PMingLiU / MingLiU（真字體的舊實測，見
///   `examples/out/tw/_scratch/measure.md`；這台機器只裝了 ExtB 字面，量不到）。
#let tw-punct-ink = (
  noto: (
    "。": (0.000, 0.005, 0.279, 0.288),
    "，": (-0.014, -0.018, 0.162, 0.279),
    "、": (-0.027, 0.014, 0.225, 0.234),
    "；": (-0.005, 0.104, 0.144, 0.739),
    "：": (0.000, 0.041, 0.135, 0.613),
    "？": (-0.009, 0.009, 0.459, 0.784),
    "！": (0.000, 0.009, 0.117, 0.784),
    "．": (0.000, 0.005, 0.117, 0.108),
    "・": (0.005, 0.005, 0.180, 0.180),
  ),
  harano: (
    "。": (0.284, -0.279, 0.270, 0.279),
    "，": (0.324, -0.252, 0.153, 0.315),
    "、": (0.293, -0.320, 0.234, 0.234),
    "；": (-0.005, 0.104, 0.144, 0.739),
    "：": (0.000, 0.041, 0.135, 0.613),
    "？": (-0.009, 0.009, 0.459, 0.784),
    "！": (0.000, 0.009, 0.117, 0.784),
    "．": (0.324, -0.342, 0.135, 0.135),
    "・": (0.005, 0.005, 0.180, 0.180),
  ),
  jhenghei: (
    "。": (0.009, 0.014, 0.207, 0.198),
    "，": (0.311, -0.306, 0.144, 0.261),
    "、": (0.000, 0.018, 0.189, 0.171),
    "；": (-0.018, 0.180, 0.153, 0.694),
    "：": (0.005, 0.113, 0.108, 0.559),
    "？": (0.221, 0.005, 0.378, 0.775),
    "！": (0.248, 0.005, 0.108, 0.775),
    "．": (0.009, 0.014, 0.207, 0.198),
    "・": (0.000, 0.014, 0.117, 0.108),
  ),
  pmingliu: (
    "。": (0.322, -0.305, 0.259, 0.257),
    "，": (0.389, -0.317, 0.127, 0.234),
    "、": (0.328, -0.323, 0.247, 0.234),
    "；": (0.000, 0.051, 0.133, 0.587),
    "：": (0.000, -0.003, 0.482, 0.132),
    "？": (-0.003, 0.000, 0.440, 0.796),
    "！": (0.000, 0.000, 0.120, 0.796),
    "．": (0.386, -0.371, 0.133, 0.126),
  ),
)

/// 「貼角」風格的目標位置：墨跡的右上角離字面框右上角 `right` / `top` 個 em。
///
/// 數值取自日文襯線體（Harano Aji Mincho）直排句讀點的自然位置
/// （`。` 的右距 0.081em、上距 0.081em），所以日文字體在 `corner` 風格下幾乎不需要位移。
#let tw-punct-corner-margin = (right: 0.08, top: 0.08)

/// 目標墨心偏移（頁面座標）：`centered` = 字面正中；`corner` = 貼右上角。
#let tw-punct-target(style, w, h) = {
  if style == "centered" {
    (0.0, 0.0)
  } else if style == "corner" {
    (
      0.5 - tw-punct-corner-margin.right - w / 2,
      -(0.5 - tw-punct-corner-margin.top - h / 2),
    )
  } else {
    panic("tw-punct-shift: style 只能是 \"centered\" 或 \"corner\"，得到 " + repr(style))
  }
}

/// 由實測墨跡與目標位置算出 `core.typ` 的 `punct-shift` 用的 `(dx, dy)`（單位 em）。
///
/// 坐標系是**轉置空間**：`dx` 沿行向下，`dy` 向頁面左。頁面位移 `(Δcx, Δcy)` 換算成
/// `(dx, dy) = (Δcy, -Δcx)`，所以 `(dx, dy) = (ty - cy, cx - tx)`。
///
/// `ink` 的值若是 2 個元素的 `(dx, dy)`（舊式 API 直接給位移表），就原樣沿用。
#let tw-punct-shifts-for(ink, style: "centered") = {
  let out = (:)
  for (c, m) in ink {
    if type(m) == array and m.len() == 2 {
      out.insert(c, m)
    } else {
      let (cx, cy, w, h) = m
      let (tx, ty) = tw-punct-target(style, w, h)
      out.insert(c, (ty - cy, cx - tx))
    }
  }
  out
}

/// 標點居中校正表（`style: "centered"`，由 `tw-punct-ink` 算出）。鍵是字體鍵。
#let tw-punct-shifts = (
  noto: tw-punct-shifts-for(tw-punct-ink.noto),
  pmingliu: tw-punct-shifts-for(tw-punct-ink.pmingliu),
  harano: tw-punct-shifts-for(tw-punct-ink.harano),
  jhenghei: tw-punct-shifts-for(tw-punct-ink.jhenghei),
)

/// 標點位置校正的 show rule。用 `#show: tw-punct-shift.with(font: "noto")` 裝到作用域裡。
///
/// 只動**點號**（`tw-punct-marks.stop`）與間隔號；引號、括號、書名號、破折號、刪節號、
/// 連接號的位置與朝向交給字體的 `vert` 字形（缺 `vert` 時由內核的豎排字形回退自動旋轉），
/// 分隔號依 CLReq A.5 不旋轉。
///
/// - `font`：`tw-punct-ink` 裡的鍵（`"noto"` / `"harano"` / `"jhenghei"` / `"pmingliu"`），
///   或直接給一張 `字符 -> (cx, cy, 墨寬, 墨高)` 的字典（頁面座標，單位 em）；
///   舊式的 `字符 -> (dx, dy)` 位移表也照樣吃（只在 `centered` 風格下有意義）；
///   `none` 表示不裝這個規則（`tw-book(punct: none)` 用）。
/// - `style`：`"centered"`（預設，臺灣式：句號／逗號／頓號／冒號／分號／問號／驚嘆號居中）
///   或 `"corner"`（日式／大陸式：點號貼字面右上角）。
/// - `body`：作用域內剩餘內容。
///
/// 依據：CLReq 2.1.2（港台標點多位於字面正中；大陸直排在字面右上角）、
/// 教育部《重訂標點符號手冊》各符號的「位置：占一個字的位置，居正中」。
///
/// 實作：`show regex` + `box(width: measure(it).width, move(…))`。
///
/// - `move` 是**塊級**元素（內核把 `move` / `scale` / `rotate` / `skew` 都包成 `BlockElem`），
///   直接寫在行內會把後面的內容擠到下一列（實測 `田。」` 變成兩列）。所以必須包進盒子，
///   盒寬顯式寫成標點的自然寬度。
/// - 代價：被包住的標點**不再參與**內核的 CLReq 標點擠壓（行首 / 行末約物、連續約物）與禁則。
///   要「挪字形但保留擠壓」需要內核提供行內字形位移原語，目前沒有。
///
/// 注意：`show` 規則只作用於**同一個塊內**後續的內容，所以用**一條**正則裝全部標點
/// （舊版「每個標點裝一條」寫在 `for` 迴圈裡，規則不會外洩到迴圈外，等於沒裝）。
#let tw-punct-shift(font: "noto", style: "centered", body) = {
  if font == none {
    return body
  }
  let ink = if type(font) == str { tw-punct-ink.at(font) } else { font }
  let shifts = tw-punct-shifts-for(ink, style: style)
  let keys = shifts.keys()
  if keys.len() == 0 {
    body
  } else {
    show regex(keys.map(regex-quote).join("|")): it => context {
      let d = shifts.at(it.text, default: none)
      if marginal-off.get() or d == none {
        it
      } else {
        box(width: measure(it).width, move(dx: d.at(0) * 1em, dy: d.at(1) * 1em, it))
      }
    }
    body
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 雙面裝：線在左、點在右
// ─────────────────────────────────────────────────────────────────────────────

/// 專名號（CLReq 5.6.1：直排時行間線標註於文字**左側**）。
///
/// 實作是 `core.typ` 的 `side-line(side: "left")`（＝`overline`）：豎排下 `overline` 畫在列的左側、
/// 貼著行的 em 盒，而且**隨文字跨列斷開**（CLReq 5.6.1「行間線應與所標註內容的長短一致」，
/// 跨列時每列一段）。舊版用整塊不可斷的盒子，長專名會整個推到下一列。
///
/// - `body`：要標線的文字（`str` 或 `content`）。
/// - `stroke`：線型（CLReq：粗度由字體與排版引擎決定，應與字號相配）。
/// - `gap`：線與字面框的間距（CLReq 5.6.1「行間標點應盡量緊貼所標註漢字一側」）。
///
/// 依據：CLReq 5.6.1；教育部《重訂標點符號手冊》h13.htm「直行標在專名左旁，橫行標在專名之下」。
/// CNS 11643 的「直式私名號」是 U+FE33 ︳。
#let tw-xian(body, stroke: 0.5pt, gap: 0.12em) = side-line(body, side: "left", stroke: stroke, offset: gap)

/// 私名號（專名號的舊稱：1919 年國語統一籌備會定名「私名號」，1930 年改稱「專名號」）。
///
/// 直排時同樣是字**左**的一條直線；早期有「人名用單線、地名用雙線」的分工，
/// 所以這裡多一個 `double` 參數畫雙線。位置與線型依據同 `tw-xian`。
///
/// - `body`：要標線的文字。
/// - `stroke`：線型。
/// - `gap`：線與字面框的間距。
/// - `double`：`true` 時畫兩條平行線（歷史上的「雙線」分工）。
#let tw-siming(body, stroke: 0.5pt, gap: 0.12em, double: false) = {
  if double {
    side-line(
      side-line(body, side: "left", stroke: stroke, offset: gap),
      side: "left",
      stroke: stroke,
      offset: gap + 2 * stroke,
    )
  } else {
    tw-xian(body, stroke: stroke, gap: gap)
  }
}

/// 書名號甲式（波浪線，CLReq：U+FE4F ﹏；直排時在文字**左側**、右旋 90°）。
///
/// 教育部《重訂標點符號手冊》：書名號甲式是波浪底線 ﹏﹏，乙式才是《》〈〉。
/// 波浪線用 `curve` 逐段畫正弦，每個字簇一個盒子，所以**可以跨列斷開**
/// （相鄰字簇之間允許斷行）；同列內相鄰字簇的波浪線相位一致、連成一條。
///
/// - `body`：要標線的文字（`str`；`content` 時整塊不斷）。
/// - `stroke`：線型。
/// - `gap`：線與字面框的間距。
/// - `amp`：波浪的振幅（峰到谷 2 × `amp`）。
/// - `period`：波浪的週期；每個字簇會取整數個週期以保持相位連續。
///
/// 依據：CLReq 5.6.1（行間線在左）、CLReq A.5（﹏ 直排時右旋 90°）、
/// 《重訂標點符號手冊》h12.htm（書名號甲式：﹏﹏）。
#let tw-shuming(body, stroke: 0.5pt, gap: 0.12em, amp: 0.04em, period: 0.5em) = book-mark(
  body,
  stroke: stroke,
  gap: gap,
  amp: amp,
  period: period,
)

/// 著重號（CLReq 5.3.1：直排時在字**右**側，1/2 字號，與所標字符居中對齊）。
///
/// - `body`：要強調的文字（`str` 或純文字內容塊；逐字配符號）。
#let tw-zhuozhong(body, mark: "﹅", size: 0.5em, side: "right") = emphasis-mark(
  body,
  mark: mark,
  size: size,
  side: side,
)

/// 圈點（著重號的傳統形式之一，用空心圓 ○）。
///
/// CLReq 5.3.1 只列了 ● 與 • 兩種著重號；○ 是古籍與日文圈點的常見形式，
/// 位置與大小同著重號：直排在字**右**、1/2 字號、與所標字符居中對齊。
///
/// - `body`：要強調的文字（`str` 或純文字內容塊；逐字配符號）。
#let tw-quandian(body, mark: "○", size: 0.5em, side: "right") = emphasis-mark(
  body,
  mark: mark,
  size: size,
  side: side,
)

// ─────────────────────────────────────────────────────────────────────────────
// 注音
// ─────────────────────────────────────────────────────────────────────────────

/// 注音符號（bopomofo）：注音在字**右**側。
///
/// 教育部《國語注音符號手冊》：直式注音時注文佔字級一半的空間（國字 30:30、注音 30:15），
/// 單個注音符號是 3/10 字級（9:9）。`size` 是注文的**佔位**字號（預設 1/2）；
/// 要嚴格照手冊的比例，把 `size` 設成 `0.3em`（符號本身的大小）。
///
/// 聲調符號照一般排法寫在音節後面（二、三、四聲）或音節前面（輕聲）；
/// 要讓調號落在「字音最後一個符號的右上角」，用 `tw-zhuyin`（它會把調號交給
/// `side-note` 的 `offsets` 處理）。
///
/// - `base`：被注音的字（`str`）。
/// - `reading`：注音（`str`），聲調符號照一般排法寫在音節後。
/// - `kind` / `size` / `side` / `spread` / `align` / `offsets`：透傳給 `side-note`。
#let tw-bopomofo(
  base,
  reading,
  kind: "group",
  size: 0.5em,
  side: "right",
  spread: true,
  align: "center",
  offsets: none,
) = side-note(
  base,
  reading,
  kind: kind,
  size: size,
  side: side,
  spread: spread,
  align: align,
  offsets: offsets,
)

/// 內部：聲調符號。`1` 陰平（省略不標）、`2` 陽平 ˊ、`3` 上聲 ˇ、`4` 去聲 ˋ、`5` 輕聲 ˙。
#let tw-tone-marks = ("1": "", "2": "ˊ", "3": "ˇ", "4": "ˋ", "5": "˙")

/// 把音節與聲調組成注音字串（教育部《國語注音符號手冊》「調號說明表」）：
///
/// - 陰陽上去四聲：標注在字音**最後一個符號右上角**——直式注音時寫在音節後面
///   （嚴格位置見 `tw-zhuyin`：右上角並向上回返半個符號空間）。
/// - 輕聲：直式注音標注在字音**上方**，所以寫在音節**前面**。
/// - 陰平：注音時省略不標。
///
/// - `syllables`：音節（`str` 或 `str` 陣列）。
/// - `tones`：聲調（`int` 或 `int` 陣列；`1`–`5`，預設全部 `1`）。
/// - 返回：注音字串（音節之間以空格分隔）。
#let tw-bopomofo-reading(syllables, tones: 1) = {
  let ss = if type(syllables) == str { (syllables,) } else { syllables }
  let ts = if type(tones) == int { (tones,) } else { tones }
  ss
    .enumerate()
    .map(((i, s)) => {
      let t = if i < ts.len() { ts.at(i) } else { 1 }
      let mark = tw-tone-marks.at(str(t), default: "")
      if t == 5 { mark + s } else { s + mark }
    })
    .join(" ")
}

/// 注音的完整排法：每個字一個盒子，注音整體向基字置中，調號落在正確位置。
///
/// 依教育部《國語注音符號手冊》與 CLReq 5.5.3：
///
/// - 注音在基字**右側**；注文整體垂直向基字置中對齊（CLReq 5.5.3.2）。
/// - 陰陽上去四聲的調號標注在字音**最後一個符號的右上角**，直式注音向上回返半個符號空間
///   （CLReq 5.5.3.3）——用 `side-note` 的 `offsets` 把調號往行首挪半個符號、往頁面右挪半個符號。
/// - 輕聲的調號標注在字音**前方**（直式在字音上方），所以排在音節的第一個符號之前。
/// - 陰平省略不標。
///
/// 調號的偏移量以**注音符號的字級**為單位（半個符號空間 = `0.5 × size`）。
///
/// ```typst
/// #tw-zhuyin("中文", ("ㄓㄨㄥ", "ㄨㄣ"), tones: (1, 2))
/// #tw-zhuyin("東西", ("ㄉㄨㄥ", "ㄒㄧ"), tones: (1, 5))
/// ```
///
/// - `base`：被注音的字（`str`）。
/// - `syllables`：音節陣列（與 `base` 等長；或單一 `str`）。
/// - `tones`：聲調（`int` 或 `int` 陣列；`1`–`5`）。
/// - `size`：注文字號（見 `tw-bopomofo`）。
#let tw-zhuyin(base, syllables, tones: 1, size: 0.5em) = context {
  let bs = if type(base) == str { base.clusters() } else { () }
  let ss = if type(syllables) == str { (syllables,) } else { syllables }
  let ts = if type(tones) == int { (tones,) } else { tones }
  if bs.len() == 0 {
    side-note(base, tw-bopomofo-reading(ss, tones: ts), kind: "group", size: size, side: "right", spread: true)
  } else {
    let u = em-abs(size) / text.size // 注音符號字級相對基字的比例
    bs
      .enumerate()
      .map(((i, ch)) => {
        let syl = if i < ss.len() { ss.at(i) } else { "" }
        let t = if i < ts.len() { ts.at(i) } else { 1 }
        let mark = tw-tone-marks.at(str(t), default: "")
        let syms = syl.clusters()
        let items = if mark == "" { syms } else if t == 5 { (mark,) + syms } else { syms + (mark,) }
        // 注音整體向基字置中：注音比基字長時往行首挪半個差額（em 的數字）
        let wn = items.map(c => measure(text(size: size, c)).width).fold(0pt, (a, b) => a + b)
        let shift = -(wn - measure(ch).width) / 2 / text.size
        let offs = items.map(_ => (shift, 0))
        let offs = if mark == "" or t == 5 {
          offs
        } else {
          // 調號在最後一個符號的右上角：往行首半個符號、往頁面右半個符號
          offs.enumerate().map(((k, o)) => if k == items.len() - 1 { (o.at(0) - 0.5 * u, o.at(1) - 0.5 * u) } else { o })
        }
        side-note(ch, items.join(), kind: "group", size: size, side: "right", spread: false, offsets: offs)
      })
      .join()
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 標題：占行
// ─────────────────────────────────────────────────────────────────────────────

/// 各級標題的字級倍率（相對正文）。CLReq 7.1.3.2 的例子：正文 9pt、小標 10pt、
/// 中標 12pt、大標 14pt。
#let tw-heading-sizes = ("1": 14 / 9, "2": 12 / 9, "3": 10 / 9, "4": 1.0)

/// 內部：當前段落的實際行間（用 `measure` 量兩行文字的厚度反推，不依賴 `par.leading` 的相對長度）。
#let tw-leading() = measure(box(width: 1em, height: auto)[田田]).height - 2 * text.size

/// 標題（CLReq 7.1.3：標題以「占幾行空間」設計，稱作「占行」；定版要求寫成
/// 「單行標題占三行」「雙行標題占五行」）。
///
/// 標題自己排 k 行時，`lines: auto` 取 `2k + 1` 行（單行占三行、雙行占五行）；
/// 也可以直接給 `lines`。占位厚度 = `N × (字級 + 行間) − 行間`，
/// 與 `book` 的 `line-pitch` 一致，所以**不改變後面行的位置**。
///
/// - `level`：1（大標）～ 4（小標），決定字級倍率（`tw-heading-sizes`）。
/// - `lines`：占幾行；`auto` = `2k + 1`。
/// - `size`：覆蓋字級（長度；`auto` = 按 `level`）。
/// - `alignment`：標題文字在占位裡的對齊（轉置空間；預設置中）。
/// - `pagebreak`：`none` / `"page"`（換頁）/ `"odd"`（單頁起，CLReq 7.1.3.3）。
/// - `body`：標題文字。
#let tw-heading(
  level: 1,
  lines: auto,
  size: auto,
  alignment: center + horizon,
  pagebreak: none,
  body,
) = layout(region => context {
  let base = text.size
  let leading = tw-leading()
  let hsize = if size == auto { tw-heading-sizes.at(str(level), default: 1.0) * base } else { size }
  let k = calc.max(1, int(calc.ceil(measure(text(size: hsize, body)).width / region.width)))
  let n = if lines == auto { 2 * k + 1 } else { lines }
  let thick = n * (base + leading) - leading
  if pagebreak == "odd" {
    pagebreak(to: "odd", weak: true)
  } else if pagebreak == "page" {
    pagebreak(weak: true)
  }
  block(
    width: 100%,
    height: thick,
    spacing: leading,
    align(alignment, {
      set text(size: hsize)
      set par(leading: (hsize / base) * leading, first-line-indent: 0em)
      body
    }),
  )
})

// ─────────────────────────────────────────────────────────────────────────────
// 中西文間距
// ─────────────────────────────────────────────────────────────────────────────

/// 中西文間距（CLReq 2.1.3：漢字與西文字母、阿拉伯數字間使用不多於四分之一個漢字寬的
/// 字距或空白；西文出現在行首或行尾時不加入空白）。
///
/// 內核本來就會自動插入 1/4 em（`text(cjk-latin-spacing: auto)`）；這個 show rule 是
/// 為了**自訂間距**與**明確控制**而存在，所以會先把內核的自動間距關掉
/// （`text(cjk-latin-spacing: none)`），再自己插 `h(amount, weak: true)`
/// （weak 讓行首行尾的空白自動收掉）。
///
/// - `amount`：間距（預設 `0.25em`）；`auto` 表示不裝這個規則，沿用內核的自動間距。
/// - `body`：作用域內剩餘內容。
///
/// 局限：正則只在**同一個 text 元素內**匹配，所以「漢字｜縦中横盒子」之間插不進間距
/// （這時靠 `tw-book` 傳給 `tcy-rule` 的 `gap`），盒子內部（縦中横的數字、注音的注音層）
/// 也不會被插入——因為它們不是「漢字＋西文」相鄰的 text 元素。
#let tw-latin-gap(amount: 0.25em, body) = {
  if amount == auto {
    body
  } else {
    set text(cjk-latin-spacing: none)
    show regex("([\p{Han}])([A-Za-z0-9])|([A-Za-z0-9])([\p{Han}])"): it => context {
      if marginal-off.get() {
        it
      } else {
        let m = it.text.match(regex("([\p{Han}])([A-Za-z0-9])|([A-Za-z0-9])([\p{Han}])"))
        let c = m.captures
        // 沒命中的捕獲組是 `none`（不是空字串），所以要先判 `none`
        if c.at(0) != none and c.at(0) != "" {
          c.at(0) + h(amount, weak: true) + c.at(1)
        } else {
          c.at(2) + h(amount, weak: true) + c.at(3)
        }
      }
    }
    body
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 正立圖表
// ─────────────────────────────────────────────────────────────────────────────

/// 正立圖片：把內容逆時針轉 90° 抵消頁面層的順時針旋轉（`core.typ` 的 `upright`），
/// 圖片在頁面上正立。
///
/// 參數的語義是**頁面上**的尺寸：`width` 是圖片橫跨幾列的寬度、`height` 是沿行方向的長度。
/// 百分比是相對「行長」，在豎排裡通常不是你要的，建議給 `em` / `pt`。
///
/// 這裡寫 `upright(image(path, …))` 而不是轉調 `core.typ` 的 `upright-image`：
/// `image()` 的相對路徑按**調用處所在文件**解析，預設裡轉調會讓路徑相對 `presets/`。
///
/// - `path`：圖片路徑。
/// - `width` / `height` / `fit` / `alt` / `format` / `scaling` / `icc`：透傳給 `image`。
#let tw-image(
  path,
  width: auto,
  height: auto,
  fit: "contain",
  alt: none,
  format: auto,
  scaling: auto,
  icc: auto,
) = upright(image(
  path,
  width: width,
  height: height,
  fit: fit,
  alt: alt,
  format: format,
  scaling: scaling,
  icc: icc,
))

/// 正立圖表：圖表內容正立（`core.typ` 的 `upright`），標題排在圖表的左側或右側
/// （CLReq 2.1.2：直排時圖表的標題或說明文字放在圖、表的左側或右側）。
///
/// - `body`：圖表內容（圖片、表格、程式碼……）。
/// - `caption`：標題或說明文字；`none` 表示不要。
/// - `caption-side`：`"right"`（預設，標題在圖的右側 = 頁面右）或 `"left"`。
/// - `gap`：圖與標題的間距。
/// - `caption-size`：標題字號。
#let tw-figure(body, caption: none, caption-side: "right", gap: 0.5em, caption-size: 0.8em) = block({
  let fig = block(spacing: 0pt, align(center + horizon, upright(body)))
  if caption == none {
    fig
  } else {
    let cap = block(spacing: 0pt, text(size: caption-size, caption))
    if caption-side == "right" {
      cap
      v(gap)
      fig
    } else {
      fig
      v(gap)
      cap
    }
  }
})

// ─────────────────────────────────────────────────────────────────────────────
// 縦中横
// ─────────────────────────────────────────────────────────────────────────────

/// 西文縮寫逐字母正立（CLReq 2.1.3：單一字或首字母縮略詞如 GDP，用與漢字相同的書寫方向
/// 依字母排列，無須轉向；採用與漢字等寬的字體或全角字符）。
///
/// 每個字母一個 `text` 元素（豎排下單獨的字母本來就正立）並開 `fwid` 全角字形，
/// 整組包成一個不可斷的盒子。
///
/// - `body`：縮寫（`str` 或純文字內容塊，如 `PC`、`DNA`）。
#let tw-tcy-latin(body) = {
  let cs = plain-str(body).clusters()
  cs.map(c => text(features: ("fwid",), c)).join()
}

// ─────────────────────────────────────────────────────────────────────────────
// 書籍模板
// ─────────────────────────────────────────────────────────────────────────────

/// 繁體中文豎排書籍模板。
///
/// 依據與預設值：
///
/// - `lang: "zh"`、`region: "TW"`：內核按此選 CNS 標點風格（CLReq 的臺灣式標點）。
/// - `spread: "single"`：行距下限 1.5zw（單面裝，CLReq 5.6.1：行距不應小於字號的一半）；
///   `"double"`：1.625zw（雙面裝 5/8 字號）。`spread: none` 時用 `line-pitch`。
/// - 右裝訂、奇數頁在左：`book` 的 `binding: right`。
/// - 書眉在書口（小口）側、頁碼在下方書口側：CLReq 對臺灣直排書的常見做法
///   （書眉也可放在天頭，傳 `header-side: "left"` / `"right"` 固定一側）。
/// - `tcy: true`、`tcy-digits: 3`、`tcy-min-digits: 2`：CLReq 2.1.3 的「縱中橫」用於 2–3 位數字。
/// - `punct: "noto"`：標點校正表；`none` 表示不校正（字體已提供居中字形時）。
///
/// 參數：
///
/// - `paper` / `font-size` / `chars-per-line` / `lines` / `line-pitch` / `margin`：透傳給 `book`。
/// - `spread`：`"single"`（1.5zw）/ `"double"`（1.625zw）/ `none`（用 `line-pitch`）。
/// - `title`：書眉的預設內容。
/// - `header` / `footer`：覆蓋書眉／頁碼（`none` 表示不要）。
/// - `header-side` / `number-side`：`"outer"`（書口）/ `"inner"`（訂口）/ `"left"` / `"right"`。
/// - `font`：字體候選鏈，預設 `tw-fonts`。
/// - `punct`：見上；`punct-style`：`"centered"`（臺灣式）/ `"corner"`（日式・大陸式）。
/// - `tcy` / `tcy-digits` / `tcy-min-digits`：自動縱中橫。
/// - `tcy-gap`：縦中横盒子前後的間距（`core.typ` 的 `tcy-rule(gap:)`，CLReq 2.1.3 的
///   1/4 字寬；`h(weak: true)` 所以行首行末自動消失）。
/// - `latin-gap`：中西文間距；`auto`（預設）沿用內核的自動 1/4 em，給長度就改用
///   `tw-latin-gap` 的 show rule（同時當作 `tcy-gap`）。
#let tw-book(
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 40,
  lines: 18,
  line-pitch: 1.5,
  spread: none,
  margin: auto,
  title: none,
  header: auto,
  // 奇數頁 / 偶數頁各自的書眉（中華書局本式：奇數頁篇名、偶數頁書名）；auto = 用 header。
  header-odd: auto,
  header-even: auto,
  footer: auto,
  page-offset: 0,
  header-side: "outer",
  number-side: "outer",
  font: tw-fonts,
  // 內核現在會自己把臺灣體例的點號放到 em 盒正中（CLReq 2.1.2），而且保留禁則與
  // 標點擠壓；`tw-punct-shift` 用 box + move 挪字形，會破壞這兩者，所以預設關掉。
  // 需要舊行為（例如內核沒帶豎排標點校正時）才顯式傳 `punct: "noto"`。
  punct: none,
  punct-style: "centered",
  punct-adjust: "auto",
  // 兩端對齊（CLReq 的行末調整）。嚴格字格版面（如台大本）傳 false：列內字距恆為 1em。
  justify: true,
  tcy: true,
  tcy-digits: 3,
  tcy-min-digits: 2,
  tcy-gap: 0.25em,
  latin-gap: auto,
  // 标题（`= ` 卷题 / 序题、`== ` 篇题）；台湾体例用仿宋
  heading-size: 1.5em,
  heading-sub-size: 1.2em,
  heading-weight: "regular",
  heading-font: ("FangSong", "Noto Serif CJK TC"),
  heading-after: 1em,
  // 书名号：默认不替换《…》（台湾体例保留书名号）
  shuming: false,
  shuming-color: auto,
  body,
) = {
  let pitch = if spread == "single" {
    1.5
  } else if spread == "double" {
    1.625
  } else {
    line-pitch
  }
  // 書眉 / 頁碼畫在**頁面前景**裡（豎排），走 core 的 `page-fore`（`marginal-v` 引擎）。
  // 不能用 typst 的 header / footer：內核只轉置正文流，頁眉區仍按頁面座標橫排，
  // 書眉會被攤開在整頁寬上（實測）。
  let g = layout-geom(
    paper: paper,
    font-size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: pitch,
    margin: margin,
  )
  let fore = page-fore(
    g,
    title: title,
    header: header,
    header-odd: header-odd,
    header-even: header-even,
    header-side: header-side,
    header-size: 0.8 * font-size,
    number: true,
    numbering: "1",
    footer: footer,
    number-side: number-side,
    number-size: 0.8 * font-size,
    page-offset: page-offset,
  )

  show: book.with(
    preset: "tw",
    paper: paper,
    font-size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: pitch,
    margin: margin,
    header: none,
    footer: none,
    foreground: fore,
    page-offset: page-offset,
    punct-adjust: punct-adjust,
    justify: justify,
  )
  set text(font: font)
  // `tw-punct-shift(font: none)` 直接回傳 body，所以這裡無條件安裝（`show` 規則裝在 `if` 塊裡
  // 不會外洩，見 `tw-punct-shift` 的說明）。
  show: tw-punct-shift.with(font: punct, style: punct-style)
  show: tcy-rule.with(
    enable: tcy,
    digits: tcy-digits,
    min-digits: tcy-min-digits,
    gap: if latin-gap == auto { tcy-gap } else { latin-gap },
  )
  show: tw-latin-gap.with(amount: latin-gap)
  show heading: it => heading-rule(
    it,
    base: font-size,
    size: heading-size,
    sub-size: heading-sub-size,
    weight: heading-weight,
    font: heading-font,
    after: heading-after,
  )
  show: shuming-rule.with(enable: shuming, color: shuming-color)
  body
}

// ───────────────────────── 源文档标记 ─────────────────────────

/// 源文档标记：`#zhu` / `#yin` / `#u` 的实现（实例把它交给 `load-source`）。
#let tw-marks(note-size: 0.75em, quote-cells: 3, xian-color: auto) = source-marks(
  note: (b) => as-note(inline-note-line(b, size: note-size)),
  quote: (b) => quote-block(b, cells: quote-cells),
  xian: (b) => xian-mark(b, color: xian-color),
)
