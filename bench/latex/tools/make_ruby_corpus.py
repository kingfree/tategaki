#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""make_ruby_corpus.py — 从 corpus/neko.txt 生成带注音的 src/g-corpus-ruby.tex。

只在三个词上插 \\ruby{}{}（luatexja-ruby 语法），其余字节原样保留：
    吾輩 → \\ruby{吾輩}{わがはい}
    見当 → \\ruby{見当}{けんとう}
    掌   → \\ruby{掌}{てのひら}
段落结构（空行）不变。用法:
    python3 tools/make_ruby_corpus.py [corpus/neko.txt] [src/g-corpus-ruby.tex]
"""
import sys

RUBY = [("吾輩", "わがはい"), ("見当", "けんとう"), ("掌", "てのひら")]

src = sys.argv[1] if len(sys.argv) > 1 else "corpus/neko.txt"
dst = sys.argv[2] if len(sys.argv) > 2 else "src/g-corpus-ruby.tex"

with open(src, encoding="utf-8", newline="") as f:
    text = f.read()

counts = {}
for base, ruby in RUBY:
    counts[base] = text.count(base)
    text = text.replace(base, "\\ruby{%s}{%s}" % (base, ruby))

header = (
    "%% 由 tools/make_ruby_corpus.py 从 %s 自动生成，请勿手改。\n"
    "%% 变换: 吾輩→\\ruby{吾輩}{わがはい}（%d 处）, 見当→\\ruby{見当}{けんとう}（%d 处）, "
    "掌→\\ruby{掌}{てのひら}（%d 处）；其余字节原样。\n"
) % (src, counts["吾輩"], counts["見当"], counts["掌"])

with open(dst, "w", encoding="utf-8", newline="") as f:
    f.write(header)
    f.write(text)

print("wrote", dst, counts)
