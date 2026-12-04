#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""phenomena.py — 把对标时值得注意的现象从 geometry.json 里挖出来。

用法: python3 tools/phenomena.py out/a-jlreq-lualatex-geometry.json [out/d-...]
"""
import json
import sys

for path in sys.argv[1:]:
    d = json.load(open(path, encoding="utf-8"))
    name = path.split("/")[-1].replace("-geometry.json", "")
    print("=" * 20, name)
    for pg in d["pages"]:
        lines = pg["lines"]
        rot = [(ln["index"], c) for ln in lines for c in ln["chars"] if abs(c["dir"][1]) > 0.5]
        if rot:
            print(" page %d: 旋转字形 %d 个:" % (pg["page"], len(rot)))
            for idx, c in rot[:60]:
                print("   line %2d  %r size=%.3f origin=%s em=%s" % (
                    idx, c["char"], c["size"], c["origin"], c["em"]))
        odd = []
        for ln in lines:
            cs = ln["chars"]
            for i in range(len(cs) - 1):
                step = cs[i + 1]["em"][1] - cs[i]["em"][1]
                if abs(step - cs[i]["size"]) > 0.05:
                    odd.append((ln["index"], cs[i]["char"], cs[i + 1]["char"], step, cs[i]["size"]))
        if odd:
            print(" page %d 行内非 1zw 步进 %d 处:" % (pg["page"], len(odd)))
            for t in odd[:40]:
                print("   L%-2d  %r -> %r  step=%.4f (size=%.3f)" % t)
        # 竖排标点的 Unicode（vert 形式 vs 普通形式）
        vert = sorted({c["char"] for ln in lines for c in ln["chars"]
                       if 0xFE00 <= ord(c["char"] or "\0") <= 0xFE4F})
        if vert:
            print(" page %d 竖排 presentation form: %s" % (
                pg["page"], " ".join("%s(U+%04X)" % (c, ord(c)) for c in vert)))
