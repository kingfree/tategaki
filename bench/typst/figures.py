#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""figures.py — 生成对标报告用的对比图。"""
import os
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.dirname(os.path.dirname(HERE))   # 仓库根
TYPST = HERE
LATEX = os.path.join(BASE, "bench", "latex", "out")
OUT = os.path.join(BASE, "bench", "figs")
os.makedirs(OUT, exist_ok=True)
PPI = 200.0
K = PPI / 72.0


def label(img, text):
    d = ImageDraw.Draw(img)
    w = d.textlength(text)
    d.rectangle([0, 0, w + 12, 22], fill=(255, 255, 255))
    d.text((6, 5), text, fill=(0, 0, 0))
    return img


def page_side_by_side(page, out, scale=0.5):
    items = [
        ("typst fork", os.path.join(TYPST, f"bench-neko-nowidow-{page}.png")),
        ("jlreq + LuaLaTeX", os.path.join(LATEX, f"a-jlreq-lualatex-p{page}.png")),
        ("ltjtarticle + LuaLaTeX", os.path.join(LATEX, f"d-ltjtarticle-lualatex-p{page}.png")),
    ]
    ims = []
    for name, path in items:
        im = Image.open(path).convert("RGB")
        im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
        im = label(im, name)
        ims.append(im)
    w = sum(i.width for i in ims) + 20 * (len(ims) - 1)
    h = max(i.height for i in ims)
    canvas = Image.new("RGB", (w, h), (230, 230, 230))
    x = 0
    for im in ims:
        canvas.paste(im, (x, 0))
        x += im.width + 20
    canvas.save(out)
    print("wrote", out, canvas.size)


def line_zoom(page, line_index, out, scale=2.0, pad=4.0):
    """裁出第 page 页第 line_index 行（0 起）的字面框列，三张并排。"""
    x_right = 362.764 - 17.0 * line_index
    x0 = (x_right - 10 - pad) * K
    x1 = (x_right + pad) * K
    y0 = (75 - pad) * K
    y1 = (515 + pad) * K
    items = [
        ("typst fork", os.path.join(TYPST, f"bench-neko-nowidow-{page}.png")),
        ("jlreq + LuaLaTeX", os.path.join(LATEX, f"a-jlreq-lualatex-p{page}.png")),
        ("ltjtarticle + LuaLaTeX", os.path.join(LATEX, f"d-ltjtarticle-lualatex-p{page}.png")),
    ]
    ims = []
    for name, path in items:
        im = Image.open(path).convert("RGB")
        c = im.crop((int(x0), int(y0), int(x1), int(y1)))
        c = c.resize((int(c.width * scale), int(c.height * scale)), Image.LANCZOS)
        c = label(c, name)
        ims.append(c)
    w = sum(i.width for i in ims) + 24 * (len(ims) - 1)
    h = max(i.height for i in ims)
    canvas = Image.new("RGB", (w, h), (230, 230, 230))
    x = 0
    for im in ims:
        canvas.paste(im, (x, 0))
        x += im.width + 24
    canvas.save(out)
    print("wrote", out, canvas.size)


if __name__ == "__main__":
    page_side_by_side(1, os.path.join(OUT, "bench-p1-side-by-side.png"))
    page_side_by_side(3, os.path.join(OUT, "bench-p3-side-by-side.png"))
    line_zoom(2, 7, os.path.join(OUT, "bench-p2-line7-zoom.png"))
    line_zoom(2, 4, os.path.join(OUT, "bench-p2-line4-zoom.png"))
