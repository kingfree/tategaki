# typst 竖排 fork 对标 LaTeX 日文竖排引擎

> 实测时间：2026-12-04　·　typst fork：分支 `feat/vertical-min`（基于 typst 0.15.1 / `695ff9b`）
> LaTeX：TeX Live 2025/Debian（WSL2 Ubuntu 26.04）　·　字体：HaranoAjiMincho-Regular（同一份 OTF，md5 `22a59bd5a758ac1dcb12a9a2dc5e5242`）

## 0. 结论

1. **断行**：与经典竖排类（`ltjtarticle` / `tarticle` / `utarticle`）**49/49 行内容完全一致**；
   与 `jlreq` 只差 **1 处断行**（第 2 页第 8 行：typst 排进 45 字，jlreq 43 字），其后各行整体错位 2 字。
2. **坐标**：小说正文（第 1–2 页）正立字形的 x 偏差 ≤ 0.001pt；y 平均偏差 0.02pt、最大 1.2pt
   （来自两端对齐时字间拉伸的微小差别，typst 10.12 vs LaTeX 10.13）。
3. **分页**：关闭 typst 的孤行/寡行控制后与 LaTeX 完全一致（18 / 18 / 13 行）；
   默认开启时第 1 页少一行——typst 把某段倒数第二行连同末行一起推到了第 2 页。
4. **标点**：typst 用 CLReq 规则（连续约物、行末约物都压缩），与经典 JIS JFM 类接近，
   与「几乎不压」的 jlreq 差别明显——这正是那 1 处断行差异的来源。
5. **性能**：typst fork 竖排 1942 字 0.21 s、9.2 万字 0.67 s；最快的 pLaTeX 路线 0.19 s / 0.56 s，
   LuaLaTeX 路线 2.8–6.0 s。（typst 在 Windows、LaTeX 在 WSL，操作系统不同，仅作量级参考。）
6. **文本提取**：typst PDF 的内容流顺序就是阅读顺序（PyMuPDF / `pdftotext -raw` 均为
   「吾輩は猫である。名前はまだ無い。…」）；但 poppler 的 `-raw` 会把每个字单独成行。
7. **缺口**：内核不含ルビ / 割注（宏包 `tategaki` 用 `rotate` + `stack` + `box` 提供了近似）；
   縦中横已进内核（`text(combine-upright:)`），行内装饰线也已由内核绘制；HTML 导出不支持；
   竖排内 RTL 文本不重排。

## 1. 规格（两边完全相同）

| 项 | 值 |
|---|---|
| 纸张 | A5，148mm × 210mm = 419.5276 × 595.2756 bp |
| 版心 | 行长 440bp（44 字）× 18 行；页边距 top 75 / bottom 80.2756 / left = right = 56.7636 bp（不镜像） |
| 字号 / 行送 | 10bp / 17bp（1.7zw）；首行缩进 1zw；段间无额外间距；两端对齐 |
| 字体 | HaranoAjiMincho-Regular（typst 用 `--font-path`；LaTeX 用 `luatexja-fontspec` / pTeX 默认） |
| 语料 | `corpus/neko.txt`：青空文库《吾輩は猫である》前 5 段 + 3 段人工压测串（禁则、约物、数字、拉丁字母） |

LaTeX 侧的类选项、坑与实测细节见 `bench/latex/SPEC.md`。

## 2. 几何

| 引擎 | 页面 (bp) | 首行字面框 | 行距 | 行数/页 | 满行字数 | 字面框外接 |
|---|---|---|---|---|---|---|
| **typst fork** | 419.5276 × 595.2756 | [352.7639, 85.0000, 362.7639, 245.0000] | 17.0 | 18 / 18 / 13 | 44 | x[63.764, 362.764] y[75, 515] |
| jlreq + LuaLaTeX | 419.528 × 595.276 | [352.764, 85.001, 362.764, 245.001] | 17.0 | 18 / 18 / 12 | 44 | x[63.764, 362.764] y[75.001, 515.011] |
| ltjtarticle + LuaLaTeX | 419.528 × 595.276 | [352.764, 85.000, 362.764, 245.000] | 17.0 | 18 / 18 / 13 | 44 | x[63.763, 362.764] y[75, 515.01] |
| tarticle / utarticle | 419.53 × 595.28 | [352.764, 85.004, 362.764, 245.004] | 17.0 | 18 / 18 / 13 | 44 | x[63.764, 362.764] y[75.004, 515.004] |

字面框由「字形 origin + 字体设计空间度量」计算（`bench/latex/tools/measure_geometry.py`），
不是 MuPDF 的布局框。

![第 1 页并排](figs/bench-p1-side-by-side.png)

## 3. 断行

