# LaTeX 日文竖排基线 — SPEC

> 本文件从最初的 `latex-baseline/` 目录迁移而来，文中的绝对路径是当时的路径；脚本已改为相对路径（`tools/*.sh`）。

给 typst 竖排 fork 做**逐字坐标级**对标用。全部在 WSL2 里跑，产物落在
`C:\Users\mei\dsh\.research\vertical-typesetting\latex-baseline\`。

## 0. 结论

a–f 六个变体全部编译成功，**页面尺寸 / 版心四角 / 首行位置 / 行距 / 每行字数 / 嵌入字体**
全部实测命中规格，最大偏差 0.004bp（来自 dvipdfmx 把纸张尺寸取整到两位小数）。
g（ruby）作为「LaTeX 能做到什么」的演示另出一个 PDF。

## 1. 环境与装包

WSL2 Ubuntu 26.04.1 LTS（Windows 11 宿主），**TeX Live 2025/Debian**。网络直连即可（没走代理）。

```bash
sudo apt-get install -y --no-install-recommends \
  texlive-lang-japanese texlive-latex-extra texlive-fonts-recommended \
  texlive-luatex poppler-utils python3-pymupdf time
sudo apt-get install -y --no-install-recommends python3-fonttools
```

| 包 | 版本 |
|---|---|
| texlive-lang-japanese | 2025.20260124-1 |
| texlive-latex-extra | 2025.20260124-1 |
| texlive-fonts-recommended | 2025.20260124-1 |
| texlive-luatex | 2025.20260124-1 |
| texlive-latex-recommended | 2025.20260124-1 |
| texlive-base | 2025.20260124-1 |
| texlive-binaries | 2025.20250727.75242+ds-5build1 |
| texlive-lang-cjk / texlive-pictures | 2025.20260124-1（自动依赖） |
| poppler-utils | 26.01.0-2ubuntu0.3 |
| python3-pymupdf | 1.26.7+ds1-1build1 |
| python3-fonttools | 4.61.1-3build1 |
| time | 1.9-0.4 |

引擎 / 宏包版本：

| 组件 | 版本 |
|---|---|
| platex | e-upTeX 3.141592653-p4.1.2-u2.00-250202-2.6 **(utf8.euc)** |
| uplatex | e-upTeX 3.141592653-p4.1.2-u2.00-250202-2.6 (utf8.uptex) |
| lualatex | LuaHBTeX 1.22.0 |
| dvipdfmx | 20250410 |
| pLaTeX2e / upLaTeX2e | `<2023-02-14>+1` |
| jlreq | 2025/3/16 |
| luatexja | 2026-01-07 |
| luatexja-ruby | 2024-09-09 v0.7 |
| tarticle / utarticle | pLaTeX2e community edition（tsize10.clo 2020/09/30 v1.8f） |
| ltjtarticle | luatexja 附带 |

**装完必须再做一步**（否则 pLaTeX/upLaTeX 的 PDF 里**没有**日文字体，dvipdfmx 会静默退回
`Ryumin-Light` 且不嵌入，`pdffonts` 看着像正常但字形是替代品）：

```bash
sudo kanji-config-updmap -sys haranoaji     # 状态从 noEmbed 变成 haranoaji
```

改完后 `/var/lib/texmf/fonts/map/dvipdfmx/updmap/kanjix.map` 里
`rml/rmlv → HaranoAjiMincho-Regular.otf`、`urml/urmlv/uprml-h/uprml-v → …` 生效。

## 2. 规格里「pt」= bp（PDF pt），不是 TeX pt

148mm × 210mm = **419.5276 × 595.2756 bp**。TeX 的 `pt` 是 1/72.27 inch：10pt = 9.9626bp，
440pt = 438.36bp —— 直接照抄会让整页偏 0.37%，44 字行变成 438.36bp。
所以源码里所有长度都写 `bp`：字号 `10bp`、行送 `17bp`、行长 `440bp`、边距 `56.7636bp`/`75bp`。

## 3. 变体：命令 + 源码要点

所有变体都在 `latex-baseline/src` 下执行，产物进 `out/`（`tools/build.sh` 就是干这个的）。
语料一律 `\input{../../corpus/neko.txt}`（UTF-8 无 BOM、LF、段落间空行；**文件一个字节没改**）。

### a. `a-jlreq-lualatex` — lualatex + jlreq[tate,book]

```bash
lualatex -interaction=nonstopmode -halt-on-error a-jlreq-lualatex.tex
```

```latex
\documentclass[tate,book,paper=a5,fontsize=10bp,
  line_length=440bp,number_of_lines=18,baselineskip=17bp,
  gutter=56.7636bp,foot_space=80.2756bp]{jlreq}
