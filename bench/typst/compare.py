#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""compare.py — typst 竖排 fork vs LaTeX 日文竖排基线：逐页、逐行、逐字坐标对标。

用法（WSL）:
    python3 compare.py [--typst t-typst-nowidow] [--json OUT.json] [--md OUT.md]

数据源（latex-baseline/tools 产出的同一 schema，内容流顺序 = 阅读顺序）:
    latex-baseline/out/<变体>-glyphs.json
    typst-vert/out/<typst>-glyphs.json

方法
----
1. 以「y 回跳」把内容流切成行（行内 y 单调增；换行 y 变小），按页编号。
2. 归一化竖排 presentation form（U+FE10–FE4F）回基本字符。
3. 逐 (页, 行) 比较字符序列（忽略空格：typst 给 ASCII 空格出了字形，LaTeX 当 glue）。
4. 内容相同的行再逐字比较 origin（PDF pt）。ASCII 字符（拉丁/数字）在竖排里是
   整体顺时针转 90° 的侧排 run，origin 口径与正立字形不同，单独统计。
5. 统计标点步进：同一行内相邻正立字形的 origin y 差，列出 ≠10pt 的「约物对」。
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.dirname(os.path.dirname(HERE))   # 仓库根
LATEX = os.path.join(BASE, "bench", "latex", "out")
TYPST = os.path.join(HERE, "out")

VARIANTS = [
    ("a-jlreq-lualatex", "jlreq + LuaLaTeX"),
    ("b-jlreq-uplatex", "jlreq + upLaTeX"),
    ("c-jlreq-platex", "jlreq + pLaTeX"),
    ("d-ltjtarticle-lualatex", "ltjtarticle + LuaLaTeX"),
    ("e-tarticle-platex", "tarticle + pLaTeX"),
    ("f-utarticle-uplatex", "utarticle + upLaTeX"),
]

VERT_FORMS = {
    "\uFE10": "，", "\uFE11": "、", "\uFE12": "。", "\uFE13": "：", "\uFE14": "；",
    "\uFE15": "！", "\uFE16": "？", "\uFE19": "…", "\uFE35": "（", "\uFE36": "）",
    "\uFE37": "｛", "\uFE38": "｝", "\uFE39": "〔", "\uFE3A": "〕", "\uFE3B": "【",
    "\uFE3C": "】", "\uFE3D": "《", "\uFE3E": "》", "\uFE3F": "〈", "\uFE40": "〉",
    "\uFE41": "「", "\uFE42": "」", "\uFE43": "『", "\uFE44": "』", "\uFE47": "［",
    "\uFE48": "］",
}
SPACES = (" ", "\u3000", "\u00A0")


def norm(s):
    return VERT_FORMS.get(s, s)


def is_rotated(ch):
    """ASCII 拉丁/数字/标点在竖排里是侧排 run。"""
    return ord(ch) < 0x2000 and ch not in SPACES


def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def segment(recs):
    """按 y 回跳切行，返回 {(page, line): [recs]}。"""
    lines = []
    cur, prev_y, page = [], None, None
    for r in recs:
        y = r["origin"][1]
        if cur and (r["page"] != page or y < prev_y - 1e-6):
            lines.append((page, cur))
            cur = []
        cur.append(r)
        page, prev_y = r["page"], y
    if cur:
        lines.append((page, cur))
    out, per_page = {}, {}
    for p, rs in lines:
        idx = per_page.get(p, 0)
        per_page[p] = idx + 1
        out[(p, idx)] = rs
    return out


def content(rs):
    return "".join(norm(r["char"]) for r in rs if r["char"] not in SPACES)


def steps(rs):
    """相邻正立字形的 origin y 步进：[(prev_char, char, step)]。"""
    up = [r for r in rs if not is_rotated(norm(r["char"]))]
    out = []
    for a, b in zip(up, up[1:]):
        out.append((norm(a["char"]), norm(b["char"]), round(b["origin"][1] - a["origin"][1], 3)))
    return out


