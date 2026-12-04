#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""measure_geometry.py — 从 PDF 实测竖排几何（页面尺寸 / 每行字面框 / 行距 / 每行字数 / 字体）。

用法:
    python3 measure_geometry.py IN.pdf [--json OUT.json] [--em-mode auto|h|rot|pen]
                                        [--pages N]

字面框 (em box, 1zw 见方) 的算法
--------------------------------
HaranoAjiMincho 的设计空间: unitsPerEm=1000, 字面框 = [0,1000] x [-120,880]
（水平原点落在字面框左缘、基线上 120 单位处；OS/2 typo asc/desc = 880/-120）。
设 MuPDF 报告的字形原点为 P、字号为 s（bp），则

  h   (文本矩阵水平, dir≈(1,0)):  em = [P.x, P.x+s] x [P.y-0.88s, P.y+0.12s]
  rot (文本矩阵顺时针转 90°, dir≈(0,1)): em = [P.x-0.12s, P.x+0.88s] x [P.y, P.y+s]
  pen (竖排原点 = 字面框上边中点, 即 MuPDF 的 origin 就是 pen):
        em = [P.x-0.5s, P.x+0.5s] x [P.y-0.12s, P.y+0.88s]

注意: PyMuPDF get_texttrace() 给的 char "bbox" 不是墨迹框，也不是字面框，而是 MuPDF
自己的布局框: x 方向 = advance 宽, y 方向 = 字体 ascender/descender 归一化到 1em。
所以字面框必须由 origin + 字体度量自己算（上面三种模式）。

--json 输出: {"page_size": [...], "fonts": [...], "pages": [{"page": n,
    "lines": [{"index": i, "em": [x0,y0,x1,y1], "n": 字数, "first": "...", "last": "...",
               "chars": [{"char": c, "origin": [...], "em": [...], "gid": g, "size": s}]}]}]}