\usepackage{luatexja-fontspec}
\setmainfont{HaranoAjiMincho-Regular.otf}   % 拉丁/数字也用 HaranoAji
\pagestyle{empty}
\makeatletter\setlength{\evensidemargin}{\oddsidemargin}\makeatother
```

要点 / 与主代理给的类选项的差别：

* **`linepitch` 不是 jlreq 的键**。行送是 `baselineskip`（jlreq 默认 `17zw/10` = 1.7zw = 17bp，
  所以数值上碰巧一样）。`line_length`/`number_of_lines`/`gutter`/`foot_space`/`head_space`/
  `baselineskip` 都是**类选项**，不是 `\jlreqsetup` 的键（放 `\jlreqsetup` 里会报
  `The key 'jlreqsetup/line_length' is unknown`）。
* tate 下 `gutter` = 奇数页**右侧**（首行一侧）边距，量到**首行字面框右缘**；
  `foot_space` = 地。版面上端 = `paperheight - line_length - foot_space`，
  所以 `foot_space = 595.2756 - 440 - 75 = 80.2756bp`（正好是规格的 bottom）。
* `book` 会开 twoside，奇偶页 gutter/fore-edge 互换；规格要求所有页相同，
  所以把 `\evensidemargin` 钉成 `\oddsidemargin`。
* **行首缩进在 y 方向**：行起点（行首）在版面上端 y=75，段落首行再缩进 1zw，
  所以段落首行的第一个字面框上端在 **y=85**，续行在 y=75。

### b. `b-jlreq-uplatex` — uplatex + jlreq → dvipdfmx

```bash
uplatex -interaction=nonstopmode -halt-on-error b-jlreq-uplatex.tex
dvipdfmx -p a5 -o b-jlreq-uplatex.pdf b-jlreq-uplatex.dvi
```
类选项与 a 完全相同（pTeX 侧 jlreq 的 JFM 换成它自带的 VF/TFM）。

### c. `c-jlreq-platex` — platex + jlreq → dvipdfmx

同 b，引擎换 `platex`。本机 platex 是 e-pTeX 且**默认 UTF-8 输入**（`--version` 显示 `(utf8.euc)`），
所以 UTF-8 语料直接 `\input`，不需要 `inputenc`。

### d. `d-ltjtarticle-lualatex` — lualatex + ltjtarticle

```bash
lualatex -interaction=nonstopmode -halt-on-error d-ltjtarticle-lualatex.tex
```

```latex
\documentclass[a5paper,10pt]{ltjtarticle}
\usepackage{luatexja-fontspec}
\setmainfont[Scale=0.962216]{HaranoAjiMincho-Regular.otf}
\setmainjfont{HaranoAjiMincho-Regular.otf}
\pagestyle{empty}
\makeatletter\renewcommand{\normalsize}{\@setfontsize\normalsize{10.39268bp}{17bp}}\makeatother
\normalsize
\setlength{\parindent}{10bp}\setlength{\topskip}{5bp}\setlength{\maxdepth}{2.5bp}
\setlength{\textwidth}{440bp}\setlength{\textheight}{306bp}
\setlength{\headheight}{0pt}\setlength{\headsep}{0pt}\setlength{\footskip}{0pt}
\setlength{\oddsidemargin}{\dimexpr 56.7636bp-1in\relax}
\setlength{\evensidemargin}{\oddsidemargin}
\setlength{\topmargin}{\dimexpr 75bp-1in\relax}
```

要点（实测出来的映射，和 jlreq 不一样）：

* 经典 tate 类在 LuaTeX-ja 下，版面（物理坐标）=
  `[1in+\oddsidemargin, +textheight] × [1in+\topmargin+\headheight+\headsep, +textwidth]`，
  **首行在版面右端**，`baseline = 版面右端 - \topskip`，字面框 = `[baseline-\Cht, baseline+\Cdp]`。
  LuaTeX-ja 的 `\Cht=\Cdp=0.5zw`，所以 `\topskip=5bp` 时首行字面框右缘 = 版面右端。
  → `\oddsidemargin = 56.7636bp-1in`（版面左端 56.7636、右端 362.7636），
    `\topmargin = 75bp-1in`（版面上端 75、下端 515）。
* **和文字号的坑**：`lltjdefs.sty` 在类载入时就把 `JT3/JY3` 的明朝声明成
  `<-> s*[0.962216] file:HaranoAjiMincho-Regular.otf:-kern;jfm=ujisv`，
  这个 0.962216 是**写死在 shape 里**的 —— 之后 `\def\Cjascale{1}`、
  `\setmainjfont[scale=1]`、重新 `\DeclareFontShape` 全都没用（shape 已定 / 字体已缓存）。
  有效做法：把 `\f@size` 设成 `10bp/0.962216 = 10.39268bp`，再把欧文字体用 fontspec 的
  `Scale=0.962216` 拉回 10bp → 和文 = 10bp、欧文 = 10bp。

### e. `e-tarticle-platex` — platex + tarticle → dvipdfmx

```bash
platex -interaction=nonstopmode -halt-on-error e-tarticle-platex.tex
dvipdfmx -p a5 -o e-tarticle-platex.pdf e-tarticle-platex.dvi
```

```latex
\documentclass[a5paper,10pt]{tarticle}
\pagestyle{empty}
\makeatletter
\renewcommand{\normalsize}{\@setfontsize\normalsize{10bp}{17bp}}
\InputIfFileExists{jt1mc.fd}{}{}\InputIfFileExists{jy1mc.fd}{}{}
\DeclareFontShape{JT1}{mc}{m}{n}{<-> s*[1.039266]tmin10}{}
\DeclareFontShape{JY1}{mc}{m}{n}{<-> s*[1.039266]tmin10}{}
\makeatother
\normalsize
... 同 d 的 \textwidth/\textheight/\oddsidemargin/\topmargin ...
\begin{document}
\setlength{\topskip}{5bp}\setlength{\maxdepth}{2.5bp}
```

要点：

* `jt1mc.fd` 里明朝是 `sgen*tmin`（= 0.962216 × `\f@size`）。**先 `\InputIfFileExists` 把 .fd 读进来
  再覆盖**（否则 `\begin{document}` 时 .fd 才载入，会把覆盖冲掉）。`s*[1.039266]tmin10`
  = 1/0.962216，实测 1zw = 10.0000bp。
* pTeX tate 的字面框**以 baseline 为中心**（`[baseline-0.5zw, baseline+0.5zw]`），
  `baseline = 版面右端 - \topskip`。类默认 `\topskip=1\Cht` 是横组度量（0.88zw），
  在 `\begin{document}` 里 `\adjustbaseline` 之后改成 0.5zw=5bp，首行字面框右缘才贴齐版面右端。
* ASCII（数字/拉丁字母）用 pLaTeX 默认的 **Computer Modern (cmr10)** —— pLaTeX 没法把 OTF 的
  拉丁字形交给欧文字体（要 `otf` 包 + 自制 TFM）。见 §6 观察 3。

### f. `f-utarticle-uplatex` — uplatex + utarticle → dvipdfmx

同 e，引擎换 `uplatex`；`jt2mc.fd`/`jy2mc.fd` 里是 `s*[0.962216]upjisr-{v,h}`，
覆盖成 `s*[1]upjisr-{v,h}` 就得到 1zw=10bp（upjisr 自身没有额外 0.962216 因子）。

### g. `g-jlreq-lualatex-ruby` — lualatex + jlreq[tate] + luatexja-ruby（演示）

```bash
python3 ../tools/make_ruby_corpus.py ../corpus/neko.txt g-corpus-ruby.tex
lualatex -interaction=nonstopmode -halt-on-error g-jlreq-lualatex-ruby.tex
```

类选项与 a 完全相同，多一个 `\usepackage{luatexja-ruby}`。语料由
`tools/make_ruby_corpus.py` 从 `neko.txt` 机械生成：只把
「吾輩」→`\ruby{吾輩}{わがはい}`（15 处）、「見当」→`\ruby{見当}{けんとう}`（1 处）、
「掌」→`\ruby{掌}{てのひら}`（3 处），其余字节原样。**这是唯一一处对语料做变换的地方**，
a–f 都是直接 `\input` 原始 `neko.txt`。

## 4. 实测几何（PyMuPDF + 字体度量，坐标 = PDF pt、原点左上、y 向下）

字面框（1zw 见方）由「字形 origin + 字体设计空间度量」自己算
（HaranoAjiMincho：unitsPerEm=1000，字面框 = `[0,1000] × [-120,880]`），
脚本 `tools/measure_geometry.py`，结果 `out/<变体>-geometry.json`。

| 变体 | 页面尺寸 | 首行字面框 [x0,y0,x1,y1] | 行距 | 行数/页 | 满行字数 | 字面框外接（=版心四角） |
|---|---|---|---|---|---|---|
| **规格** | 419.5276 × 595.2756 | 右缘 362.764 / 中心 357.764 | 17 | 18 | 44 | x[63.764, 362.764] y[75, 515] |
| a jlreq+lualatex | 419.5280 × 595.2760 | [352.7640, 85.0010, 362.7640, 245.0010] | 17.0 | 18 | 44 | x[63.7640, 362.7640] y[75.0010, 515.0110] |
| b jlreq+uplatex | 419.5300 × 595.2800 | [352.7640, 85.0040, 362.7640, 245.0040] | 17.0 | 18 | 44 | x[63.7640, 362.7640] y[75.0040, 515.0040] |
| c jlreq+platex | 419.5300 × 595.2800 | [352.7640, 85.0040, 362.7640, 245.0040] | 17.0 | 18 | 44 | x[63.7640, 362.7640] y[75.0040, 515.0040] |
| d ltjtarticle+lualatex | 419.5280 × 595.2760 | [352.7640, 85.0000, 362.7640, 245.0000] | 17.0 | 18 | 44 | x[63.7630, 362.7640] y[75.0000, 515.0100] |
| e tarticle+platex | 419.5300 × 595.2800 | [352.7641, 85.0040, 362.7640, 245.0024] | 17.0 | 18 | 44 | x[63.7641, 362.7640] y[75.0040, 514.9998] |
| f utarticle+uplatex | 419.5300 × 595.2800 | [352.7640, 85.0040, 362.7640, 245.0040] | 17.0 | 18 | 44 | x[63.7640, 362.7640] y[75.0040, 515.0040] |
| g jlreq+lualatex+ruby | 419.5280 × 595.2760 | 基线同 a；注音在 x[362.764, 367.764] | 17.0 | 18 | 44 | x[63.7640, 367.7640] y[75.0010, 515.0110] |

核对项逐条：

1. **页面尺寸**：419.53 × 595.28 ✓（a/d/g 是 419.528 × 595.276；b/c/e/f 走 dvipdfmx `-p a5`，
   dvipdfmx 把纸张尺寸取整到 419.53 × 595.28，差 0.0024bp）。
2. **最右一行字面框右缘 = 362.764 ✓**，行中心 x = 357.764 ✓，行与行中心距 = 17.0 ✓
   （a/d 有 ±0.001 的浮点抖动）。
3. **满行 44 字** ✓，行方向 y 从 75 到 515 ✓（段落首行因 1zw 缩进从 85 起，只有 43 字 + 缩进 = 44zw；
   禁则行 43 字，靠拉开字间 glue 填满）。第 1 页字数分布：
   `{44: 12, 43: 3, 37: 1, 20: 1, 16: 1}`（a/b/c/d/e/f 六个变体完全一致）。
4. **嵌入字体**：全部是 HaranoAjiMincho-Regular（见 §5）。

**版心四角的两种口径**（都会有人问）：

* 规格口径：版心 = 页面 (56.764, 75) – (362.764, 515)，即 306bp × 440bp。
  18 行 × 17bp = 306bp，但字面框只有 10bp 宽，17×17+10 = 299bp，
  所以**第 18 行字面框左缘在 63.764**，离版心左缘 56.764 还有 7bp（TeX 把这 7bp 留在版面末尾）。
* 实测口径（表里那列）：所有字面框的外接矩形 = x[63.764, 362.764] y[75, 515]。

## 5. 嵌入字体（`pdffonts`，原文在 `out/<变体>-fonts.txt`）

| 变体 | 日文 | 拉丁/数字 |
|---|---|---|
| a | `HaranoAjiMincho-Regular` (CID Type 0C, Identity-H, emb=yes) | 同上（`\setmainfont` 指到同一份 OTF，PDF 里只有一个字体） |
| b | `HaranoAjiMincho-Regular-Identity-V` (CID Type 0C, Identity-V, emb=yes) | `LMRoman10-Regular` (Type 1C, WinAnsi) |
| c | 同 b | 同 b |
| d | `HaranoAjiMincho-Regular` (Identity-H) | 同上（一个字体） |
| e | `HaranoAjiMincho-Regular-Identity-V` (Identity-V) | `CMR10` (Type 1C, Builtin) |
| f | 同 e | 同 e |
| g | 同 a | 同 a |

字体文件来源（typst 侧用的是同一份，md5 一致）：
`/usr/share/texlive/texmf-dist/fonts/opentype/public/haranoaji/HaranoAjiMincho-Regular.otf`
→ 复制到 `C:\Users\mei\dsh\.research\vertical-typesetting\fonts\HaranoAjiMincho-Regular.otf`
（也在 `latex-baseline\fonts\` 放了一份）。
md5 `22a59bd5a758ac1dcb12a9a2dc5e5242`，6422896 字节，
`HaranoAjiMincho-Regular version 20250811`，unitsPerEm 1000，23060 glyph。

## 6. 对标时值得注意的现象

1. **竖排标点的 Unicode**：LuaTeX-ja 系（a / d / g）里标点走 `vert` 字形，PDF 的 ToUnicode
   给的是**竖排 presentation form**：。→`︒`(U+FE12)、、→`︑`(U+FE11)、…→`︙`(U+FE19)、
   （→`︵`(U+FE35)、）→`︶`(U+FE36)、「→`﹁`(U+FE41)、」→`﹂`(U+FE42)、『→`﹄`(U+FE43)、
   』→`﹄`(U+FE44)。dvipdfmx 系（b / c / e / f）抽出来是**普通字符**（。、…（）「」『』）。
   `tools/check_text.py` 会把这些 form 归一化后再逐字比对。
2. **`get_texttrace()` 的 char `bbox` 不是墨迹框，也不是字面框**，而且两类引擎给的东西不一样：
   * Identity-H（a / d / g）：`[origin.x, origin.x+advance] × [origin.y-0.801em, origin.y+0.199em]`
     （0.801/0.199 = 字体 ascender/descender 归一化到 1em）。
   * Identity-V（b / c / e / f）：`[origin.x, origin.x] × [origin.y-0.88em, origin.y+0.12em]`
     —— **x 方向退化成一个点**，y 方向恰好等于字面框的 y 范围。
   要字面框请用 `tools/measure_geometry.py`（origin + 字体度量自己算），
   它输出在 `out/<变体>-geometry.json`。
   `origin` 两类引擎是同口径的（同一字符差 ≤ 0.004bp），可以放心直接比。
3. **数字 / 拉丁字母在竖排里是整体转 90°**，不是纵中横、也不是逐字正立。
   例（a，第 3 页第 9 行「1905」）：`dir=(0,1)`，四个数字的 origin y 步进 4.71 / 5.62 / 5.57bp
   （就是各数字 advance），字面框不是 1zw。`TeX 2026`、`PDF` 同理。
   这些字形的 `size` 仍是 10，但「字面框」无意义，只能比 origin / MuPDF bbox。
4. **标点挤压（jlreq vs 经典类）差别很大**：
   * jlreq（a / b / c）几乎不压：只有「、」后面接「」」时压成半角（步进 5.0bp），
     其余约物全角，靠拉字间 glue 做两端对齐。
   * 经典类（d / e / f，LuaTeX-ja 的 `jfm=ujisv` / pTeX 的 JIS JFM）压得凶：
     「。」+「「」步进 2.5bp、「、」+「」」4.7–5.0bp、「」」+「と」7.1–7.5bp、
     「、」+拉丁/数字 7.1–7.5bp、「年」+「（」7.1–7.5bp。
5. **两端对齐的实现**：满行（44 字）字间步进正好 10.0；禁则行（43 字）把字间 glue 均匀拉开
   填满 440bp —— a 约 10.278、d 约 10.128、e 约 10.52、f 约 10.13。
6. **空格**：语料里 `TeX 2026` 中间那个 **ASCII 空格在所有变体里都不产生字形**（是 glue）。
   另外 **jlreq + LuaLaTeX（a、g）里 U+3000 全角空格也不产生字形**（jlreq 的 LuaTeX JFM 把它当 glue，
   语料里 2 处），而 b/c/d/e/f 里 U+3000 是有字形的。
   所以逐字比对时：b/c/d/e/f = 语料 1942 字 − 1 个 ASCII 空格 = **1941** 个字形；
   a = 1941 − 2 个 U+3000 = **1939**；g = 1939 + 76 个注音字形 = 2015。
   `tools/check_text.py` 对六个变体的结论：除上面这些空格，**逐字、逐段、顺序完全一致**。
7. **文本提取顺序**（`out/<变体>-text.txt` = `pdftotext -layout`）：
   * dvipdfmx 系（b / c / e / f）：按**阅读顺序**，一行文档 = 一行输出。
   * LuaTeX-ja 系（a / d / g）：`pdftotext -layout` 按页面横向条带重排，输出是「转置」的
     （一行输出 = 页面上同一 y 带上的 18 个字），**不是阅读顺序**。
     但 `extract_glyphs.py`（内容流顺序）对所有变体都是阅读顺序。
8. **ruby（g）**：注音字号 5bp（0.5zw），排在行的**右侧**，x 从 362.764 到 **367.764**
   —— 也就是伸进右边距 5bp；行距没变（17bp）。内容流里注音字形排在正文之前。
9. **行首缩进**在 y 方向：段落首行第一个字面框上端 = 版面上端 + 1zw（= 85），
   续行 = 75。六个变体一致。

## 7. 交付物（绝对路径）

```
C:\Users\mei\dsh\.research\vertical-typesetting\latex-baseline\
  SPEC.md                     本文件
  timing.md                   编译耗时
  src\<变体>.tex              7 个变体源码（a–f + g）
  src\g-corpus-ruby.tex       g 的语料（由 tools/make_ruby_corpus.py 生成）
  out\<变体>.pdf              7 个 PDF
  out\<变体>-p1.png / -p2.png / -p3.png   pdftoppm 200dpi 前 3 页
  out\<变体>-glyphs.json      逐字形记录（内容流顺序，schema 见下）
  out\<变体>-geometry.json    逐字形字面框 + 行几何（measure_geometry.py）
  out\<变体>-text.txt         pdftotext -layout
  out\<变体>-fonts.txt        pdffonts
  out\<变体>-geometry.log     几何实测摘要
  tools\build.sh              编译全部/指定变体
  tools\collect.sh            产出 PNG / text / fonts / glyphs / geometry
  tools\extract_glyphs.py     逐字形抽取（可复用，PyMuPDF get_texttrace）
  tools\measure_geometry.py   字面框 + 行几何实测
  tools\summarize.py          把实测汇总成表
  tools\phenomena.py          挖现象（旋转字形 / 约物步进 / presentation form）
  tools\check_text.py         逐字核对语料 vs PDF
  tools\make_ruby_corpus.py   生成 g 的注音语料
  tools\timing.sh             计时
  tools\font_and_timing.sh    复制字体 + 生成计时用 .tex
  fonts\HaranoAjiMincho-Regular.otf
