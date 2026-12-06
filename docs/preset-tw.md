# 港台繁體預設 `presets/tw.typ`

港台繁體（臺灣 / 香港）直排預設。依據：

- **CLReq**：W3C《Requirements for Chinese Text Layout 中文排版需求》<https://www.w3.org/TR/clreq/>
  （條文號依 2026-09-01 Group Note Draft）。
- **標點手冊**：教育部《重訂標點符號手冊》（2008 修訂）
  <https://language.moe.gov.tw/001/Upload/FILES/SITE_CONTENT/M0001/HAU/h1.htm> … `h15.htm`
  （各符號的「位置」欄與直式說明圖）。
- **注音手冊**：教育部《國語注音符號手冊》
  <https://language.moe.gov.tw/001/Upload/files/SITE_CONTENT/M0001/deploy/html_ch/index.html>
  （「國字注音比例參考圖」30:30 / 30:15 / 9:9、「調號說明表」）。

樣張：`examples/tw.typ`（9 頁，輸出在 `examples/out/tw-{p}.png`）。
測試：`tests/tw.typ`（編譯成功即通過；量測值可用 `typst query tests/tw.typ "<tategaki-measure>"` 讀出）。

坐標系提醒（豎排）：`measure` 的 `width` = 沿行方向（頁面上向下），`height` = 行厚（頁面上自右向左）；
頁面右 = 轉置空間 `-y`，頁面左 = `+y`；行尾（頁面下）= `+x`。

---

## 1. 書籍模板

### `tw-book(...)`

繁體中文豎排書籍模板（包 `core.typ` 的 `book`，`preset: "tw"`）。

| 參數 | 預設 | 說明與依據 |
|---|---|---|
| `paper` | `"a5"` | 透傳 `book`（`papers` 表） |
| `font-size` | `10pt` | 1zw |
| `chars-per-line` | `40` | 字詰め |
| `lines` | `18` | 行數 |
| `line-pitch` | `1.5` | 行送（zw）；`spread` 給了就被它覆蓋 |
| `spread` | `none` | `"single"` → 1.5zw（CLReq 5.6.1：單面裝行距不應小於字號的一半）；`"double"` → 1.625zw（雙面裝 5/8 字號）；`none` → 用 `line-pitch` |
| `margin` | `auto` | `auto` 時按字詰め / 行數反推版心 |
| `title` | `none` | 書眉的預設內容 |
| `header` / `footer` | `auto` | `auto` = 書眉用 `title`、頁碼用 `counter(page)`；`none` = 不要 |
| `header-side` / `number-side` | `"outer"` | `"outer"`（書口）/ `"inner"`（訂口）/ `"left"` / `"right"`；CLReq 7.2：直排書的元資訊與頁碼可一併排在書口一側 |
| `font` | `tw-fonts` | 字體候選鏈 |
| `punct` | `"noto"` | `tw-punct-ink` 的鍵（`"noto"` / `"harano"` / `"jhenghei"` / `"pmingliu"`）或自訂字典；`none` = 不校正 |
| `punct-style` | `"centered"` | `"centered"`（臺灣式）/ `"corner"`（日式・大陸式），見 `tw-punct-shift` |
| `tcy` | `true` | 自動縦中横 |
| `tcy-digits` / `tcy-min-digits` | `3` / `2` | CLReq 2.1.3：2–3 位數字縦中横 |
| `tcy-gap` | `0.25em` | 縦中横盒子前後的間距（`core.typ` 的 `tcy-rule(gap:)`；`h(weak: true)` 所以行首行尾自動消失）；CLReq 2.1.3「不多於四分之一個漢字寬」 |
| `latin-gap` | `auto` | `auto` = 沿用內核的自動 1/4 em；給長度則改用 `tw-latin-gap` 的 show rule（同時當作 `tcy-gap`） |

右裝訂、奇數頁在左由 `book` 的 `binding: right` 決定（CLReq 2.1.2：直排書由左頁開始）。
`lang: "zh", region: "TW"` 讓內核選 CNS 標點風格。

### `tw-fonts`

字體候選鏈：Noto Serif CJK TC → Noto Serif TC → Source Han Serif TC → PMingLiU → MingLiU → 新細明體 → Microsoft JhengHei。

---

## 2. 標點

### 27 個標點的位置規則

