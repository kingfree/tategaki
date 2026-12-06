# glyphs —— 私用区缺字的矢量字形

`tategaki` 的 `glyph-fallback(registry:)` 用本目录里的 SVG 顶替字体里没有的字符：
`sishu-print/content/*.typ` 共 34 个文件、278 491 字符里共有 **33 个私用区（PUA）码位**、
80 处缺字（本机任何字体都没有这些码位，见文末「全量普查」）。

一个字形一个文件，文件名 = 码位，如 `U+EEB9.svg`；`registry.typ` 登记「字符 → 文件名」。

## 1. 交付内容

| 文件 | 说明 |
|---|---|
| `U+XXXX.svg` × 33 | 私用区缺字轮廓，每个码位一个 |
| `registry.typ` | 33 条注册（字符 → SVG 文件名，路径相对本文件） |
| `README.md` | 本文件 |

## 2. 文件格式约定

- 单文件、单 `<path>`：`viewBox="0 0 100 100"`、`fill="black"`、`fill-rule="evenodd"`。
- **1 viewBox 单位 = 0.01 em**：100×100 的盒即一个全角字位（对应 CJK 表意字身框
  font y ∈ [-0.12em, 0.88em]），宏包以 `width: 1em, height: 1em` 插入。
- **y 轴向下**：SVG 的 y 轴向下，字体的 y 轴向上，所以轮廓在落到 viewBox 时做了翻转
  （见 §5）。本目录的 SVG 一律保持**正立标准方向**，不预先旋转。
- 墨迹落位按 **Noto Serif CJK TC 同字**的 em 内墨迹框对齐：等比缩放到 Noto 同字的墨迹高度，
  水平居中于 Noto 墨迹中心，底边对齐 Noto 墨迹底边，使回退字与同行的正文字面框一致。
- 所有子路径闭合（`M` 与 `Z` 一一对应），**方向统一为正面积（viewBox 坐标下逆时针）**；
  有孔洞时靠 `fill-rule="evenodd"` 挖空，方向不影响成像。
- 坐标全部落在 0–100 内（实测 x 3.3–96.5、y 3.1–96.9）。
- 不画底色：SVG 只有字形本体，没有字外白边。

## 3. 33 个码位一览

「字形」= 该码位实际对应的汉字；「四库页」=《四庫全書》PDF（`siku.pdf`，767 页）里
取到该字形的**页号**；「字体子集」= 该页内嵌 TrueType 子集文件名；gid = 字形在该子集里的
glyph id；「子路径 / 长度」= 交付 SVG 的闭合子路径数与 `path` 数据字符数。