"""
import json
import sys

try:
    import pymupdf
except ImportError:  # 老版本
    import fitz as pymupdf

# HaranoAjiMincho 的字面框（设计空间, 1000 单位）
EM_X0, EM_X1 = 0.0, 1000.0
EM_Y0, EM_Y1 = -120.0, 880.0


def em_box(px, py, s, mode, bbox=None):
    """按模式算字面框 [x0, y0, x1, y1]（PDF pt, 原点左上, y 向下）。

    rot 模式（文本矩阵顺时针转 90°，竖排里的拉丁字母/数字）: 字形本地 x(advance) 指向
    页面 +y，本地 y(up) 指向页面 +x。advance 不再是 1em，所以 y 方向用 MuPDF 布局框
    的高度（= advance）而不是 s。
    """
    k = s / 1000.0
    if mode == "h":
        x0 = px + EM_X0 * k
        x1 = px + EM_X1 * k
        y0 = py - EM_Y1 * k
        y1 = py - EM_Y0 * k
    elif mode == "rot":
        # 字形本地 x(advance) -> 页面 +y ; 字形本地 y(up) -> 页面 +x
        x0 = px + EM_Y0 * k
        x1 = px + EM_Y1 * k
        adv = (bbox[3] - bbox[1]) if bbox else s
        y0 = py + EM_X0 * k
        y1 = py + adv
    elif mode == "pen":
        # pen = 字面框上边中点 (VORG = em 框 (500, 880))
        x0 = px - 0.5 * s
        x1 = px + 0.5 * s
        y0 = py - (1000.0 - EM_Y1) * k
        y1 = py + (1000.0 + EM_Y0) * k
    else:
        raise ValueError(mode)
    return [x0, y0, x1, y1]


def pick_mode(direction, wmode):
    dx, dy = direction
    if abs(dx) > abs(dy):
        return "h"
    return "rot"


def collect(path, em_mode="auto", max_pages=None):
    doc = pymupdf.open(path)
    out = {"page_size": [doc[0].rect.width, doc[0].rect.height], "fonts": [], "pages": []}
    fonts = {}
    for f in doc[0].get_fonts(full=True):
        fonts[f[3]] = f  # basefont -> record
    out["fonts"] = sorted({f[3] for f in doc[0].get_fonts(full=True)})
    npages = doc.page_count if max_pages is None else min(doc.page_count, max_pages)
    for pno in range(npages):
        page = doc[pno]
        glyphs = []
        for sp in page.get_texttrace():
            direction = sp.get("dir", (1.0, 0.0))
            wmode = sp.get("wmode", 0)
            size = float(sp.get("size", 0.0))
            font = sp.get("font", "")
            mode = em_mode if em_mode != "auto" else pick_mode(direction, wmode)
            for ch in sp.get("chars", []):
                ucs, gid, origin, bbox = ch[0], ch[1], ch[2], ch[3]
                try:
                    c = chr(ucs) if ucs else ""
                except (ValueError, TypeError):
                    c = ""
                em = em_box(origin[0], origin[1], size, mode, bbox)
                glyphs.append({
                    "char": c, "gid": gid, "size": size, "font": font,
                    "origin": [origin[0], origin[1]],
                    "bbox": [bbox[0], bbox[1], bbox[2], bbox[3]],
                    "em": em, "mode": mode, "wmode": wmode,
                    "dir": [direction[0], direction[1]],
                })
        # 按行聚类: 用字面框的 x 中心
        lines = []
        for g in glyphs:
            xc = (g["em"][0] + g["em"][2]) / 2.0
            placed = False
            for ln in lines:
                if abs(ln["xc"] - xc) < 2.0:
                    ln["glyphs"].append(g)
                    placed = True
                    break
            if not placed:
                lines.append({"xc": xc, "glyphs": [g]})
        lines.sort(key=lambda l: -l["xc"])  # 右起
        plines = []
        for i, ln in enumerate(lines):
            gs = sorted(ln["glyphs"], key=lambda g: g["em"][1])
            em = [min(g["em"][0] for g in gs), min(g["em"][1] for g in gs),
                  max(g["em"][2] for g in gs), max(g["em"][3] for g in gs)]
            plines.append({
                "index": i + 1, "xc": ln["xc"], "em": em, "n": len(gs),
                "first": gs[0]["char"], "last": gs[-1]["char"],
                "chars": [{"char": g["char"], "gid": g["gid"], "size": round(g["size"], 4),
                           "origin": [round(g["origin"][0], 4), round(g["origin"][1], 4)],
                           "bbox": [round(v, 4) for v in g["bbox"]],
                           "em": [round(v, 4) for v in g["em"]],
                           "font": g["font"], "mode": g["mode"], "wmode": g["wmode"],
                           "dir": g["dir"]} for g in gs],
            })
        out["pages"].append({"page": pno + 1, "n_lines": len(plines), "lines": plines})
    return out


def summarize(data):
    print("page size: %.4f x %.4f pt" % tuple(data["page_size"]))
    print("fonts:", ", ".join(data["fonts"]))
    for pg in data["pages"]:
        print("--- page %d: %d lines" % (pg["page"], pg["n_lines"]))
        lines = pg["lines"]
        if not lines:
            continue
        pitches = [round(lines[i]["xc"] - lines[i + 1]["xc"], 4) for i in range(len(lines) - 1)]
        print("  line pitch (xc diff): min=%s max=%s" % (min(pitches), max(pitches)) if pitches else "  (1 line)")
        for ln in lines[:3] + lines[-1:]:
            em = ln["em"]
            print("  line %2d: em=[%.4f, %.4f, %.4f, %.4f] n=%d first=%r last=%r"
                  % (ln["index"], em[0], em[1], em[2], em[3], ln["n"], ln["first"], ln["last"]))
        counts = {}
        for ln in lines:
            counts[ln["n"]] = counts.get(ln["n"], 0) + 1
        print("  glyph-count histogram:", dict(sorted(counts.items())))
        # 行内字距
        full = [ln for ln in lines if ln["n"] >= 40]
        if full:
            ln = full[0]
            ys = [c["em"][1] for c in ln["chars"]]
            d = [round(ys[i + 1] - ys[i], 4) for i in range(len(ys) - 1)]
            print("  first full line (%d glyphs) em-top steps: min=%s max=%s; first em y0=%.4f"
                  % (ln["n"], min(d), max(d), ys[0]))
            print("  first full line char0=%r char%d=%r" % (ln["chars"][0]["char"], ln["n"] - 1, ln["chars"][-1]["char"]))
        modes = {(c["mode"], c["wmode"], tuple(c["dir"])) for ln in lines for c in ln["chars"]}
        print("  em modes/wmode/dir seen:", sorted(modes))


def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return 1
    path = args[0]
    em_mode = "auto"
    out_json = None
    max_pages = None
    i = 1
    while i < len(args):
        if args[i] == "--json":
            out_json = args[i + 1]
            i += 2
        elif args[i] == "--em-mode":
            em_mode = args[i + 1]
            i += 2
        elif args[i] == "--pages":
            max_pages = int(args[i + 1])
            i += 2
        else:
            i += 1
    data = collect(path, em_mode, max_pages)
    summarize(data)
    if out_json:
        with open(out_json, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=1)
        print("wrote", out_json)
    return 0


if __name__ == "__main__":
    sys.exit(main())
