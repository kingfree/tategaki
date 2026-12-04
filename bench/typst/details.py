#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""details.py — 报告用细节：差异行的全文、约物步进表、文本提取顺序。"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compare as C

BASE = C.BASE


def line_text(rs):
    return "".join(C.norm(r["char"]) for r in rs if r["char"] not in C.SPACES)


def main():
    typst_name = sys.argv[1] if len(sys.argv) > 1 else "t-typst-nowidow"
    t = C.summarize("typst", C.load(os.path.join(C.TYPST, typst_name + "-glyphs.json")))
    a = C.summarize("a", C.load(os.path.join(C.LATEX, "a-jlreq-lualatex-glyphs.json")))
    d = C.summarize("d", C.load(os.path.join(C.LATEX, "d-ltjtarticle-lualatex-glyphs.json")))

    print("== 差异行 p2 l7 ==")
    for name, s in (("typst", t), ("jlreq", a), ("ltjtarticle", d)):
        rs = s["lines"].get((2, 7))
        print("%-12s n=%d x=%.3f y0=%.3f\n   %s" % (
            name, len(line_text(rs)), rs[0]["origin"][0], rs[0]["origin"][1], line_text(rs)))
    print("\n== p2 l8（差异行的下一行）==")
    for name, s in (("typst", t), ("jlreq", a), ("ltjtarticle", d)):
        rs = s["lines"].get((2, 8))
        print("%-12s n=%d %s" % (name, len(line_text(rs)), line_text(rs)))

    print("\n== 约物步进（typst / jlreq / ltjtarticle；只列内容相同的行）==")
    for label, lb in (("jlreq", a), ("ltjtarticle", d)):
        rows = C.pair_stats(t, lb)
        print("-- vs", label)
        for key, tv, lv in rows:
            print("   %-4s typst %-10s latex %-10s" % (key, tv, lv))

    print("\n== 每页行数 / 字数直方图 ==")
    for name, s in (("typst", t), ("jlreq", a), ("ltjtarticle", d)):
        print("%-12s glyphs=%d pages=%d lines/page=%s hist=%s" % (
            name, s["glyphs"], s["pages"], s["lines_per_page"], s["hist"]))

    print("\n== 行首/行末字符统计（禁则观察）==")
    for name, s in (("typst", t), ("jlreq", a), ("ltjtarticle", d)):
        starts = {}
        ends = {}
        for rs in s["lines"].values():
            txt = line_text(rs)
            if not txt:
                continue
            starts[txt[0]] = starts.get(txt[0], 0) + 1
            ends[txt[-1]] = ends.get(txt[-1], 0) + 1
        print(name, "行首:", dict(sorted(starts.items(), key=lambda kv: -kv[1])[:12]))
        print(name, "行末:", dict(sorted(ends.items(), key=lambda kv: -kv[1])[:12]))


if __name__ == "__main__":
    main()