| 码位 | 字形 | 源文出处（次数） | 四库页 | 字体子集 | gid | 子路径 | 长度 | 轮廓来源 |
|---|---|---|---|---|---|---|---|---|
| U+E319 | 陗 | lunyu-9 (1) | 328 | AAAAAT_HYFangSongS.ttf | 193 | 4 | 2640 | 四库内嵌仿宋 |
| U+E3E1 | 蹵 | mengzi-3 (3) | 203 | AAAAAR_HYFangSongS.ttf | 183 | 4 | 3299 | 四库内嵌仿宋 |
| U+E413 | 儛 | mengzi-2 (2) | 397 | AAAAAU_HYFangSongS.ttf | 9 | 10 | 3733 | 四库内嵌仿宋 |
| U+EAA9 | 及 | lunyu-4, mengzi-2 (2) | 3 | AAAAAE_HYFangSongS.ttf | 45 | 2 | 1556 | 四库内嵌仿宋 |
| U+EAD2 | 裏 | mengzi-5, mengzi-7 (2) | 32 | AAAAAK_HYFangSongS.ttf | 171 | 4 | 3195 | 四库内嵌仿宋 |
| U+EADC | 涖 | mengzi-8 (1) | 304 | AAAAAT_HYFangSongS.ttf | 100 | 7 | 2604 | 四库内嵌仿宋 |
| U+EAE1 | 鼂 | mengzi-7 (1) | 518 | AAAAAV_HYFangSongS.ttf | 223 | 11 | 3247 | 四库内嵌仿宋 |
| U+EAE5 | 麫 | mengzi-7 (1) | 509 | AAAAAV_HYFangSongS.ttf | 221 | 4 | 3501 | 四库内嵌仿宋 |
| U+EAF3 | 鞟 | lunyu-6 (4) | 238 | AAAAAS_HYFangSongS.ttf | 207 | 7 | 4197 | 四库内嵌仿宋 |
| U+EAF5 | 鶃 | mengzi-6 (7) | 505 | AAAAAV_HYFangSongS.ttf | 219 | 8 | 4302 | 四库内嵌仿宋 |
| U+EB53 | 鎰 | mengzi-4 (1) | 407 | AAAAAU_HYFangSongS.ttf | 195 | 10 | 3487 | 四库内嵌仿宋 |
| U+EEB9 | 个 | daxue (2) | 44 | AAAAAN_HYFangSongS.ttf | 2 | 2 | 3279 | **中華書局本扫描件描摹**（四库仿宋版另存 `probe/glyph2/work/U+EEB9_from_siku_font.svg`） |
| U+EEF8 | 嘑 | mengzi-11 (4) | 615 | AAAAAW_HYFangSongS.ttf | 21 | 4 | 3499 | 四库内嵌仿宋 |
| U+EF6C | 涖 | lunyu-8, lunyu-9 (5) | 304 | AAAAAT_HYFangSongS.ttf | 100 | 7 | 2604 | 四库内嵌仿宋 |
| U+EF7C | 菑 | zhongyong (1) | 45 | AAAAAN_HYFangSongS.ttf | 178 | 7 | 3334 | 四库内嵌仿宋 |
| U+EF88 | 徇 | lunyu-2 (2) | 12 | AAAAAH_HYFangSongS.ttf | 78 | 4 | 2621 | 四库内嵌仿宋 |
| U+EFAF | 著 | dufa (2) | 12 | AAAAAH_HYFangSongS.ttf | 174 | 4 | 2925 | 四库内嵌仿宋 |
| U+EFB1 | 矙 | mengzi-8 (4) | 497 | AAAAAV_HYFangSongS.ttf | 117 | 13 | 4507 | 四库内嵌仿宋 |
| U+EFBB | 稟 | lunyu-2, lunyu-9, mengzi-11 (9) | 22 | AAAAAJ_HYFangSongS.ttf | 150 | 6 | 2688 | 四库内嵌仿宋 |
| U+F03F | 讁 | mengzi-7 (1) | 528 | AAAAAV_HYFangSongS.ttf | 175 | 11 | 5287 | 四库内嵌仿宋 |
| U+F059 | 遡 | dingben (1) | 757 | AAAAAAX_HYFangSongS.ttf | 106 | 4 | 3640 | 四库内嵌仿宋 |
| U+F082 | 飦 | mengzi-5 (3) | 465 | AAAAAV_HYFangSongS.ttf | 209 | 5 | 2433 | 四库内嵌仿宋 |
| U+F099 | 鰌 | lunyu-8 (1) | 294 | AAAAAT_HYFangSongS.ttf | 212 | 17 | 4503 | 四库内嵌仿宋 |
| U+F0A8 | 鼃 | mengzi-4 (5) | 449 | AAAAAU_HYFangSongS.ttf | 221 | 10 | 3744 | 四库内嵌仿宋 |
| U+F0AB | 鼗 | lunyu-9 (3) | 341 | AAAAAT_HYFangSongS.ttf | 223 | 6 | 4576 | 四库内嵌仿宋 |
| U+F297 | 覸 | mengzi-5 (3) | 464 | AAAAAV_HYFangSongS.ttf | 169 | 9 | 3983 | 四库内嵌仿宋 |
| U+F325 | 兖 | lunyu-4 (1) | 182 | AAAAAR_HYFangSongS.ttf | 14 | 3 | 2372 | 四库内嵌仿宋 |
| U+F3C0 | 㧻 | mengzi-5 (1) | 475 | AAAAAV_HYFangSongS.ttf | 2 | 2 | 2769 | 四库内嵌仿宋 |
| U+F3F3 | 惛 | mengzi-1 (2) | 388 | AAAAAU_HYFangSongS.ttf | 56 | 5 | 3033 | 四库内嵌仿宋 |
| U+F3FF | 虛 | mengzi-6, mengzi-8 (2) | 24 | AAAAAJ_HYFangSongS.ttf | 168 | 2 | 2600 | 四库内嵌仿宋 |
| U+F430 | 厄 | mengzi-14 (1) | 214 | AAAAAS_HYFangSongS.ttf | 16 | 2 | 1278 | 四库内嵌仿宋 |
| U+F5AC | 藳 | lunyu-7 (1) | 269 | AAAAAS_HYFangSongS.ttf | 156 | 8 | 4141 | 四库内嵌仿宋 |
| U+F5C2 | 橅 | dingben (1) | 757 | AAAAAAX_HYFangSongS.ttf | 45 | 12 | 3534 | 四库内嵌仿宋 |