| 組 | 字符 | 直排規則 | 依據 |
|---|---|---|---|
| 點號 `tw-punct-marks.stop` | 。，、；：？！． | 臺灣式：字面正中；日式 / 大陸式：字面右上角 | CLReq 2.1.2；標點手冊 h1–h5、h8、h9、h14（「占一個字的位置，居正中」） |
| 引號 | 「」『』 | 右旋 90°；開引號貼後字、閉引號貼前字 | CLReq A.5；標點手冊 h6 |
| 夾注號 | （）［］｛｝ | 右旋 90° | CLReq A.5；標點手冊 h7（「居正中」） |
| 書名號乙式 | 《》〈〉 | 右旋 90° | CLReq A.5；標點手冊 h12 |
| 破折號 / 刪節號 / 連接號 | — … － | 右旋 90°（刪節號佔兩格、六點居中） | CLReq 5.4.1、A.5；標點手冊 h10、h11 |
| 間隔號 | ・ | 不旋轉，字面正中 | CLReq A.5（不旋轉）；標點手冊 h14 |
| 分隔號 | ／ | 不旋轉（CLReq A.5 的 U+FF0F 不在右旋清單裡） | CLReq A.5 |

- `tw-punct-upright` = `("：", "；")`：這兩個點號在中文裡直橫排方向一致、**不旋轉**
  （CLReq 2.1.2「點號……直、橫排方向一致」；A.5 的右旋欄為空；標點手冊 h5 的直式說明圖是直立兩點）。
  內核在 CNS 風格下不會旋轉它們。
- `tw-punct-rotated`：CLReq A.5 標記為「直排時右旋 90°」的標點。字體有 `vert` 就用字體的旋轉字形，
  沒有就由內核的豎排字形回退自動側排——所以標點朝向**不依賴字體**。
- 行首行末約物（CLReq 6.3.2）：行首的開括號、行末的閉括號各壓半格；CNS 風格下點號不做
  行首行末壓縮，也不做連續約物壓縮。

### `tw-punct-shift(font: "noto", style: "centered", body)`

show rule：把**點號**與間隔號 `move` 到目標位置。引號、括號、書名號、破折號、刪節號、連接號
不動（交給字體 `vert` 與內核回退）。

| 參數 | 預設 | 說明 |
|---|---|---|
| `font` | `"noto"` | `tw-punct-ink` 的鍵，或自訂的 `字符 -> (cx, cy, 墨寬, 墨高)` 字典（頁面座標、em）；舊式的 `字符 -> (dx, dy)` 位移表也吃 |
| `style` | `"centered"` | `"centered"`：墨心移到字面正中（臺灣式）；`"corner"`：墨跡右上角貼字面框右上角（日式 / 大陸式），邊距 `tw-punct-corner-margin` = `(right: 0.08, top: 0.08)` em |
| `body` | — | 作用域內剩餘內容 |

只讀 `marginal-off` 的 show rule 不會命中書眉 / 頁碼。

### `tw-punct-ink` / `tw-punct-shifts` / `tw-punct-shifts-for(ink, style:)` / `tw-punct-target(style, w, h)`

- `tw-punct-ink`：實測的墨跡位置表 `字體鍵 -> (字符 -> (cx, cy, 墨寬, 墨高))`，`cx` 向頁面右、`cy` 向頁面下，
  相對 1em 字面框中心。量測腳本（40pt、200ppi、每個字符一頁）與 5 字體 × 33 字符的完整表已經刪除，
  留下的就是下面這張校正表；換字體或換內核構建需要重新量（渲染一組樣張對比即可）。
- `tw-punct-shifts-for`：把實測墨跡與目標位置換算成 `core.typ` 的 `punct-shift` 用的 `(dx, dy)`
  （轉置空間：`dx` 沿行向下、`dy` 向頁面左），公式 `(dx, dy) = (ty − cy, cx − tx)`。
- `tw-punct-shifts`：各字體在 `centered` 風格下的位移表（由上面的函數算出）。

現有實測：

| 字體鍵 | 字體 | 點號位置（未校正） |
|---|---|---|
| `noto` | Noto Serif CJK TC | 八個點號本來就居中（\|cx\|, \|cy\| ≤ 0.1em） |
| `harano` | Harano Aji Mincho（日文） | 。，、．在右上角；；：？！居中 |
| `jhenghei` | Microsoft JhengHei UI | 。、．居中；，在右上角；；：？！在右半、垂直居中 |
| `pmingliu` | PMingLiU / MingLiU | 舊實測；**本機只裝了 ExtB 字面，量不到，數據可能過時** |

**校正表與內核構建綁定**：換字體或換內核構建後需要重新量（渲染一組樣張對比）。

---

## 3. 行間線（專名號 / 私名號 / 書名號）

直排時行間線在文字**左**側、著重號在**右**側（CLReq 5.6.1「雙面裝」）。行間線的長度應與所標內容一致、
不能任意從中斷開；相鄰兩個專名 / 書名時相鄰一側要縮短（不超過 1/8 em）。

### `tw-xian(body, stroke: 0.5pt, gap: 0.12em)`

