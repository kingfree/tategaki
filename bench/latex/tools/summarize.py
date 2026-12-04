#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""summarize.py — 把各变体的实测几何汇总成一张表（给 SPEC.md 用）。

用法: python3 tools/summarize.py out/*-geometry.json
"""
import json
import sys

rows = []
for path in sys.argv[1:]:
    d = json.load(open(path, encoding="utf-8"))
    name = path.split("/")[-1].replace("-geometry.json", "")
    ps = d["page_size"]
    p1 = d["pages"][0]
    lines = p1["lines"]
    l1 = lines[0]
    # 找一条「整行」（字数最多的行）看行内字距
    full = max(lines, key=lambda l: l["n"])
    steps = [round(full["chars"][i + 1]["em"][1] - full["chars"][i]["em"][1], 3)
             for i in range(len(full["chars"]) - 1)]
    pitches = [round(lines[i]["xc"] - lines[i + 1]["xc"], 4) for i in range(len(lines) - 1)]
    # 版心四角（首行字面框右缘 / 末行字面框左缘 / 行方向上下端）
    x_right = max(l["em"][2] for l in lines)
    x_left = min(l["em"][0] for l in lines)
    y_top = min(l["em"][1] for l in lines)
    y_bot = max(l["em"][3] for l in lines)
    hist = {}
    for l in lines:
        hist[l["n"]] = hist.get(l["n"], 0) + 1
    rows.append({
        "name": name,
        "page": "%.4f x %.4f" % (ps[0], ps[1]),
        "fonts": ", ".join(d["fonts"]),
        "npages": len(d["pages"]),
        "lines_p1": p1["n_lines"],
        "pitch": "%s..%s" % (min(pitches), max(pitches)) if pitches else "-",
        "line1_em": "[%.4f, %.4f, %.4f, %.4f]" % tuple(l1["em"]),
        "line1_n": l1["n"],
        "block": "x[%.4f, %.4f] y[%.4f, %.4f]" % (x_left, x_right, y_top, y_bot),
        "full_n": full["n"],
        "step_min": min(steps), "step_max": max(steps),
        "hist": dict(sorted(hist.items())),
    })

hdr = ["name", "page", "lines_p1", "pitch", "line1_em", "block", "full_n", "step_min", "step_max"]
for r in rows:
    print("## %s" % r["name"])
    for k in hdr[1:]:
        print("   %-10s %s" % (k, r[k]))
    print("   %-10s %s" % ("fonts", r["fonts"]))
    print("   %-10s %s (pages=%d)" % ("hist", r["hist"], r["npages"]))