## 4. 字形释读是怎么定的（33/33）

源文里的 PUA 码位没有字形，必须先确定「这个码位到底是哪个字」。做法：

1. 把源文 `content/*.typ`（剥掉 `#zhu[`、`[`、`]` 标记）与《四庫全書》PDF 的文字层
   `siku_flat.txt` 逐字对齐；四库用 U+FE41–FE44 代替「」『』，标点另有归一化。
2. 对齐后读取该位置的**真实 Unicode 码位**，即为该 PUA 码位的字形。
   32 个码位直接由四库文字层给出（上表「字形」列）。
3. **U+EFAF = 著**：该处出自《四書章句集注·讀論語孟子法》「論孟只剩讀□，便自意足。學者須是玩味。
   若以語言解□，意便不足。」，此篇不在四库文字层里，改用网页核对《讀論語孟子法》全文
   （liangshuming.cn：「論孟只剩讀著，便自意足……若以語言解著，意便不足」）确定。
4. **U+EF6C 与 U+EADC 同为「涖」**（U+6D96），是源文里两个不同码位指向同一个字；
   交付的是两个内容相同的 SVG 文件。

释读结果与四库原字逐一排版比对（33/33 见 §7）。

## 5. 轮廓是怎么来的

### 5.1 首选路径：四库内嵌 TrueType 子集

《四庫全書》PDF 每页内嵌若干 TrueType **子集字体**（`HYFangSongS` 仿宋、`SimSun`、
`TimesNewRoman`、`Cambria`）。这些子集的 `cmap` 是 (1,0) format 6，映射 code → `uniXXXX`
字形名；`getBestCmap()` 返回空，必须直接读 `tt["cmap"].tables[0].cmap`。

管线（`probe/glyph2/generate.py`）：

1. `page.get_texttrace()` 找到目标字在四库某页的 **glyph id**；
2. 用该子集的 glyph order 反查 `order[gid] == "uni%04X" % codepoint`，确认字形身份；
3. `RecordingPen` 取出轮廓（TrueType 全是二次贝塞尔，无三次曲线），
   把隐含的 on-curve 中点展开成显式的 `Q` 段；
4. 变换到 viewBox：等比缩放 k = h_noto / h_fang（h = 墨迹高度），
   水平居中于 Noto 墨迹中心，**y 轴翻转**（字体 y 向上、SVG y 向下）：
   - x_vb = (x_f - c_fx) * k / 10 + (n_x0 + n_x1) / 20
   - y_vb = (880 - n_y0) / 10 - (y_f - f_bottom) * k / 10
   （880 = Noto 表意字身框上沿，n_y0 = Noto 同字墨迹下沿）
5. 子路径方向归一：把负面积（顺时针）的轮廓反转成正面积。反转时**二次贝塞尔的控制点保持不变**
   （P0→C→P1 反向即 P1→C→P0）；若把控制点镜像成 C' = P0 + P1 − C，画出来的是镜像曲线，
   字形会被扭曲。
6. 坐标取 2 位小数后再取方向、最后输出。

自校验：每个轮廓反转后按密集采样比对点集，必须与原轮廓**完全一致**（本次 33 字 × 全部轮廓
0 失败）；每个轮廓用格林公式算有向面积，单段二次贝塞尔 P0→C→P1 的贡献为
(1/6) * [2*(P0×C) + 2*(C×P1) + (P0×P1)]（已用数值积分核对）。