| 对手 | 内容相同的行 | 不同的行 | 备注 |
|---|---|---|---|
| ltjtarticle + LuaLaTeX | **49 / 49** | 0 | 全文逐行一致 |
| tarticle + pLaTeX | **49 / 49** | 0 | |
| utarticle + upLaTeX | **49 / 49** | 0 | |
| jlreq + LuaLaTeX / upLaTeX / pLaTeX | 25 / 49 | 23（+ typst 多 1 行） | 第 2 页第 8 行起错位 2 字 |

每页行数与字数直方图（typst 与经典类一致）：

| | 字形数 | 行数/页 | 每行字数直方图 |
|---|---|---|---|
| typst fork | 1942 | 18 / 18 / 13 | {12: 2, 16: 1, 17: 1, 20: 1, 22: 1, 25: 1, 28: 1, 37: 2, 43: 4, 44: 34, 45: 1} |
| ltjtarticle | 1941 | 18 / 18 / 13 | {12: 2, 16: 1, 17: 1, 20: 1, 22: 1, 26: 1, 28: 1, 37: 1, 38: 1, 43: 4, 44: 34, 45: 1} |
| jlreq | 1939 | 18 / 18 / 12 | {7: 1, 12: 1, 16: 1, 20: 1, 25: 1, 31: 1, 37: 2, 43: 6, 44: 34} |

字形数差异：typst 给 ASCII 空格出了字形（LaTeX 当 glue）；jlreq + LuaLaTeX 连 U+3000 也不出字形。

**唯一的断行差异**（第 2 页第 8 行）：

```
typst / ltjtarticle（45 字）  出た。ここへ這入ったら、どうにかなると思って竹垣の崩れた穴から、とある邸内にもぐり込んだ。
jlreq（43 字）               出た。ここへ這入ったら、どうにかなると思って竹垣の崩れた穴から、とある邸内にもぐり込ん
```

![第 2 页第 8 行](figs/bench-p2-line7-zoom.png)

原因：typst 在这一行把「、」（后接「と」）与行末「。」压缩（CLReq 的约物挤压），
腾出 1.5 字宽，于是多排进「だ。」；jlreq 的 JFM 几乎不压，只有「、」后接「」」才压半角。

**分页差异**：typst 默认 `text(costs: (widow: 100%, orphan: 100%))`。第 1 页第 18 行是某段倒数第二行，
typst 要求它与末行同页，剩余空间不够（需要 27bp，剩 24bp），于是整页少一行。
`bench-neko-nowidow.typ` 关闭该控制后，分页与 LaTeX 完全一致。

## 4. 逐字坐标

只统计两边内容相同的行里的正立字形（侧排 run 单独统计）：

| 对手 | 页 | 字形数 | max\|dx\| | max\|dy\| | mean\|dx\| | mean\|dy\| |
|---|---|---|---|---|---|---|
| ltjtarticle | 1–2 | 1490 | 0.0010 | 1.218 | 0.00009 | 0.0179 |
| ltjtarticle | 3 | 431 | 0.0010 | 10.147 | 0.00011 | 0.4311 |
| tarticle | 1–2 | 1490 | 0.0002 | 1.226 | 0.00011 | 0.0202 |
| tarticle | 3 | 431 | 0.0002 | 16.738 | 0.00012 | 1.1142 |
| utarticle | 1–2 | 1490 | 0.0001 | 1.697 | 0.00003 | 0.0292 |
| utarticle | 3 | 431 | 0.0001 | 10.748 | 0.00006 | 0.6748 |
| jlreq（LuaLaTeX） | 1–2 | 1005 | 0.0001 | 4.999 | 0.00005 | 0.1106 |

- x 方向（列位置）全部吻合到 0.001bp 以内：行位置、字面框宽度、缩进、栏序都对齐。
- 第 1–2 页的 y 偏差来自两端对齐的拉伸量不同（typst 10.12 / LaTeX 10.13 每步），行末累积到 ~1.2bp。
- 第 3 页（人工压测段）偏差大，原因有二：
  1. typst 把 U+3000 当作可伸缩的「空格」，在两端对齐的行里会被拉宽（步进 28.12bp）；LaTeX 的 JFM 里它是固定的 1zw 字形。
  2. 侧排 run 的基线位置：typst 把侧排 run 的墨迹框居中于列轴，LaTeX 各引擎的基线落点不同。
- jlreq 的 max\|dy\| = 4.999 出现在行末约物：typst 把行末「、」压成半角（字面框上移半格），
  jlreq 保持全角——墨迹位置相同，差别在占位宽度。

## 5. 标点挤压

相邻正立字形的 origin 步进（单位 bp；10 = 全角）：

