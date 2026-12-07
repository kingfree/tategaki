# 竖排的最小化语言支持（韩语 / 越南语 / 汉字文化圈）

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
| `columns()` 段組み | `flow/compose.rs::page_contents`、`flow/mod.rs` | 段沿 block 轴堆叠，首段在右；`separator` 沿线方向；`balanced` 可用 |
| 竖排字形回退 | `inline/vertical.rs::is_rotated_upright` / `needs_rotation_fallback`、`inline/shaping.rs::shape_range` | 字体缺 `vert` 时，UCD `VerticalOrientation = R`/`Tr` 的字符（括号、破折号、省略号、长音符等）改判为侧排，由页面层的顺时针 90° 旋转到位；正立段复用首次整形的字形，相邻标点的挤压上下文不再丢失 |
| 缺 `vert` 字体里的点号与小書き仮名位置 | `inline/vertical.rs::punct_ink_shift` | 字体没换竖排字形时，内核量字形墨迹并沿 em 盒中心镜像到右上角；`lang: zh` + `region: TW`/`HK` 时一律移到正中（CLReq 2.1.2） |
| `vertical-lr`（蒙古文 / 满文 / 八思巴文，列自左向右） | `flow/*`、`inline/vertical.rs` | 页面变换是沿主对角线的镜像；正立段用镜像组、侧排段与行内非文本项用 `flip_y`；装饰线随镜像换边；`binding` 默认 `left` |
| 契丹小字断行 | 回归测试 `vertical-khitan` | UCD `LineBreak.txt` 把契丹小字归为 `AL`，WG2 N4943 的簇模型要求簇内不可断、簇间用空格——现有行为已符合规范，只补回归测试 |
| 韩语语节断行 | `text(word-break:)`、`inline/linebreak.rs` | `normal`（默认，글자 단위）/ `keep-all`（어절 단위，klreq 7.1.1）；竖排韩语另按 klreq 7.1.2 / 7.1.3 与 CSS WG #14627 过滤断点（行首 / 行尾禁则，标点与符号不与相邻韩文或汉字拆开） |
| 韩语标点 1em 字框与字间对齐 | `inline/shaping.rs::apply_korean_vertical_rules` | 竖排韩语的全角标点锁定为整格，不做断行与两端对齐的压缩（klreq 4.1.2）；行调整时不在括号 / 句读点 / 中点 / ？！/ 连字符 / 全角空格前后加宽（klreq 7.2.2） |
| 韩语符号替代（기호 대체） | `inline/korean.rs`、`inline/shaping.rs::shape_segment` | 竖排把半角 `,` `.` 与弯引号 `“”‘’` 替换为 `、` `。` 与 `「」『』`（klreq 6.1.2 / 6.1.3），整形前完成（替换后走字体 `vert`），文本层保留原字符 |
| 竖排独立度量层 | `inline/vmetrics.rs` | 字体 `vmtx` / `VORG` 优先；缺失或前进量不可用时合成 1em 字框（CSS Writing Modes 3 要求合成，启发式由实现自定） |

验证：单元测试（朝向规则、klreq 标点分类、竖排度量）、集成测试全绿；横排路径零变化。
测试用例在 `tests/suite/layout/inline/vertical.typ`（韩文、NFD 韩文、越南语、单字符、韩语四项、合成度量）。

## 没做

| 项 | 说明 |
|---|---|
| 韩语符号替代的边界 | 只替换跟在韩文 / 汉字 / 标点之后的句读点与引号；拉丁短语内部的 `,` `.` 与撇号、小数点 / 千分位、侧排（旋转）run 内的半角标点不替换 |
| 韩语「基字与上 / 下标之间不加宽」 | klreq 7.1.4；上 / 下标是独立的整形 run，跨 run 的边界加宽没有处理 |
| 竖排内的 RTL 文本 | RTL 文字一律侧排并在 run 内保留双向方向（CSS `text-orientation: mixed`）；段落基方向恒为自上而下，`direction: rtl` 不改变行的方向 |
| 装饰线的 `evade` | 竖排下不生效，线总是连续的 |
| 脚注 / 浮动体 / 页边行号 | 沿 block 轴放置，未做竖排专用版式 |
| 行取り（标题占 N 行） | 仍在宏包层（`ja-heading`），内核没有 `block(lines:)` 原语 |
| 合并的縦中横段 | 不画装饰线 |
| HTML 导出 | 竖排下直接报错（PDF / PNG / SVG 正常） |

## 字体

- 韩语：Malgun Gothic 有 `vert`（34 个码位，不含 ASCII 标点）；NanumGothic 完全没有竖排支持。
  Noto Serif CJK KR / Source Han Serif K 预期有完整 `vert` + `vrt2`。
- 越南语：Times New Roman / Arial / Segoe UI 覆盖全部附加符号，没有 `vert`（不需要）。
- 西夏文 / 契丹小字 / 女书：Windows 自带字体不覆盖，必须自带字体
  （Noto Serif Tangut、Noto Sans Nüshu、Noto Fangsong KSS Vertical 等）。
- 蒙古文 / 满文 / 八思巴文：Noto Sans Mongolian、Mongolian Baiti、Microsoft PhagsPa 都有 `vert`，
  但规范路径是旋转（已按旋转处理）。
