#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""contact-sheet.py -- 把一个目录里的 PNG 拼成一张带文件名标注的拼图（供人一眼检查）。

用法：
    python contact-sheet.py DIR [-o OUT] [--cols 4] [--thumb 420] [--max 0]
                                [--pattern '*.png'] [--exclude '^_'] [--font PATH]
                                [--title TEXT] [--recursive] [--quiet]

约定：
  * 默认只看 DIR 的一层（加 --recursive 才递归），按「自然顺序」排：
    smoke-2.png 排在 smoke-10.png 前面。
  * 默认跳过 `_` 开头的文件（仓库里 `_` 前缀 = 草稿 / 临时产物）；`--exclude ''` 关掉。
  * 每格 = 等比缩略图 + 文件名（太长截断加省略号）+ 原始像素尺寸。
  * 读不出来的图（正在被别的进程写 / 损坏）跳过并记进 skipped，不让整张拼图失败。
  * 结果以一行 JSON 打到 stdout（纯 ASCII）：
        {"out": "...", "images": N, "skipped": [...], "cols": C, "size": [W, H], "truncated": bool}
  * 退出码：0 = 出了拼图；2 = 没有可用的 PNG / 目录不存在；1 = 其它错误。

依赖：Pillow（bundled python 自带）。
"""

import argparse
import json
import math
import os
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

# ── 外观 ────────────────────────────────────────────────────────────────────
PAD = 12            # 格外边距 / 格内边距
LABEL_H = 40        # 标注区高度（文件名 + 像素尺寸两行）
HEADER_H = 44       # 标题区高度
BG = (244, 244, 246)
CELL_BG = (255, 255, 255)
BORDER = (206, 206, 212)
INK = (28, 28, 32)
MUTED = (110, 110, 118)

# 标注里可能出现中日文文件名，优先挑一个带 CJK 字形的系统字体；都没有就用 Pillow 内置字体。
FONT_CANDIDATES = [
    r"C:\Windows\Fonts\msyh.ttc",
    r"C:\Windows\Fonts\msyh.ttf",
    r"C:\Windows\Fonts\simhei.ttf",
    r"C:\Windows\Fonts\simsun.ttc",
    r"C:\Windows\Fonts\msgothic.ttc",
    r"C:\Windows\Fonts\YuGothM.ttc",
    r"C:\Windows\Fonts\meiryo.ttc",
    "/System/Library/Fonts/Hiragino Sans GB.ttc",
    "/Library/Fonts/Arial Unicode.ttf",
    "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
    "/usr/share/fonts/truetype/noto/NotoSansCJK-Regular.ttc",
    "/usr/share/fonts/truetype/wqy/wqy-microhei.ttc",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
]


def natural_key(name):
    """smoke-2.png < smoke-10.png。"""
    return [int(t) if t.isdigit() else t.lower() for t in re.split(r"(\d+)", name)]


def load_font(size, font_path=None):
    if font_path:
        return ImageFont.truetype(font_path, size)
    for cand in FONT_CANDIDATES:
        if os.path.isfile(cand):
            try:
                return ImageFont.truetype(cand, size)
            except OSError:
                continue
    try:
        # Pillow >= 10.1：内置字体也能指定字号
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def fit_text(draw, text, font, max_w):
    """太宽就截断并加省略号（按字符退，不按词）。"""
    if draw.textlength(text, font=font) <= max_w:
        return text
    ell = "\u2026"
    out = text
    while out and draw.textlength(out + ell, font=font) > max_w:
        out = out[:-1]
    return (out + ell) if out else ell


def collect(dirpath, pattern, exclude, recursive):
    if recursive:
        files = [p for p in dirpath.rglob(pattern) if p.is_file()]
    else:
        files = [p for p in dirpath.glob(pattern) if p.is_file()]
    if exclude:
        rx = re.compile(exclude)
        files = [p for p in files if not rx.search(p.name)]
    # 递归时把相对路径当排序键，扁平目录时就是文件名
    return sorted(files, key=lambda p: natural_key(str(p.relative_to(dirpath))))


def build(files, out_path, cols, thumb_w, thumb_h, title, font_path):
    font_name = load_font(15, font_path)
    font_dim = load_font(12, font_path)
    font_title = load_font(17, font_path)

    cell_w = thumb_w + 2 * PAD
    cell_h = thumb_h + LABEL_H + 2 * PAD
    rows = max(1, math.ceil(len(files) / cols))
    width = cols * cell_w + PAD
    height = HEADER_H + rows * cell_h + PAD

    sheet = Image.new("RGB", (width, height), BG)
    draw = ImageDraw.Draw(sheet)
    draw.text((PAD, 12), fit_text(draw, title, font_title, width - 2 * PAD), fill=INK, font=font_title)

    used, skipped = 0, []
    for idx, path in enumerate(files):
        row, col = divmod(idx, cols)
        x0 = PAD + col * cell_w
        y0 = HEADER_H + row * cell_h
        try:
            with Image.open(path) as im:
                im.load()
                src_w, src_h = im.size
                if im.mode in ("RGBA", "LA", "P"):
                    rgba = im.convert("RGBA")
                    flat = Image.new("RGB", rgba.size, CELL_BG)
                    flat.paste(rgba, mask=rgba.split()[-1])
                    im = flat
                else:
                    im = im.convert("RGB")
                im.thumbnail((thumb_w, thumb_h), Image.LANCZOS)
                tw, th = im.size
        except Exception as exc:  # noqa: BLE001 - 任何读图失败都只跳过这一张
            skipped.append({"file": path.name, "error": type(exc).__name__ + ": " + str(exc)[:120]})
            continue

        # 格子底 + 边框
        draw.rectangle(
            [x0 + PAD - 1, y0 + PAD - 1, x0 + PAD + thumb_w, y0 + PAD + thumb_h],
            fill=CELL_BG,
            outline=BORDER,
        )
        sheet.paste(im, (x0 + PAD + (thumb_w - tw) // 2, y0 + PAD + (thumb_h - th) // 2))

        # 标注：文件名 + 原始像素尺寸
        label_y = y0 + PAD + thumb_h + 6
        name = fit_text(draw, path.name, font_name, thumb_w)
        draw.text((x0 + PAD, label_y), name, fill=INK, font=font_name)
        draw.text((x0 + PAD, label_y + 19), "%dx%d px" % (src_w, src_h), fill=MUTED, font=font_dim)
        used += 1

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, format="PNG")
    return used, skipped, (width, height)


def main(argv=None):
    ap = argparse.ArgumentParser(
        description="Tile the PNGs of a directory into one labelled contact sheet.",
        formatter_class=argparse.ArgumentDefaultsHelpFormatter,
    )
    ap.add_argument("dir", help="directory to scan")
    ap.add_argument("-o", "--out", default=None, help="output PNG (default: <dir>-sheet.png in cwd)")
    ap.add_argument("--cols", type=int, default=4, help="columns")
    ap.add_argument("--thumb", type=int, default=420, help="thumbnail box edge in px (width and height)")
    ap.add_argument("--max", type=int, default=0, help="only the first N images (0 = all)")
    ap.add_argument("--pattern", default="*.png", help="glob for image files")
    ap.add_argument("--exclude", default="^_", help="regex on the file name; '' disables")
    ap.add_argument("--font", default=None, help="TTF/OTF/TTC for labels (default: a CJK-capable system font)")
    ap.add_argument("--title", default=None, help="header text (default: dir + image count)")
    ap.add_argument("--recursive", action="store_true", help="also scan sub-directories")
    ap.add_argument("--quiet", action="store_true", help="do not print the JSON result")
    args = ap.parse_args(argv)

    dirpath = Path(args.dir).resolve()
    if not dirpath.is_dir():
        print("contact-sheet: not a directory: " + str(dirpath), file=sys.stderr)
        return 2
    if args.cols < 1:
        print("contact-sheet: --cols must be >= 1", file=sys.stderr)
        return 1

    files = collect(dirpath, args.pattern, args.exclude or None, args.recursive)
    truncated = False
    if args.max and len(files) > args.max:
        files = files[: args.max]
        truncated = True
    if not files:
        print("contact-sheet: no images matching %s in %s" % (args.pattern, dirpath), file=sys.stderr)
        return 2

    out_path = Path(args.out).resolve() if args.out else dirpath.with_name(dirpath.name + "-sheet.png")
    title = args.title or "%s  (%d image%s%s)" % (
        dirpath,
        len(files),
        "" if len(files) == 1 else "s",
        ", first %d only" % args.max if truncated else "",
    )

    try:
        used, skipped, size = build(files, out_path, args.cols, args.thumb, args.thumb, title, args.font)
    except Exception as exc:  # noqa: BLE001
        print("contact-sheet: failed: %s: %s" % (type(exc).__name__, exc), file=sys.stderr)
        return 1

    if used == 0:
        print("contact-sheet: every image failed to load in " + str(dirpath), file=sys.stderr)
        return 2

    result = {
        "out": str(out_path),
        "dir": str(dirpath),
        "images": used,
        "skipped": skipped,
        "cols": args.cols,
        "size": list(size),
        "truncated": truncated,
    }
    if not args.quiet:
        print(json.dumps(result, ensure_ascii=True))
    for item in skipped:
        print("contact-sheet: skipped %s (%s)" % (item["file"], item["error"]), file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