專名號。實作是 `core.typ` 的 `side-line(side: "left")` = `overline`：豎排下畫在列的左側、貼著行的 em 盒，
**隨文字跨列斷開**（每列一段）。舊版用整塊不可斷的盒子，長專名會整個推到下一列。

- 依據：CLReq 5.6.1；標點手冊 h13「直行標在專名左旁，橫行標在專名之下」；CNS 11643 的直式私名號是 U+FE33 ︳。

### `tw-siming(body, stroke: 0.5pt, gap: 0.12em, double: false)`

私名號（專名號的舊稱：1919 年國語統一籌備會定名「私名號」，1930 年改稱「專名號」）。位置與線型同 `tw-xian`；
`double: true` 畫兩條平行線（歷史上的「人名用單線、地名用雙線」分工）。

### `tw-shuming(body, stroke: 0.5pt, gap: 0.12em, amp: 0.04em, period: 0.5em)`

書名號甲式（波浪線，CLReq：U+FE4F ﹏）。用 `curve` 逐段畫正弦，**每個字簇一個盒子**，
所以可以跨列斷開；同列內相鄰字簇的相位一致、連成一條。

- 依據：CLReq 5.6.1（行間線在左）、A.5（﹏ 直排時右旋 90°）、標點手冊 h12（書名號甲式：﹏﹏）。
- 實作：轉調 `core.typ` 的 `book-mark`（`plain-str` / `em-abs` / `wave-line`）。
  波浪線放在**零寬**行內盒裡——豎排下 `place` 在 `box` 裡仍佔行內空間，
  寫成 `box({ place(…); c })` 會讓盒子變成 2em 寬、波浪線整體錯位一格。
- 局限：`plain-str` 只取純文字內容塊；波浪線的振幅 / 週期要用 `em-abs` 換算成絕對長度（typst 不允許相對長度相除）。

乙式書名號（《》〈〉）直接用字符，走字體 `vert`。

---

## 4. 著重號 / 圈點

### `tw-zhuozhong(body, mark: "﹅", size: 0.5em, side: "right")`

著重號：每個字右側配一個 `﹅`，字號 1/2，與所標字符居中對齊（CLReq 5.3.1；可用 ● 或 •）。
`body` 可以是 `str` 或純文字內容塊。

### `tw-quandian(body, mark: "○", size: 0.5em, side: "right")`

圈點：位置與大小同著重號，符號用空心圓 `○`。CLReq 5.3.1 只列了 ● 與 •；○ 是古籍與日文圈點的常見形式。

---

## 5. 注音

### `tw-bopomofo(base, reading, kind: "group", size: 0.5em, side: "right", spread: true, align: "center", offsets: none)`

注音在字**右**側（`core.typ` 的 `side-note`，注音層 `place` 到盒外，不撐厚行）。
`size` 是注文的**佔位**字號：手冊的「國字注音比例參考圖」是國字 30:30、注音 30:15、單個符號 9:9，
所以佔位取 1/2；`size: 0.3em` 則是單個符號的大小。注文比基字長時按 2:1 規則撐開基字。

- 依據：CLReq 5.5.3（注音在右、佔字級一半、各符號 3:10、整體向基字置中）；注音手冊。

### `tw-zhuyin(base, syllables, tones: 1, size: 0.5em)`

每個字一個盒子；調號落在手冊要求的位置：

- 陰陽上去四聲：調號在**字音最後一個符號的右上角**，直式向上回返半個符號空間
  → 用 `side-note` 的 `offsets` 把調號往行首挪半個符號、往頁面右挪半個符號（CLReq 5.5.3.3；注音手冊「調號說明表」）。
- 輕聲：調號在字音**前方**（直式在字音上方），排在音節第一個符號之前。
- 陰平（`1`）：省略不標。

```typst
#tw-zhuyin("中文", ("ㄓㄨㄥ", "ㄨㄣ"), tones: (1, 2))
#tw-zhuyin("東西", ("ㄉㄨㄥ", "ㄒㄧ"), tones: (1, 5))
```

### `tw-bopomofo-reading(syllables, tones: 1)` / `tw-tone-marks`

把音節與聲調組成注音字串（調號在音節後，輕聲在音節前，陰平不標）。

---

## 6. 標題占行

### `tw-heading(level: 1, lines: auto, size: auto, alignment: center + horizon, pagebreak: none, body)`

CLReq 7.1.3：標題以「占幾行空間」設計（占行），定版要求寫成「單行標題占三行」「雙行標題占五行」。

- `lines: auto` → 標題自己排 k 行時占 `2k + 1` 行；也可以直接給 `lines`。
- 占位厚度 = `N × (字級 + 行間) − 行間`，行間用 `tw-leading()`（`measure` 兩行文字反推），
  與 `book` 的 `line-pitch` 一致，所以**不改變後面行的位置**。