def summarize(name, recs):
    lines = segment(recs)
    per_page = {}
    for (p, _) in lines:
        per_page[p] = per_page.get(p, 0) + 1
    hist = {}
    for rs in lines.values():
        n = len(content(rs))
        hist[n] = hist.get(n, 0) + 1
    return {
        "name": name, "glyphs": len(recs), "lines": lines,
        "pages": len(per_page), "lines_per_page": dict(sorted(per_page.items())),
        "hist": dict(sorted(hist.items())),
        "text": "".join(content(rs) for rs in lines.values()),
    }


def compare(ta, lb, max_report=10):
    res = {
        "latex": lb["name"], "label": lb.get("label", ""),
        "glyphs": [ta["glyphs"], lb["glyphs"]],
        "pages": [ta["pages"], lb["pages"]],
        "lines_per_page": [ta["lines_per_page"], lb["lines_per_page"]],
        "hist": [ta["hist"], lb["hist"]],
        "same_lines": 0, "diff_lines": 0, "only_typst": 0, "only_latex": 0,
        "up": {"n": 0, "max_dx": 0.0, "max_dy": 0.0, "sum_dx": 0.0, "sum_dy": 0.0},
        "rot": {"n": 0, "max_dx": 0.0, "max_dy": 0.0, "sum_dx": 0.0, "sum_dy": 0.0},
        "worst_up": [], "worst_rot": [], "diffs": [],
        "text_equal": ta["text"] == lb["text"],
    }
    keys = sorted(set(ta["lines"]) | set(lb["lines"]))
    for k in keys:
        t = ta["lines"].get(k)
        l = lb["lines"].get(k)
        if t is None:
            res["only_latex"] += 1
            continue
        if l is None:
            res["only_typst"] += 1
            continue
        tt, lt = content(t), content(l)
        if tt != lt:
            res["diff_lines"] += 1
            if len(res["diffs"]) < max_report:
                j = 0
                while j < min(len(tt), len(lt)) and tt[j] == lt[j]:
                    j += 1
                res["diffs"].append({
                    "page": k[0], "line": k[1],
                    "typst": {"n": len(tt), "head": tt[:8], "tail": tt[-8:],
                              "x": t[0]["origin"][0], "y0": t[0]["origin"][1]},
                    "latex": {"n": len(lt), "head": lt[:8], "tail": lt[-8:],
                              "x": l[0]["origin"][0], "y0": l[0]["origin"][1]},
                    "first_diff_at": j,
                })
            continue
        res["same_lines"] += 1
        tg = [r for r in t if r["char"] not in SPACES]
        lg = [r for r in l if r["char"] not in SPACES]
        for a, b in zip(tg, lg):
            ch = norm(a["char"])
            bucket = res["rot"] if is_rotated(ch) else res["up"]
            dx = a["origin"][0] - b["origin"][0]
            dy = a["origin"][1] - b["origin"][1]
            bucket["n"] += 1
            bucket["max_dx"] = max(bucket["max_dx"], abs(dx))
            bucket["max_dy"] = max(bucket["max_dy"], abs(dy))
            bucket["sum_dx"] += abs(dx)
            bucket["sum_dy"] += abs(dy)
            if abs(dx) > 0.5 or abs(dy) > 0.5:
                w = res["worst_rot"] if is_rotated(ch) else res["worst_up"]
                w.append({"page": k[0], "line": k[1], "char": ch,
                          "typst": a["origin"], "latex": b["origin"],
                          "dx": round(dx, 3), "dy": round(dy, 3)})
    for key in ("worst_up", "worst_rot"):
        res[key] = sorted(res[key], key=lambda g: -max(abs(g["dx"]), abs(g["dy"])))[:8]
    return res


