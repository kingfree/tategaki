# 编译耗时（WSL2 Ubuntu 26.04，24 核 / 15G，TeX Live 2025/Debian）

计时方式：`/usr/bin/time -f "%e" -o FILE <命令>`，命令行计时（含格式加载、字体加载）；
每个「语料 × 变体」跑 3 次取**中位数**。排版（platex / uplatex / lualatex）与
dvipdfmx 转 PDF 分开计；lualatex 直接出 PDF，所以没有 dvipdfmx 一栏。

脚本：`tools/timing.sh`（计时用 .tex 由 `tools/font_and_timing.sh` 生成，
类选项与 `src/*.tex` 完全一致，只是语料换成 `neko.txt` / `neko-long.txt`）。

| 变体 | 引擎 | neko.txt（约 1942 字）排版 | neko.txt dvipdfmx | neko-long.txt（约 9.1 万字）排版 | neko-long.txt dvipdfmx |
|---|---|---|---|---|---|
| a jlreq | lualatex | **3.28 s** | — | **5.97 s** | — |
| b jlreq | uplatex | **0.27 s** | **0.07 s** | **0.70 s** | **0.21 s** |
| c jlreq | platex | **0.27 s** | **0.06 s** | **0.53 s** | **0.19 s** |
| d ltjtarticle | lualatex | **2.84 s** | — | **5.52 s** | — |
| e tarticle | platex | **0.13 s** | **0.06 s** | **0.40 s** | **0.23 s** |
| f utarticle | uplatex | **0.12 s** | **0.07 s** | **0.36 s** | **0.20 s** |

原始三次（秒）：

```
neko      a lualatex  3.28 3.10 3.33
neko      b uplatex   0.27 0.27 0.27 | dvipdfmx 0.15 0.07 0.07
neko      c platex    0.27 0.28 0.27 | dvipdfmx 0.07 0.06 0.06
neko      d lualatex  2.84 2.84 2.84
neko      e platex    0.14 0.13 0.13 | dvipdfmx 0.07 0.06 0.06
neko      f uplatex   0.12 0.12 0.12 | dvipdfmx 0.09 0.07 0.07
neko-long a lualatex  5.99 5.87 5.97
neko-long b uplatex   0.70 0.88 0.53 | dvipdfmx 0.20 0.25 0.21
neko-long c platex    0.56 0.51 0.53 | dvipdfmx 0.19 0.19 0.22
neko-long d lualatex  6.11 5.52 5.48
neko-long e platex    0.38 0.40 0.40 | dvipdfmx 0.23 0.22 0.23
neko-long f uplatex   0.37 0.36 0.35 | dvipdfmx 0.24 0.20 0.19
```

观察：

* pLaTeX / upLaTeX 比 LuaLaTeX 快一个量级（0.1–0.7 s vs 2.8–6 s）；dvipdfmx 另加 0.06–0.25 s，
  总和仍然远小于 LuaLaTeX。
* jlreq 比经典类慢：jlreq 的 JFM 是自己生成的 VF/TFM（`jlreq-v` 等），经典类直接用 JIS 度量。
* neko-long（9.1 万字，约 125 段）相对 neko（1942 字）只慢 2–5 倍，字体加载和格式加载的固定成本占比很大
  （LuaLaTeX 的 2.8 s 里大部分是 luaotfload 加载 HaranoAji + 格式初始化）。
* 第一次跑会略慢（字体缓存 / 格式页缓存），所以取 3 次中位数。