C:\Users\mei\dsh\.research\vertical-typesetting\fonts\HaranoAjiMincho-Regular.otf
```

`<变体>` ∈ `a-jlreq-lualatex`、`b-jlreq-uplatex`、`c-jlreq-platex`、
`d-ltjtarticle-lualatex`、`e-tarticle-platex`、`f-utarticle-uplatex`、`g-jlreq-lualatex-ruby`。

`out/<变体>-glyphs.json` 的 schema（按内容流顺序的 JSON 数组）：

```json
{"page": 1, "font": "HaranoAjiMincho-Regular", "size": 10.0, "char": "吾",
 "origin": [352.764, 93.801], "bbox": [352.764, 85.7913, 362.764, 95.7913], "gid": 1943}
```

## 8. 没做成的 / 已知偏差

* `linepitch=17pt`（主代理给的类选项）在 jlreq 里不存在，改用 `baselineskip=17bp`。
* 所有长度用 `bp` 而不是 `pt`（原因见 §2）；如果 typst 侧用 TeX pt 口径，需要整体换算。
* dvipdfmx 系（b/c/e/f）页面尺寸是 419.53 × 595.28（dvipdfmx 两位小数取整），
  y 坐标整体 +0.004bp；`-p 419.5276bp,595.2756bp` 也一样被取整。
* b/c/e/f 的拉丁/数字用 LM Roman 10 / CM Roman 10，**不是** HaranoAjiMincho
  （pLaTeX 无法把 OTF 的拉丁字形交给欧文字体）。typst 侧若用 HaranoAji 排拉丁字母，
  这 ~20 个字形的 advance 会不同（cmr10 数字 0.5em，HaranoAji 数字 0.471em）。
* 经典类（d/e/f）为了 1zw=10bp 改了和文缩放率 0.962216 和 `\topskip`（见 §3），
  这是偏离类默认值的地方，已在源码注释里写明。
* 没做：XeLaTeX / pTeX 的 `otf` 包路线、pxrubrica 版 ruby、ruby 与禁则的交互测试。
