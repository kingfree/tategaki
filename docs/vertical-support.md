# 竖排的最小化语言支持（韩语 / 越南语 / 汉字文化圈）

调研材料：

- `research/ko-vi.md`：韩语部分（A 节，规范、字体 `vert` 实测、现有软件、fork 现状与 8 条缺口）。
  越南语部分（B）与汇总改动清单（C）未写完，实验文件在 `research/vi-0*.typ`。
- `research/sinosphere/REPORT.md`：西夏文、契丹文、女真文、彝文、女书、蒙古文、满文、八思巴文等
  的 Unicode 范围、行进方向、字体、现有软件支持，以及按 UCD `VerticalOrientation` 给出的改动清单。

下面只列**已经落进内核**的改动和明确**没做**的部分。

## 已实现（内核 `feat/vertical-min`）

| 改动 | 位置 | 说明 |
|---|---|---|
| 韩文组合字母正立 | `inline/vertical.rs::is_upright` | 增加 U+1100–11FF、A960–A97F、D7B0–D7FF。NFD 形式的韩文（旧韩文、国语史文献）不再被逐字母旋转 |
| 韩语 / 越南语不做 CJK 标点挤压 | `inline/shaping.rs::cjk_punct_style`、`calculate_adjustability` | 新增 `CjkPunctStyle::None`；全角标点保持自然宽度，连续约物不压缩；括号的开合行为不变 |
| 修掉「文本元素末尾单字符被强制侧排」 | `inline/collect.rs`、`inline/vertical.rs::orientation_at` | 竖排下每个文本元素尾部被追加了 U+202C（POP DIRECTIONAL FORMATTING），它成了「非正立邻居」，使元素末尾的单个拉丁字母 / 数字被旋转。现在只在真的插入了嵌入符时才追加，并且判朝向时忽略 default-ignorable 字符 |
| 补齐 UCD `VerticalOrientation = U` 的文字 | `is_upright` | 女书、契丹小字、Tangut Components / Supplement、女真文、假名扩展、带圈汉字补充、迭代号 / 越南语读音标记、Tai Xuan Jing、易经卦象、注音修饰符。西夏文与彝文原本已覆盖 |
| 蒙古文 / 八思巴文永远侧排 | `orientation_at::is_rotated_vertical` | 这些文字在字体里本来就是竖写的（VO=R），横向排时是躺倒的；页面层的顺时针 90° 正好还原。孤立字母也必须旋转 |
| 越南语所有拉丁字母侧排 | `orientation_at(…, rotate_all)` | 越南语的词必须整体旋转，孤立的单字母词（如 `ý`）也要侧排 |
| 行内装饰线 | `inline/deco.rs::decorate_vertical`、`inline/vertical.rs` | `underline` 在列的**右**侧、`overline` 在列的**左**侧、`strike` 穿过列轴；按行的 em 盒定位，upright 与 sideways 一致；可跨列断开；`evade` 在竖排下不生效 |
| 基线位移（`#super` / `#sub`） | `inline/vertical.rs::build_vertical` | 正立字也生效：正位移往页面左，负位移往页面右（上付き在右） |
| `columns()` 段組み | `flow/compose.rs::page_contents_vertical`、`flow/mod.rs` | 段沿 block 轴堆叠，首段在右；`separator` 沿线方向；`balanced` 可用 |
| 竖排字形回退 | `inline/vertical.rs::is_rotated_upright` / `needs_rotation_fallback`、`inline/shaping.rs::shape_range` | 字体缺 `vert` 时，UCD `VerticalOrientation = R`/`Tr` 的字符（括号、破折号、省略号、长音符等）改判为侧排，由页面层的顺时针 90° 旋转到位 |

验证：单元测试 10 项（朝向规则）、集成测试 3909 项全绿；横排路径零变化。
测试用例在 `tests/suite/layout/inline/vertical.typ`（韩文、NFD 韩文、越南语、单字符）。

## 没做（按代价排序）

| 项 | 代价 | 说明 |
|---|---|---|
| 蒙古文 / 满文 / 八思巴文的「列自左向右」（vertical-lr） | 40–70 行，3 个文件 | 需要页面层转置 + 字形层两个补偿变换 + 行内盒翻转；只改旋转方向会把字形镜像。方案见 sinosphere 报告 M3 |
| 契丹小字断行 | ~10 行 | UAX #14 把契丹小字归为 `AL`（不可字间断行），长文会溢出版心；需要按 `ID` 补断点（报告 M4） |
| 韩语西式标点的 1em 字框 | 宏包 | 韩文字体的 `vmtx` 给 ASCII 句号 / 逗号的竖排前进量是比例宽度（Malgun Gothic 的 `.` 只有 0.148em，换一个字重就是 1em）。宏包可以用 1em 的盒子包住 |
| 韩语「기호 대체」（`.`→`。`、`,`→`、`、`'`→`「`） | 宏包 | Hancom Office 的做法；用 show rule 即可 |
| 韩语按语节断行（CSS `word-break: keep-all`） | 内核 | klreq 允许「音节」或「语节」两种；typst 目前只有前者 |
| 、。与小書き仮名在缺 `vert` 字体里的位置 | 宏包 | 内核只自动旋转 R/Tr 字符，不会把 、。从字面左下挪到竖排位置；用 `punct-shift` 校正 |
| 韩语字间对齐 | 内核 | Hangul 不算 CJ script，不参与 `justifiables()`，只靠空格伸缩。klreq 默认就是 even-space，可接受 |

## 字体

- 韩语：Malgun Gothic 有 `vert`（34 个码位，不含 ASCII 标点）；NanumGothic 完全没有竖排支持。
  Noto Serif CJK KR / Source Han Serif K 预期有完整 `vert` + `vrt2`。
- 越南语：Times New Roman / Arial / Segoe UI 覆盖全部附加符号，没有 `vert`（不需要）。
- 西夏文 / 契丹小字 / 女书：Windows 自带字体不覆盖，必须自带字体
  （Noto Serif Tangut、Noto Sans Nüshu、Noto Fangsong KSS Vertical 等）。
- 蒙古文 / 满文 / 八思巴文：Noto Sans Mongolian、Mongolian Baiti、Microsoft PhagsPa 都有 `vert`，
  但规范路径是旋转（已按旋转处理）。
