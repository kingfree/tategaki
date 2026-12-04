# 日文预设 `presets/ja.typ`

把 **JLReq（日本語組版処理の要件）** 相关的默认值填进 `core.typ` 的通用引擎。
规范来源：

- W3C JLReq <https://www.w3.org/TR/jlreq/>（原本地副本已删；需要检索时直接打开上面的 URL）
- JIS X 4051（只在 JLReq 的引述范围内引用；圏点用文字表另据维基「圏点」条所载 JIS X 4051 表）
- jlreq-d（[5 ルビと圏点の配置処理](https://lists.w3.org/Archives/Public/public-i18n-archive/2025OctDec/0046.html)，W3C public-i18n-archive 2025-10）——JLReq 本身没有规定「圏点とルビの併用」
- jlreq（LaTeX）パッケージの既定値 —— JLReq 没有给出按级别的行取り数
- 青空文庫の注記慣行 —— `｜親文字《ルビ》`

样张：`examples/ja.typ`（12 页）。排印断言：`tests/ja.typ`（断言失败 = 编译失败）。

---

## 函数一览

| 函数 | 作用 | 依据 |
|---|---|---|
| [`ja-book`](#ja-book) | 竖排书籍模板（右綴じ・柱・ノンブル・自动縦中横） | JLReq 2.2.3 / 2.6.1 / 2.6.2 / 2.6.3 / 3.2.5 |
| [`ja-ruby-mono`](#ja-ruby-mono--ja-ruby-jukugo--ja-ruby-group) | モノルビ | JLReq 3.3.5 |
| [`ja-ruby-jukugo`](#ja-ruby-mono--ja-ruby-jukugo--ja-ruby-group) | 熟語ルビ | JLReq 3.3.7 |
| [`ja-ruby-group`](#ja-ruby-mono--ja-ruby-jukugo--ja-ruby-group) | グループルビ（2:1） | JLReq 3.3.6 |
| [`ja-ruby-text`](#ja-ruby-text) | 青空文庫式の注音（`｜親文字《ルビ》`） | JLReq 3.3.3–3.3.7 + 青空文庫の慣行 |
| [`ja-warichu`](#ja-warichu--ja-warichu-pair) | 割注（自动拆两行） | JLReq 3.4.2 |
| [`ja-warichu-pair`](#ja-warichu--ja-warichu-pair) | 割注（显式两行） | JLReq 3.4.2 |
| [`ja-kenten`](#ja-kenten) | 圏点（ゴマ点） | JLReq 3.3.9 |
| [`ja-bouten`](#ja-bouten) | 圏点（7 种 + 符号指定） | JLReq 3.3.9 / JIS X 4051 |
| [`ja-bousen`](#ja-bousen) | 傍線（右 / 左） | JLReq 3.3.9 注 / 2.4.2 注 / 2.5.1 |
| [`ja-kenten-ruby`](#ja-kenten-ruby) | 圏点＋ルビ（圏点が外側） | jlreq-d §5.6.2 |
| [`ja-heading`](#ja-heading) | 行取り見出し | JLReq 4.1.6 / 2.5.2 / 4.1.3 / 4.1.7 |
| [`ja-bochu`](#ja-bochu) | 行間注 | JLReq 4.2.1 注 / 2.5.2 |
| [`ja-super`](#ja-super--ja-sub) | 上付き添え字（親文字の右） | JLReq 3.7.1 / 2.5.1 |
| [`ja-sub`](#ja-super--ja-sub) | 下付き添え字（親文字の左） | JLReq 3.7.1 / 2.5.1 |
| [`ja-upright`](#ja-upright) | ページ上に正立させる | —（カーネルの回転の打ち消し） |
| [`ja-image`](#ja-image) | 正立画像 | JLReq 4.3.3 |
| [`ja-figure`](#ja-figure) | 図版（図題は図の下 / 右） | JLReq 4.3.3 |
| [`ja-tcy-latin`](#ja-tcy-latin) | 西文略語の縦中横 | JLReq 3.2.5 |

---

## `ja-book`

```typst
#let ja-book(
  paper: "a5", font-size: 10pt, chars-per-line: 44, lines: 18, line-pitch: 1.7,
  margin: auto, title: none, header: auto, header-odd: auto, header-even: auto,
  header-mode: "both", header-side: "outer", header-indent: 0pt, header-gap: auto,
  number: true, numbering: "1", number-side: "outer", number-indent: 0pt, number-gap: auto,
  font: none, tcy: true, tcy-digits: 2, body,
)
```

| 参数 | 默认 | 依据 |
|---|---|---|
| `paper` / `font-size` / `chars-per-line` / `lines` / `margin` | `a5` / `10pt` / `44` / `18` / `auto` | 与 `bench` 的对标规格一致（`docs/benchmark.md` §1） |
| `line-pitch` | `1.7`（行送 1.7zw = 字 1zw + 行间 0.7zw） | JLReq 2.4.2 注：行間にルビ・圏点・傍線などを配置しても行間は一定。0.7zw 足以容纳 1/2 字号的ルビ／圏点 |
| 右綴じ・奇数页在左 | 固定（`book` 的 `binding: right`） | JLReq 2.2.3（縦組は右綴じ）、2.6.2 注（右ページが偶数、左ページが奇数） |
| `header-gap` / `number-gap` | `auto` = 1 × `font-size` | JLReq 2.6.1 a：柱・ノンブルと基本版面との上下方向の最低の空き量は基本版面の文字サイズの全角アキ |
| 柱 / ノンブル的位置 | `header-side` / `number-side`，默认 `"outer"`（天頭小口 / 地側小口）；可给 `"inner"`（ノド寄り）/ `"left"` / `"right"` | JLReq 2.6.1（天・小口寄りに柱） |
| `header-odd` / `header-even` / `header-mode` | 両柱方式 | JLReq 2.6.3 |
| `header-indent` / `number-indent` | `0pt` | JLReq 2.6.1 b（0 又は 1em） |
| `tcy` / `tcy-digits` | `true` / `2` | JLReq 3.2.5（短い数字列は縦中横） |
| `numbering` | `"1"` | typst 支持 `"1"` `"a"` `"A"` `"i"` `"I"` 与**漢数字 `"一"`**（`"一、2"` 这种混排也可以）；全角数字 `"１"` 不支持 |

`margin: auto` 时按字詰め・行数反推版心；柱 / ノンブル是横排的页边内容，`tcy-rule` 在其中被 `tcy-off` 挡掉（否则 2 位数字会躺倒）。

---

## `ja-ruby-mono` / `ja-ruby-jukugo` / `ja-ruby-group`

```typst
#let ja-ruby-mono   = side-note.with(kind: "mono",   size: 0.5em, side: "right", align: "center")
#let ja-ruby-jukugo = side-note.with(kind: "jukugo", size: 0.5em, side: "right", align: "center")
#let ja-ruby-group  = side-note.with(kind: "group",  size: 0.5em, side: "right", spread: true)
```

| 参数 | 默认 | 依据 |
|---|---|---|
| `base` | — | 親文字（`str`；`group` 时也可以是 `content`） |
| `reading` / `readings` | — | `mono` / `jukugo` 是与亲文字等长的数组；`group` 是一个 `str` |
| `size` | `0.5em` | JLReq 3.3.3：ルビの文字サイズは親文字の 1/2 |
| `side` | `"right"` | JLReq 3.3.4：縦組では親文字の右側 |
| `align` | `"center"` | JLReq 3.3.5：中付き（肩付きは `"start"`） |
| `spread` | `true` | JLReq 3.3.6 / JIS X 4051：長さ不一致は 2:1（字間 2u・両端 1u）で調整 |

熟語ルビ（`jukugo`）在任一注音 ≥3 字时退化为グループルビ（JLReq 3.3.7）。

---

## `ja-ruby-text`

```typst
#let ja-ruby-text(body, auto-base: "kanji", kind: auto, size: 0.5em, side: "right")
```

把青空文庫式の注音标记转成 `side-note`。`#show: ja-ruby-text` 挂到作用域上就能直接排青空文库文本。

| 参数 | 默认 | 说明 |
|---|---|---|
| `auto-base` | `"kanji"` | `｜` がないとき親文字をどこまで遡るか。`"kanji"` = 《》の直前の**漢字連続**（々〆ヵヶを含む、青空文庫の慣行；仮名にルビを振るときは `｜` で明示）。`"kanji-kana"` = 直前の漢字・仮名連続 |
| `kind` | `auto` | `auto`：親文字 1 字ならモノルビ、2 字以上なら熟語ルビ（各親文字の注音が 2 字以下ならモノルビ、3 字以上でグループルビに退化）。`"mono"` / `"jukugo"` / `"group"` で明示も可 |
| `size` | `0.5em` | JLReq 3.3.3 |
| `side` | `"right"` | JLReq 3.3.4 |

**注音の分割**：`｜漢字《かんじ》` は注音を親文字数で均分（余数は前の段へ）して `かん` / `じ`、
`｜蝸牛《かたつむり》` は `かた` / `つむり`（3 字が含まれるのでグループルビに退化）。
熟字訓（`｜紫陽花《あじさい》`）は辞書なしでは判定できないので `kind: "group"` を明示する
（既定の `auto` は `あじ` / `さ` / `い` に分割してモノルビになる）。

注意：这是 show rule，柱 / ノンブルなどのページ余白の内容にも掛かる。余白に `《》` を書かないこと。

---

## `ja-warichu` / `ja-warichu-pair`

```typst
#let ja-warichu = inline-note.with(size: 0.5em, bracket: ("（", "）"), bracket-scale: 2, gap: 0pt)
#let ja-warichu-pair(first, second, size: 0.5em, bracket: ("（", "）"), bracket-scale: 2, gap: 0pt)
```

| 参数 | 默认 | 依据 |
|---|---|---|
| `size` | `0.5em` | JLReq 3.4.2：一般に 6 ポイント程度（本文 10pt の 1/2） |
| `bracket` / `bracket-scale` | `("（", "）")` / `2` | JLReq 3.4.2：割注全体の先頭・末尾を、割注の幅と同じ文字サイズの括弧でくくる（＝注文字号の 2 倍） |
| `gap` | `0pt` | JLReq 3.4.2：割注そのものの行間は一般に 0 |
| `first` / `second` | — | 显式两行（`ja-warichu` 传 `str` 时按 `split-2` 自动拆） |

**既知の限界（JLReq 3.4.3 との差距）**：割注は不可断の行内盒。一列排不下时整体推到下一列，
不做 JLReq 3.4.3「割注を本文の 2 行又は 3 行にわたって配置する」拆开处理（Figure 148 / 149）。
JLReq 3.4.3 の注も「3 行にわたって配置される例はほとんどない．このような注になるのであれば，
別の形式の注にすることを検討する必要がある」としている。

---

## `ja-kenten`

```typst
#let ja-kenten = emphasis-mark.with(mark: "﹅", size: 0.5em, side: "right")
```

圏点（ゴマ点）。JLReq 3.3.9：文字サイズは親文字の 1/2、縦組では親文字の右側に接して中心そろえ。

---

## `ja-bouten`

```typst
#let ja-bouten(body, kind: "goma", mark: none, size: 0.5em, side: "right")
```

| `kind` | 符号 | 码位 | 依据 |
|---|---|---|---|
| `"goma"`（默认） | ﹅ | U+FE45 SESAME DOT | JLReq 3.3.9（縦組ではゴマ点） |
| `"shirogoma"` | ﹆ | U+FE46 | JIS X 4051 の圏点用文字（白ゴマ） |
| `"maru"` | ● | U+25CF BLACK CIRCLE | JIS X 4051（黒丸） |
| `"shiro"` | ○ | U+25CB WHITE CIRCLE | JIS X 4051（白丸） |
| `"nijumaru"` | ◎ | U+25CE BULLSEYE | JLReq 附录符号表（二重丸） |
| `"janome"` | ◉ | U+25C9 FISHEYE | JLReq 附录符号表（蛇の目） |
| `"batsu"` | × | U+00D7 MULTIPLICATION SIGN | **JLReq / JIS X 4051 の表には無い**（出版慣行）。别的字形用 `mark:` 覆盖 |
| `"bullet"` | • | U+2022 BULLET | JLReq 3.3.9（横組ではビュレット） |
| `"goma2"` | ‥ | U+2025 TWO DOT LEADER | 追加。Harano Aji Mincho は U+FE45 / U+FE46 を「ごま粒 1 個」で描くので、旧来の二点ゴマの見た目が必要なとき用（縦組では `vert` で縦二点） |

- `mark`：直接给符号，覆盖 `kind`。
- `size`：既定 `0.5em`（JLReq 3.3.9：親文字の 1/2）。`side`：既定 `"right"`（JLReq 3.3.9：縦組では右側）。
- 慣行として圏点は句読点類・括弧類には付けない（JLReq 3.3.9 注）。

---

## `ja-bousen`

```typst
#let ja-bousen(body, side: "right", stroke: auto, offset: auto)
```

| 参数 | 默认 | 依据 |
|---|---|---|
| `side` | `"right"`（`underline`） | JLReq 3.3.9 注の「傍線（又は下線）」。縦組では親文字の右側（ルビ・圏点と同じ側）か左側（`"left"` = `overline`） |
| `stroke` / `offset` | `auto` | 透传给内核的 `underline` / `overline` |

線は内核が描く：行を厚くせず、行位置も変えない（JLReq 2.4.2 注）、かつ列をまたいで切れる。

---

## `ja-kenten-ruby`

```typst
#let ja-kenten-ruby(base, reading, kind: "goma", mark: none, size: 0.5em,
  ruby-kind: "group", ruby-size: 0.5em, spread: true, side: "right")
```

圏点とルビの併用。**JLReq 3.3.9 は併用時の内外関係を定めていない**。这里是 jlreq-d §5.6.2 の
「ルビと圏点の場合は，圏点を移動させ…縦組では右方向に」「ルビ，圏点と傍線の場合は，
最初が下線・傍線，次がルビ，最後に圏点とするとよい」に従い、**圏点をルビの外側**（親文字から遠い側）に置く。

| 参数 | 默认 | 说明 |
|---|---|---|
| `kind` / `mark` / `size` | `"goma"` / `none` / `0.5em` | 圏点（同 `ja-bouten`） |
| `ruby-kind` / `ruby-size` / `spread` | `"group"` / `0.5em` / `true` | ルビ（同 `ja-ruby-*`） |
| `side` | `"right"` | `"left"` で反対側 |

**既知の限界**：ルビ 0.5em ＋ 圏点 0.5em ＝ 1em の行間が必要。`ja-book` の既定の行間（0.7zw）では
0.3zw だけ隣接の列に掛かる。jlreq-d §5.6.3 の処方（その行だけ行間を広げる／2〜3 行ドリにする）は
未実装。文档で `line-pitch: 2.0` 相当を推奨。

---

## `ja-heading`

```typst
#let ja-heading(level: 1, lines: auto, size: auto, indent: auto,
  halign: "start", leading: auto, body)
```

| 参数 | 默认 | 依据 |
|---|---|---|
| `level` | `1` | 1 = 大見出し、2 = 中見出し、3 = 小見出し |
| `lines` | `auto` | 行取り数。`auto` は `ja-heading-lines = (3, 2, 2)`（level ≥ 4 は 1）。**JLReq には级别ごとの行取り数の既定値がない**（4.1.6 は「見出しのレベルに応じて行取り数を変える」と Figure 213 を挙げるのみ。JLReq 2.4.2 / 2.4.3 は基本版面の設計の注意点で、行取りとは無関係）。ここでは jlreq（LaTeX）パッケージの既定（`_part{lines=3}` / `_section{lines=2}` / `_subsection{lines=2}`）を採る。`auto` は内容が折り返して既定値に収まらないとき必要行数まで自動で増やす。数値を渡すと固定 |
| `size` | `auto` | 文字サイズ。`auto` は `ja-heading-scale = (1.556, 1.333, 1.111)` × 基本字号（JLReq 4.1.3 の例：本文 9pt → 小 10pt・中 12pt・大 14pt） |
| `indent` | `auto` | 行頭字下げ。`auto` は `ja-heading-indent = (4, 6, 8)` × 基本字号（JLReq 4.1.3 注：大 4 字・中 6 字・小 8 字、基本版面の文字サイズの整数倍が望ましい）。`0pt` で天付き |
| `halign` | `"start"` | 行頭そろえ＋字下げ（縦組の既定）。`"center"` で中央そろえ（横組の大・中見出しで多い、JLReq 4.1.3）。**参数名不叫 `align`**，否则会遮住函数体里要用的 `align()` |
| `leading` | `auto` | 見出しが 2 行以上に折り返したときの行間。`auto` = 見出し文字サイズの二分アキ（JLReq 4.1.6 注：三分アキ又は二分アキ） |

**占位（JLReq 4.1.6 / 2.5.2）**：見出しが占める領域は「行の幅 × N ＋ 行間 × (N−1)」＝ `N × 行送 − 行間`。
ブロックの `above` / `below` を行間に明示することで（typst は明示された `above` / `below` で
`par.spacing` を**置き換える**）、後続の行の位置は基本版面の行位置から動かない。
ページ先頭では `above` が捨てられるので、占位は同じ `N × 行送` になる。
`breakable: false` / `sticky: true` で一体として扱い（JLReq 4.1.6 注・4.1.7）、
ページ末で本文が 1 行も入らないときは見出しごと次ページへ送られる。

検証：`tests/ja.typ` が (a) `measure` 差分で占位 = `N × 行送`、(b) ページ番号で
「3 行取り＋15 行＝正好 18 行が 1 ページ」「＋16 行で 3 ページ目へ溢出」を確認。

---

## `ja-bochu`

```typst
#let ja-bochu(body, size: 0.5em, align: "start", base: none, spread: true, side: "right")
```

行間注（JLReq 4.2.1 の注「行間注など」）。小字を本文の列の**右側の行間**に置く。行を厚くせず、行位置も変えない（JLReq 2.5.2）。

| 参数 | 默认 | 说明 |
|---|---|---|
| `body` | — | 注の本文 |
| `size` | `0.5em` | 注の文字サイズ |
| `align` | `"start"` | `"start"` = 注の先頭が挿入位置にそろう、`"end"` = 注の末尾が挿入位置にそろう（直前の語句に注を掛ける）。`base` を与えたときは無視され中付き |
| `base` | `none` | 注を掛ける親文字。与えると親文字も一緒に組み、`side-note` と同じ **2:1 規則**（JLReq 3.3.6）で長さをそろえる |
| `spread` | `true` | `base` を与えたとき 2:1 で調整するか |
| `side` | `"right"` | `"left"` で反対側 |

**注意**：JLReq の「傍注（縦組）」は別物（見開き単位・小口側に掲げる注、JLReq 4.2.6）。ここで作るのは行間に置く注。

**既知の限界**：`base: none` のとき注は行末を越えると次の列の領域にはみ出す（行間注は行をまたげない）。
長い注は `base` を与えるか内容を分割する。

---

## `ja-super` / `ja-sub`

```typst
#let ja-super(body, base: none, size: 0.7)
#let ja-sub(body, base: none, size: 0.7)
```

| 参数 | 默认 | 依据 |
|---|---|---|
| `body` | — | 添え字 |
| `base` | `none` | 親文字。与えると親文字と一体の箱になり**行分割されない**（JLReq 3.7.1：親文字群中の文字（添え字付き）（cl-21）の文字列の字間で 2 行に分割してはならない）。`none` のときは直前の文字に付く（分割禁止は呼び出し側の責任） |
| `size` | `0.7` | 親文字に対する倍率。JLReq 3.7.1 は「一般に親文字の 60％ くらいがよいであろう」 |

縦組では上付きを親文字の**右**（転置空間の −y、ルビと同じ側の行間）、下付きを**左**（＋y）に置く。
親文字との字間はベタ組（JLReq 3.7.1）、行は厚くしない（JLReq 2.5.1：行送り方向の行の幅からはみ出して配置する要素）。

**JLReq 3.7.1 の注**は「縦組の中に添え字が付いた文字列を配置する場合は，文字を時計回りに 90 度回転し，配置する．
文字列が短い場合は縦中横にして配置してもよい」としている。その方式はカーネルが欧文 run に対して自動で行うので、
`H#ja-sub[2]O` と書かずに `H₂O` と書けば側排になる。`ja-super` / `ja-sub` は「親文字は正立のまま、添え字だけ行間に出す」方式。

カーネルの `#super` / `#sub`（`text(baseline:)`）も新版で縦組に効くが、**字号を縮めない**（実測：`super[2]` の
文字サイズは本文と同じ）ので、JLReq の 60〜70% を満たすには `text(size: 0.7em)` を併用する必要がある。
`ja-super` / `ja-sub` は `box` + `place` で「行を厚くしない」ことを保証している（`tests/ja.typ` で確認）。

---

## `ja-upright`

```typst
#let ja-upright(body) = rotate(-90deg, reflow: true, body)
```

ページ層の時計回り 90° 回転を打ち消して、内容をページ上に正立させる。図版の中身はこれか `ja-image` に包む。

---

## `ja-image`

```typst
#let ja-image(path, width: auto, height: auto, fit: "contain", alt: none)
```

`rotate(-90deg, reflow: true, image(...))`。`width` / `height` は**ページ上の**横・縦として効く。

---

## `ja-figure`

```typst
#let ja-figure(body, caption: none, caption-side: "below", caption-size: 0.8,
  pad: auto, snap: true)
```

| 参数 | 默认 | 依据 |
|---|---|---|
| `body` | — | **ページ上に正立した内容**（`ja-image` / `ja-upright` で包む）。`ja-figure` 自身は回転しない（二重に回転すると横倒しになる） |
| `caption` | `none` | 図題 |
| `caption-side` | `"below"` | 図の下（ページ下 = 転置 +x）。`"right"` で図の右（転置 −y） |
| `caption-size` | `0.8` | 図題の文字サイズ（基本字号に対する倍率） |
| `pad` | `auto` = 行間 | 図版の前後の空き量。JLReq 4.3.3：最小の空き量は本文の文字サイズ又は行間、できれば 1.5 倍で統一 |
| `snap` | `true` | 占める行送り方向の量を `k × 行送 − 行間` に切り上げ、**後続の行の位置を変えない** |

**既知の限界**：図版の行詰め方向の長さ（ページ上の高さ）が行長を超えるとはみ出す。
図版周囲への本文の回り込み（JLReq 4.3.3 の「回り込み」）はしない。

---

## `ja-tcy-latin`

```typst
#let ja-tcy-latin(body, fit: "shrink")
```

西文略語（`PC` / `AI` / `PDF`）を 1 格に横排。`core` の `tcy` の薄いラッパー。

| 参数 | 默认 | 说明 |
|---|---|---|
| `fit` | `"shrink"` | `hwid` が効かない欧文は 1zw より広いので、既定は等比に縮めて 1zw × 1zw に収める。`"extend"` は縮めず行間に突き出す（行送りに余裕があるとき用） |

**3 位数字の方針**：`ja-book` の既定 `tcy-digits: 2` は 2 位だけ自動縦中横、3 位以上は側排（時計回り 90°）のまま。
3 位も縦中横にしたいときは `ja-book(tcy-digits: 3)`（等比縮小で 1zw に収まる）か、個別に `#tcy[123]` /
`#tcy([123], fit: "extend")`。JLReq 3.2.5 は「縦中横に配置する文字列は横方向（左から右方向）にベタ組で配置し，
その文字列全体を行の中央に配置する」とだけ定めており、桁数の目安は示していない。

---

## 既知の限界（まとめ）

1. **圏点＋ルビの行間**：`ja-kenten-ruby` は 1em の行間を要する。`ja-book` の既定（行間 0.7zw）では
   0.3zw だけ隣接列に掛かる（jlreq-d §5.6.3 の「その行だけ行間を広げる／2〜3 行ドリ」は未実装）。
2. **割注は不可断**：JLReq 3.4.3（割注が本文 2 行以上にわたる）の拆分は未実装。
3. **行間注は行をまたげない**：`base: none` のとき注は行末を越えるとはみ出す。
4. **熟字訓の自動判定**：`ja-ruby-text` は辞書を持たないので `｜紫陽花《あじさい》` をモノルビに分割する。
   `kind: "group"` を明示する。
5. **図版の回り込み**（JLReq 4.3.3）は未実装。
6. **行末の句点**：~~カーネルは行末の `。` をベタ組（0.5em）にする~~ → **内核已修**（`feat/vertical-min` b50a634）：
   竖排 + 日文（JIS）下行末的句点类（。．）保留二分アキ，不再压缩；行末的 `、`・`」` 仍是ベタ組（合致 JIS X 4051），
   行头的始め括弧类是天付き（JLReq 3.1.5 ①）。横排不受影响（仍按 CLReq）。测试 `vertical-jis-line-end`。
7. **ゴマ点の字形**：Harano Aji Mincho の U+FE45 / U+FE46 は「ごま粒 1 個」の字形。
   二点ゴマが必要なら `ja-bouten(kind: "goma2")`（U+2025）。
8. **段落字下げ**：2 段目以降は列首 1 字下げ（JLReq 3.5.1）✓。フロー先頭の段落は
   `first-line-indent: (amount: 1em, all: true)` でも字下げされない（横排でも同じ挙動なのでカーネル起因ではない）。
9. **カーネルの単数字**：新版カーネルでは単独の数字も側排（時計回り 90°）になる。
   縦中横は `tcy` / `ja-tcy-latin` で明示する。
