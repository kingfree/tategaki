#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""extract_glyphs.py — 从 PDF 抽逐字形记录（PyMuPDF），供 typst 侧逐字坐标对标。

用法:
    python3 extract_glyphs.py IN.pdf OUT.json

输出: JSON 数组，按内容流（content stream）顺序，每条
    {"page": int, "font": str, "size": float, "char": str,
     "origin": [x, y], "bbox": [x0, y0, x1, y1], "gid": int|null}
坐标是 PDF pt，原点在页面左上角、y 向下（PyMuPDF 约定）。

实现说明
--------
* 用 page.get_texttrace()：span 按内容流顺序给出；每个 span 的 "chars" 是
  (ucs, gid, origin, bbox) 四元组。PyMuPDF 1.24 及更早需要 extended=True 才带 chars，
  这里两种都试。
* "bbox" 是 MuPDF 的字形布局框，不是墨迹框：
    x 方向 = advance 宽；y 方向 = 字体 ascender/descender 归一化到 1em。
  竖排（Identity-V / vert 字形）时这个框仍然按「横向字形」算，
  所以要拿字面框（1zw 见方）请用 tools/measure_geometry.py（它用字体度量自己算）。
* "gid" 是 MuPDF 给的字形编号（子集字体里通常等于 CID）。抽不到就填 null。
* "size" 是 MuPDF 从文本矩阵读出的字号（bp）。
"""
import json
import sys


def _import_pymupdf():
    try:
        import pymupdf
        return pymupdf
    except ImportError:
        import fitz
        return fitz


def _r(v, nd=4):
    return round(float(v), nd)


def extract(path):
    pymupdf = _import_pymupdf()
    doc = pymupdf.open(path)
    out = []
    for pno in range(doc.page_count):
        page = doc[pno]
        try:
            spans = page.get_texttrace(extended=True)
        except TypeError:
            spans = page.get_texttrace()
        for sp in spans:
            font = sp.get("font") or ""
            size = float(sp.get("size") or 0.0)
            chars = sp.get("chars")
            if not chars:
                # 没有逐字形信息：把 span 的 content 按字符切开，位置只能给 span 的 origin
                content = sp.get("content") or ""
                origin = sp.get("origin") or (0.0, 0.0)
                bbox = sp.get("bbox") or (0.0, 0.0, 0.0, 0.0)
                for ch in content:
                    out.append({
                        "page": pno + 1, "font": font, "size": _r(size), "char": ch,
                        "origin": [_r(origin[0]), _r(origin[1])],
                        "bbox": [_r(bbox[0]), _r(bbox[1]), _r(bbox[2]), _r(bbox[3])],
                        "gid": None,
                    })
                continue
            for c in chars:
                if isinstance(c, dict):
                    ucs = c.get("ucs")
                    gid = c.get("gid")
                    origin = c.get("origin") or (0.0, 0.0)
                    bbox = c.get("bbox") or (0.0, 0.0, 0.0, 0.0)
                    csize = c.get("size", size)
                else:
                    ucs, gid, origin, bbox = c[0], c[1], c[2], c[3]
                    csize = size
                try:
                    ch = chr(ucs) if ucs else ""
                except (ValueError, TypeError):
                    ch = ""
                out.append({
                    "page": pno + 1,
                    "font": font,
                    "size": _r(csize),
                    "char": ch,
                    "origin": [_r(origin[0]), _r(origin[1])],
                    "bbox": [_r(bbox[0]), _r(bbox[1]), _r(bbox[2]), _r(bbox[3])],
                    "gid": int(gid) if isinstance(gid, int) else None,
                })
    return out


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    recs = extract(sys.argv[1])
    with open(sys.argv[2], "w", encoding="utf-8") as f:
        json.dump(recs, f, ensure_ascii=False, separators=(",", ":"))
    print("wrote %s: %d glyph records" % (sys.argv[2], len(recs)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