| 约物对 | typst | ltjtarticle | jlreq |
|---|---|---|---|
| 、」 / 。」 | 5.00 | 4.75 | 仅「、」+「」」压半角，其余全角 |
| 「『 / 』」 | 5.00 | 5.00 | 全角 |
| 。「 | 1.51 | 2.52 | 全角 |
| 、と / 。こ | 8.33 | 9.29 | 全角 |
| 、ス / 。ニ / 」と | 6.51 | 7.52 | 全角 |
| 行末 。、 | 半角 | 半角 | 全角 |
| 满行（44 字） | 10.00 | 10.00 | 10.00 |
| 禁则行（43 字）拉伸 | 10.12 | 10.13 | 10.28 |

（8.33 / 6.51 这类非整数步进出现在被压缩的约物对所在的行。）

## 6. 侧排（拉丁字母 / 数字）

两边都按 JIS 惯例把 2 位以上的拉丁词、数字整体顺时针转 90°，不做縦中横。
逐字 origin 的差异：LuaTeX 系 max\|dx\| = 0.005bp，pTeX 系 0.241bp（基线落点不同）；
y 方向 2.6–10bp（U+3000 拉伸与 run 长度差异）。縦中横内核已提供（`text(combine-upright:)`），
宏包另提供带守卫与 `fit` 选项的 `#tcy`。

## 7. 文本提取

| 引擎 | 内容流顺序 | `pdftotext -raw` | `pdftotext -layout` |
|---|---|---|---|
| typst fork | 阅读顺序 | 阅读顺序，但每字一行 | 按页面横向条带重排（转置） |
| LuaTeX-ja 系 | 阅读顺序 | 每字一行 | 转置 |
| dvipdfmx 系 | 阅读顺序 | 一行 = 一列 | 一行 = 一列 |

typst 的 PDF 用 Identity-H 编码、ToUnicode 映射回原字符（不映射到竖排 presentation form），
复制粘贴得到的是普通字符。

## 8. 性能

| 引擎 | 1942 字 | 9.2 万字 | 备注 |
|---|---|---|---|
| **typst fork（竖排）** | **0.21 s** | **0.67 s** | Windows，5 次中位数；峰值内存 32.5 / 99.2 MB；PDF 111 / 1660 KB |
| typst fork（横排对照） | 0.22 s | 1.48 s | 同语料同页面 |
| jlreq + LuaLaTeX | 3.28 s | 5.97 s | WSL2 |
| ltjtarticle + LuaLaTeX | 2.84 s | 5.52 s | |
| jlreq + upLaTeX（+dvipdfmx） | 0.27 + 0.07 s | 0.70 + 0.21 s | |
| jlreq + pLaTeX（+dvipdfmx） | 0.27 + 0.06 s | 0.53 + 0.19 s | |
| tarticle + pLaTeX（+dvipdfmx） | 0.13 + 0.06 s | 0.40 + 0.23 s | |
| utarticle + upLaTeX（+dvipdfmx） | 0.12 + 0.07 s | 0.36 + 0.20 s | |

typst 的计时含字体加载与 PDF 写出；LaTeX 的计时是命令行 `/usr/bin/time`，排版与 dvipdfmx 分开。
两边操作系统不同（Windows vs Linux），只作量级参考：typst 与最快的 pTeX 路线同一量级，
比 LuaLaTeX 路线快 8–9 倍。

## 9. 复现

```bash
# typst 侧（Windows，cwd = bench/typst）
typst compile bench-neko-nowidow.typ bench-neko-nowidow.pdf --root ../.. --font-path ../fonts
bash timing-typst.sh 5

# LaTeX 侧（WSL，cwd = bench/latex，见 bench/latex/SPEC.md）
bash tools/build.sh && bash tools/collect.sh a-jlreq-lualatex d-ltjtarticle-lualatex

# 逐字对标（WSL，cwd = bench/typst，需要 python3-pymupdf）
bash collect-typst.sh t-typst-nowidow bench-neko-nowidow.pdf
python3 compare.py --typst t-typst-nowidow --json out/compare-nowidow.json
python3 details.py t-typst-nowidow
python3 figures.py
```

## 10. 没做 / 已知偏差

- 没做：与 pLaTeX `otf` 包路线、XeLaTeX 的对比；pxrubrica 版 ruby；ruby 与禁则的交互。
- LaTeX 侧 pTeX 变体的拉丁/数字用 LM Roman / CM Roman（pLaTeX 不能把 OTF 拉丁字形交给欧文字体），
  这 ~20 个字形的 advance 与 typst 不同，已在坐标统计里归入「侧排」单独统计。
- typst 侧块级元素的 `width` / `height`、对齐的 `x` / `y` 在转置空间里解释，与 LaTeX 的物理方向直觉不同。