def pair_stats(ta, lb):
    """约物对步进统计（只取两边内容相同的行）。"""
    out = {}
    for k in sorted(set(ta["lines"]) & set(lb["lines"])):
        t, l = ta["lines"][k], lb["lines"][k]
        if content(t) != content(l):
            continue
        for tag, rs in (("typst", t), ("latex", l)):
            for a, b, s in steps(rs):
                if abs(s - 10.0) < 0.02:
                    continue
                key = a + b
                d = out.setdefault(key, {"typst": [], "latex": []})
                d[tag].append(s)
    rows = []
    for key, d in out.items():
        def fmt(v):
            if not v:
                return "-"
            return "%.2f" % (sum(v) / len(v)) + ("×%d" % len(v) if len(v) > 1 else "")
        rows.append((key, fmt(d["typst"]), fmt(d["latex"])))
    rows.sort(key=lambda r: r[0])
    return rows


def main():
    args = sys.argv[1:]
    typst_name = args[args.index("--typst") + 1] if "--typst" in args else "t-typst-nowidow"
    out_json = args[args.index("--json") + 1] if "--json" in args else None
    out_md = args[args.index("--md") + 1] if "--md" in args else None

    t = summarize("typst-fork", load(os.path.join(TYPST, typst_name + "-glyphs.json")))
    print("== typst fork (%s) ==" % typst_name)
    print("glyphs=%d pages=%d lines=%d" % (t["glyphs"], t["pages"], len(t["lines"])))
    print("lines/page:", t["lines_per_page"], "hist:", t["hist"])

    results, pairs = [], {}
    for key, label in VARIANTS:
        lb = summarize(key, load(os.path.join(LATEX, key + "-glyphs.json")))
        lb["label"] = label
        r = compare(t, lb)
        results.append(r)
        pairs[key] = pair_stats(t, lb)
        u, ro = r["up"], r["rot"]
        print("\n== vs %s (%s) ==" % (key, label))
        print("glyphs %d/%d pages %d/%d lines/page %s / %s"
              % (r["glyphs"][0], r["glyphs"][1], r["pages"][0], r["pages"][1],
                 r["lines_per_page"][0], r["lines_per_page"][1]))
        print("identical lines %d, differing %d (only typst %d, only latex %d); text equal: %s"
              % (r["same_lines"], r["diff_lines"], r["only_typst"], r["only_latex"],
                 r["text_equal"]))
        if u["n"]:
            print("upright glyphs compared %d: max|dx|=%.4f max|dy|=%.4f mean|dx|=%.4f mean|dy|=%.4f"
                  % (u["n"], u["max_dx"], u["max_dy"], u["sum_dx"] / u["n"], u["sum_dy"] / u["n"]))
        if ro["n"]:
            print("sideways glyphs compared %d: max|dx|=%.4f max|dy|=%.4f mean|dx|=%.4f mean|dy|=%.4f"
                  % (ro["n"], ro["max_dx"], ro["max_dy"], ro["sum_dx"] / ro["n"], ro["sum_dy"] / ro["n"]))
        for g in r["worst_up"][:5]:
            print("   upright  p%d l%d '%s' typst=%s latex=%s dx=%.3f dy=%.3f"
                  % (g["page"], g["line"], g["char"], g["typst"], g["latex"], g["dx"], g["dy"]))
        for g in r["worst_rot"][:5]:
            print("   sideways p%d l%d '%s' typst=%s latex=%s dx=%.3f dy=%.3f"
                  % (g["page"], g["line"], g["char"], g["typst"], g["latex"], g["dx"], g["dy"]))
        for d in r["diffs"]:
            print("   DIFF p%d l%d: typst n=%d %s…%s | latex n=%d %s…%s | first diff @%d"
                  % (d["page"], d["line"], d["typst"]["n"], d["typst"]["head"], d["typst"]["tail"],
                     d["latex"]["n"], d["latex"]["head"], d["latex"]["tail"], d["first_diff_at"]))
        print("   non-10pt steps (pair: typst / latex):",
              ", ".join("%s: %s / %s" % p for p in pairs[key][:14]))

    if out_json:
        with open(out_json, "w", encoding="utf-8") as f:
            json.dump({"typst": {k: v for k, v in t.items() if k != "lines"},
                       "results": results, "pairs": pairs}, f, ensure_ascii=False, indent=1)
        print("\nwrote", out_json)


if __name__ == "__main__":
    main()
