#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""check_text.py — 逐字核对：语料 vs PDF 抽出的字形序列（内容流顺序）。

用法: python3 tools/check_text.py out/<变体>-glyphs.json [corpus/neko.txt]
把竖排 presentation form (U+FE10–FE19, U+FE30–FE44) 归一化成基字符后比较，
报告缺字/多字/顺序差异。
"""
import json
import sys
import unicodedata

# 竖排 presentation form -> 基字符
VERT = {
    0xFE10: "，", 0xFE11: "、", 0xFE12: "。", 0xFE13: "：", 0xFE14: "；",
    0xFE15: "！", 0xFE16: "？", 0xFE17: "（", 0xFE18: "）", 0xFE19: "…",
    0xFE30: "︰", 0xFE31: "‥", 0xFE32: "︳", 0xFE33: "︴", 0xFE34: "︵",
    0xFE35: "（", 0xFE36: "）", 0xFE37: "｛", 0xFE38: "｝", 0xFE39: "︽",
    0xFE3A: "︾", 0xFE3B: "︿", 0xFE3C: "﹀", 0xFE3D: "﹁", 0xFE3E: "﹂",
    0xFE3F: "﹃", 0xFE40: "﹄", 0xFE41: "「", 0xFE42: "」", 0xFE43: "『",
    0xFE44: "』", 0xFE45: "﹅", 0xFE46: "﹆", 0xFE47: "﹇", 0xFE48: "﹈",
    0xFE49: "﹉", 0xFE4A: "﹊", 0xFE4B: "﹋", 0xFE4C: "﹌", 0xFE4D: "﹍",
    0xFE4E: "﹎", 0xFE4F: "﹏",
}


def norm(s):
    out = []
    for ch in s:
        o = ord(ch)
        if o in VERT:
            out.append(VERT[o])
        else:
            out.append(ch)
    return "".join(out)


path = sys.argv[1]
corpus_path = sys.argv[2] if len(sys.argv) > 2 else "../corpus/neko.txt"
recs = json.load(open(path, encoding="utf-8"))
got = "".join(r["char"] for r in recs)
corpus = open(corpus_path, encoding="utf-8").read().replace("\n", "")

g = norm(got)
print("variant:", path)
print("  corpus chars:", len(corpus), " glyph records:", len(recs), " norm chars:", len(g))
# 逐字对齐（用 difflib 找差异）
import difflib
sm = difflib.SequenceMatcher(None, corpus, g, autojunk=False)
ops = [op for op in sm.get_opcodes() if op[0] != "equal"]
print("  diff blocks:", len(ops))
for tag, i1, i2, j1, j2 in ops[:20]:
    print("   %-8s corpus[%d:%d]=%r  pdf[%d:%d]=%r" % (
        tag, i1, i2, corpus[i1:i2], j1, j2, g[j1:j2]))
if not ops:
    print("  => 逐字完全一致（归一化竖排 presentation form 后）")