- `level` 1–4 → 字級倍率 `tw-heading-sizes`（CLReq 7.1.3.2 的例子：正文 9pt、小標 10pt、中標 12pt、大標 14pt）。
- `pagebreak`: `none` / `"page"`（換頁）/ `"odd"`（單頁起，CLReq 7.1.3.3）。

---

## 7. 中西文間距

### `tw-latin-gap(amount: 0.25em, body)`

show rule：漢字與西文 / 數字之間插入 `h(amount, weak: true)`（weak 讓行首行尾的空白自動收掉）。

- 依據：CLReq 2.1.3「漢字與西文字母、阿拉伯數字間使用不多於四分之一個漢字寬的字距或空白；
  西文出現在行首或行尾時不加入空白」。
- 會先把內核的自動間距關掉（`text(cjk-latin-spacing: none)`）再自己插；`amount: auto` 則不裝規則。
- 只讀 `marginal-off`，不命中書眉 / 頁碼。

---

## 8. 正立圖表

### `tw-image(path, width:, height:, fit:, alt:, format:, scaling:, icc:)`

`core.typ` 的 `upright(image(...))`：`rotate(-90deg, reflow: true, …)` 抵消頁面層的順時針旋轉。
`width` / `height` 的語義是**頁面上**的寬 / 高。

> 預設裡寫 `upright(image(path, …))` 而不是轉調 `core.typ` 的 `upright-image`：`image()` 的相對路徑按調用處所在文件解析。

### `tw-figure(body, caption: none, caption-side: "right", gap: 0.5em, caption-size: 0.8em)`

圖表內容正立；標題排在圖的右側（預設）或左側（CLReq 2.1.2：直排時圖表的標題或說明文字放在圖、表的左側或右側）。

---

## 9. 縦中横

- `core.typ` 的 `tcy(body, fit:)`：嚴格 1zw × 1zw。
- `tw-book` 的 `tcy: true, tcy-digits: 3, tcy-min-digits: 2, tcy-gap: 0.25em`：2–3 位數字自動縦中横，
  盒子前後各留 1/4 em（CLReq 2.1.3；活字印刷時代原則上只用於 2–3 位數字）。

### `tw-tcy-latin(body)`

西文縮寫（如 `PC`、`DNA`、`GDP`）逐字母正立：每個字母一個 `text` 元素、開 `fwid` 全角字形，
整組包成一個不可斷的盒子（CLReq 2.1.3：單一字或首字母縮略詞用與漢字相同的書寫方向依字母排列）。

---

## 已知局限

1. **校正表與字體 / 內核綁定**：`tw-punct-ink` 是實測值，換字體或換內核構建要重新量。
   本機沒有真正的 PMingLiU（只有 ExtB 字面），`pmingliu` 的數據來自舊實測、可能過時。
2. **`tw-punct-shift` 只挪字形**：`move` 不改佔位寬度（實測被包住的標點仍參與內核的行首行末 / 連續約物擠壓），
   但兩端對齊時它不再是可以壓縮的行內元素。
3. **相鄰專名 / 書名的縮短**（CLReq 5.6.1「相鄰一側縮短，不超過 1/8 em」）沒有自動處理，
   `tw-xian` 的長度恆等於文字外框；需要時請在兩個專名之間插一個小空隙。
4. **`tw-latin-gap` 只在同一個 text 元素內匹配**：「漢字｜縦中横盒子」之間插不進間距，
   這時靠 `tw-book` 傳給 `tcy-rule` 的 `tcy-gap`；盒子內部（縦中横的數字、注音層）也不會被插入。
5. **`tw-shuming` 只吃純文字**：`plain-str` 取 `str` 或純文字內容塊的 `.text`，帶格式的內容會退化成單一字簇。
6. **注音調號的位置是近似**：教育部手冊要求調號在「字音最後一個符號右上角、直式向上回返半個符號空間」，
   `tw-zhuyin` 用 `side-note` 的 `offsets` 近似（往行首、往頁面右各半個注音符號字級）；
   輕聲符的「寬度不變、高度與基字比 1:15」沒有特別處理。
7. **`tw-heading` 的行間**用 `tw-leading()`（`measure` 反推），在 `par.leading` 不是相對長度時也成立，
   但它是「當前段落」的行間；`tw-heading` 與正文不在同一個 `par` 設定裡時要留意。
8. **page-level 的 show rule 擋不住**：只讀 `marginal-off` / `tcy-off` 的規則不會命中書眉頁碼，
   使用者自己寫的任意 `#show` 擋不住（typst 沒有遮斷機制）。
9. **`tw-figure` 的標題不編號**：只負責位置（左右）與正立，不做圖表編號與交叉引用。