### 5.2 例外：U+EEB9「个」（扫描件描摹）

「个」取自**中華書局本《四書章句集注》影印本**第 22 页（书眉页码「一一」）大字章句传文
「秦誓曰：『若有一□臣……』」，同页注文「□，古賀反，書作介」自证该缺字为「个」。
该页是 1-bit 位图（1664×2434，约 73 dpi）且无文字层，只能描摹：

1. 取原生 1-bit 位图（不重采样），按落版矩形换算 native px ↔ 600 dpi px；
2. 裁字格（native x 522–580, y 1822–1875），同列字格节距实测 50 native px；
3. 高斯平滑 σ=0.45 px → ×8 LANCZOS 上采样；
4. marching squares（线性插值，歧义格用双线性鞍点判定）→ 闭合子像素轮廓；
5. Douglas–Peucker 简化（eps = 0.10 viewBox 单位）；
6. 按 Noto Serif CJK TC「个」的 em 内墨迹框落位（水平居中，底边对齐）。

本目录里保留的是**描摹版**（2 个闭合子路径，path 数据 3279 字符）。
四库仿宋版另存 `probe/glyph2/work/U+EEB9_from_siku_font.svg` 供比对。

## 6. 精度

- 轮廓是矢量曲线本身，不是位图描摹的折线逼近（U+EEB9 除外，它本来就是描摹的）。
- 量化误差只有 2 位小数的坐标取整：相对字宽（≈80 单位）最大 0.005 单位 = 0.005% em，
  远小于 1/600 dpi 扫描件的像素粒度。
- 落位误差：墨迹框与 Noto 同字墨迹框逐字对齐，水平方向居中误差 0（同一中心），
  垂直方向底边对齐，误差 0；缩放比取自两字的墨迹高度比，等比不变形。
- 风格差异：四库用**仿宋**刻本，正文用**明体**（Noto Serif CJK TC），回退字与正文的
  笔形风格不同，但字面框、基线、字重密度一致，可接受。

## 7. 验证记录

| 验证项 | 方法 | 结果 |
|---|---|---|
| 结构/几何 | `probe/glyph2/validate.py`：单 svg 单 path、viewBox、fill、fill-rule、无底色、M/Z 配对、坐标 0–100、子路径方向一致 | **33/33 通过，0 问题** |
| 字形身份（横排） | `probe/glyph2/verify.typ` 编译成 PDF，第 1 页「Noto 真字 + SVG」6×6 网格（33 组），逐个肉眼核对 | **33/33 与真字一致**（无方框、无错字） |
| 逐字与原书并排 | `probe/glyph2/compare.py`：左＝四库 PDF 该字的页面裁切（400 dpi），右＝交付 SVG（200 dpi 渲染），共 5 张对照表 | **33/33 一致** |
| 扫描件并排 | 「个」：`probe/glyph2/png/eeb9_scan_vs_svg.png`，左＝中華書局本 p22 字格，右＝交付 SVG | **一致**（同一字、同一朝向） |
| 竖排方向 | `probe/glyph2/verify2.typ`：zh-book 竖排排「甲 + 真字 + SVG + 乙」 | **见 §8 —— 宏包层有缺陷** |

四库 PDF 把这类缺字印成蓝色，属其排版标记，不影响字形比对。

## 8. 竖排方向：实测结论与宏包层的问题

在 `typst-vertical.exe`（本工程自带的竖排内核）里，用**左上角 L 形 + 右下角小方点**的不对称
标记实测各包裹方式的净旋转（`probe/glyph2/orient.typ`、`an_orient3.py`）：

| 包裹方式 | 竖排下的净旋转 |
|---|---|
| 裸 `image` | 90°（顺时针） |
| `rotate(90deg, reflow: true, image)` ← **core.typ:167 现在的写法** | **180°（上下颠倒）** |
| `rotate(-90deg, reflow: true, image)` / `upright(image)` | **0°（正立）** |

