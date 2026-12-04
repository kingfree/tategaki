# 预设与公共层

`tategaki` 分两层：`core.typ` 是与语言无关的原语，`presets/*.typ` 只放各语言的默认值与规则。
`lib.typ` 把两者一起导出。

## 公共层 `core.typ`

| 函数 | 作用 |
|---|---|
| `papers` / `presets` | 纸张表（毫米）与区域预设（语言 / 地区 / 字体链） |
| `tate(body)` | 只把作用域切成竖排 |
| `book(...)` | 竖排书籍模板：右綴じ、奇偶页镜像页边距、字詰め / 行数、行送、横排页眉与页码 |
| `tcy(body)` | 縦中横（2–3 位数字横排塞进一格） |
| `tcy-rule(enable:, digits:, min-digits:, pattern:, body)` | 自动縦中横的 show rule |
| `ruby(base, reading, size:)` | 简单注音（占行内位置） |
| `side-note(base, reading, kind:, size:, side:, spread:, align:)` | 旁注引擎：注音层 `place` 到盒外，不撑厚行；长度不等时按 2:1 调整字间 |
| `inline-note(body, size:, bracket:, bracket-scale:, gap:)` | 行内双行小注（割注 / 夹注） |
| `emphasis-mark(body, mark:, size:, side:)` | 着重号 / 圏点 |
| `marginal(content:, odd:, even:, side:, binding:, indent:, gap:, v:, size:, only:)` | 柱 / 页码等页边内容，按奇偶页对齐小口或订口 |
| `punct-shift(shifts, body)` | 按字符把标点 `move` 到指定位置（值是 `(dx, dy)`，单位 em，转置空间） |
| `kinsoku-no-start` / `kinsoku-no-end` / `split-2` / `layer` / `regex-quote` | 内部辅助 |

两个容易踩的点：

- `punct-shift` 用 `move`，**不改变占位宽度**，被包住的标点**不再参与内核的 CLReq 标点挤压**。
- 页眉 / 页脚会继承正文的所有 show rule。要让它们不受 `tcy-rule` 影响，在页边内容外面包一层
  `context { tcy-off.update(true); marginal(...) }`。

## 日文 `presets/ja.typ`（JLReq）

| 函数 | 说明 | 默认值与依据 |
|---|---|---|
| `ja-book(...)` | 日文书籍模板 | 行送 1.7zw（JLReq 2.5.2：行间要容纳 1/2 字号的ルビ / 圏点）；柱在天头小口、ノンブル在地侧小口（JLReq 2.6.1）；`header-gap: auto` = 1em（JLReq 2.6.1 a）；2 位数字自动縦中横（JLReq 3.2.5） |
| `ja-ruby-mono(base, readings)` | モノルビ（3.3.5） | 注音在右、1/2 字号 |
| `ja-ruby-jukugo(base, readings)` | 熟語ルビ（3.3.7） | 任一注音 ≥3 字时退化为グループルビ |
| `ja-ruby-group(base, reading)` | グループルビ（3.3.6） | 长度不等时按 2:1 调整字间 |
| `ja-warichu(body)` | 割注（3.4.2） | 两行小字、行间 0、括弧（ ）为注文字号的 2 倍 |
| `ja-kenten(body)` | 圏点（3.3.9） | ゴマ点 `﹅`、在右、1/2 字号 |

样张：`examples/ja.typ`（4 页，含ルビ / 縦中横 / 割注 / 圏点 / 柱 / ノンブル）。

## 港台繁体 `presets/tw.typ`（CLReq / 教育部标点手册）

| 函数 | 说明 | 默认值与依据 |
|---|---|---|
| `tw-book(...)` | 繁体书籍模板 | `lang: "zh", region: "TW"`（内核据此选 CNS 标点风格）；行距下限 1.5zw（单面 1/2em；双面装传 1.625）；右装订、奇数页在左；书眉在书口侧、页码在下方书口侧；2–3 位数字縦中横 |
| `tw-punct-shift(font:)` | 标点居中校正 | 校正表 `tw-punct-shifts`：`noto`（Noto Serif CJK TC，实测已接近居中，只需极小位移）与 `pmingliu`（PMingLiU / MingLiU，点号在字面右上，需要较大位移） |
| `tw-zhuozhong(body)` | 着重号 | 在字**右**、1/2 字号（CLReq 双面装：线左点右） |
| `tw-xian(body)` | 专名号 / 甲式书名号 | 行间线在字**左** |
| `tw-bopomofo(base, reading)` | 注音符号 | 在右、1/2 字号 |

校正表的换算：实测「墨迹中心相对字面框中心的偏移 `cx(右+) / cy(下+)`」（单位 em），
转置空间里的位移是 `(dx, dy) = (-cy, cx)`。实测数据与脚本在
`examples/out/tw/_scratch/measure.md`、`measure.py`（4 款字体 × 27 个标点）。

样张：`examples/tw.typ`（标点、引号、专名号、着重号、注音、2–3 位数字、英文）。

## 古籍 `presets/guji.typ`（线装书版式）

| 函数 | 说明 |
|---|---|
| `guji-book(...)` | 竖排大字正文 + 版框（四周双边）+ 界行（乌丝栏 / 朱丝栏）+ 版心（象鼻、鱼尾、书名、卷次、页码）；`punctuation: "none" | "modern" | "judou"` |
| `guji-jiazhu(right, ..rest)` | 夹注（行内双行小注，带小括号） |
| `guji-judou(body, color:, size:, drop:)` | 句读：句号小圈、读号小点，落在上一字右下，不占整格 |
| `guji-meipi(body, size:, color:, frame-top:)` | 眉批：天头小字，与所在列对齐 |
| `guji-seal(content, kind:, size:, cols:, color:)` / `guji-seal-at(...)` | 朱文 / 白文方印；后者可钤在页面任意位置 |
| `guji-geometry(...)` / `guji-page-bg(...)` / `guji-banxin(...)` / `guji-yuwei(...)` | 几何与部件 |

几何模型：正文区宽 = `列数 × 行送 − 行间`，高 = `每列字数 × 字号`；界行按行送从版心右缘向左推，
与内核实际排出的列位逐列对齐。**页边距要传 `auto`**（或与 `guji-geometry` 算出的值一致），
否则版框与正文会错位。

样张：`examples/guji.typ`；真实古籍影像的试排见 `docs/guji-samples.md`。

## 已知局限

- `side-note` 不做「注音压到邻字上」的判断，也不支持熟語ルビ在亲文字之间断行。
- `inline-note`（割注 / 夹注）是不可断的行内盒：一列排不下时整体移到下一列。
- 三个预设的字体链都只是候选，缺字时由 typst 按覆盖率回退；台湾式「点号居中」需要字体本身
  提供相应字形，否则用 `punct-shift` 校正。
- 竖排下不画下划线与删除线（内核限制）。