**结论：本目录的 SVG 本身是正立的（标准方向），符合交付规格；但 `core.typ` 的
`glyph-fallback` 目前用 `rotate(90deg, reflow: true, …)` 包裹，行内图在竖排里被转了 180°，
成品书里的这些缺字会上下颠倒。** 宏包不在本目录的改动范围内（只允许改 `glyphs/`），
故此处只记录问题与改法：

``typst
// tategaki/core.typ:167  —— 把 rotate(90deg, reflow: true, …) 换成下面任一种
box(upright(image(bytes(svg), format: "svg", width: 1em, height: 1em)))
box(rotate(-90deg, reflow: true, image(bytes(svg), format: "svg", width: 1em, height: 1em)))
``

改完后 `probe/glyph2/verify2.typ` 第 2 页（`dir: ttb` + `upright`）即为字形正立、
与同行真字齐平的实测结果，可作验收依据。

## 9. 与中華書局本的关系、未覆盖项与风险

- 33 个字里 **32 个的轮廓取自四庫本的仿宋**（内嵌字体精确轮廓），只有 U+EEB9「个」取自
  中華書局本的扫描件描摹。任务书要求「四库内嵌字体优先，取不到才描摹」，此处即按此执行。
- 中華書局本扫描件无文字层，字符定位只能靠「读版心 → 定卷 → 渲染页面 → 肉眼找字」，
  自动模板匹配在 399 页上信度不足（最高 IoU 仅 0.26–0.49），**逐字扫描件并排只做了「个」一字**；
  其余 32 字的原字比对是在四库 PDF 上做的（它们本来就是从四库同一页同一字形提取的）。
- 两本之间存在刻本用字／笔形差异时，本目录一律以**四库本用字**为准；
  异体风险较高的字（陗、鞟、涖、讁、麫、儛、鰌 等）**尚未与中華書局本逐字核对**。
- 「个」在四库本用仿宋，在中華書局本为刻本写法，二者字形不同；本目录保留描摹版（更贴近
  源文所据底本），四库仿宋版另存备查。

## 10. 复现步骤

``powershell
cd C:\\Users\\mei\\minimax\\vt\\probe\\glyph2
py -3 generate.py        # 从四库内嵌字体重新生成 33 个 SVG（跳过 U+EEB9）
py -3 validate.py        # 结构 + 几何 + 方向校验
py -3 compare.py         # 与四库 PDF 原字并排对照表 -> png/cmp_sheet*.png
py -3 fix_eeb9.py        # 描摹版 U+EEB9 的 y 翻转 + 方向归一（可重复执行）
cd C:\\Users\\mei\\minimax\\vt\\probe\\glyph2
& C:\\Users\\mei\\minimax\\vt\\bin\\typst-vertical.exe compile --root C:/Users/mei/minimax/vt --font-path C:/Users/mei/minimax/vt/fonts-local --font-path C:/Users/mei/minimax/vt/tategaki/bench/fonts verify.typ verify.pdf
``

（系统 `typst 0.15.1` 没有竖排内核，竖排验证必须用 `bin/typst-vertical.exe`。）

## 11. 全量缺字普查（`content/*.typ` vs Noto Serif CJK TC）

- 范围：`sishu-print/content/*.typ` 共 34 个文件、278 491 个字符。
- 结果：**33 个 PUA 码位缺字，合计 80 处**（另有 U+000A 换行 5 746 次，非缺字）。
- `NotoSerifCJKtc-Regular.otf` / `-Bold.otf` 的 cmap 里**私用区码位数为 0**；
  `HaranoAjiMincho-Regular.otf` 只有 5 个。系统字体（`C:\\Windows\\Fonts` + `fonts-local` +
  `bench/fonts`）中只有 `方正仿宋简体`/`方正楷体简体`/`STFANGSO`/`STKAITI`/`STSONG`/
  `STXIHEI`/`STZHONGS` 覆盖 U+E3E1 / U+E319 / U+E413，`SegoeIcons`/`segmdl2` 覆盖
  U+E413 / U+F5AC / U+F3C0；**其余 28 个 PUA 码位没有任何字体覆盖**，所以这 33 个字在
  新排版里都会缺字，不止 U+EEB9。
- 次数与出处见 §3 的「源文出处」列（脚本 `probe/glyph2/survey.py`）。
