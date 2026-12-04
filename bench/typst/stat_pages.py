import os, sys, json
sys.path.insert(0, os.getcwd())
import compare as C
t = C.summarize("typst", C.load(os.path.join(C.TYPST, "t-typst-nowidow-glyphs.json")))
for key in ["a-jlreq-lualatex", "d-ltjtarticle-lualatex", "e-tarticle-platex", "f-utarticle-uplatex"]:
    lb = C.summarize(key, C.load(os.path.join(C.LATEX, key + "-glyphs.json")))
    for pages in [(1, 2), (3,)]:
        mx = my = sx = sy = 0.0
        n = 0
        for k in sorted(set(t["lines"]) & set(lb["lines"])):
            if k[0] not in pages:
                continue
            a_, b_ = t["lines"][k], lb["lines"][k]
            if C.content(a_) != C.content(b_):
                continue
            for a, b in zip([r for r in a_ if r["char"] not in C.SPACES],
                            [r for r in b_ if r["char"] not in C.SPACES]):
                ch = C.norm(a["char"])
                if C.is_rotated(ch):
                    continue
                dx = abs(a["origin"][0] - b["origin"][0]); dy = abs(a["origin"][1] - b["origin"][1])
                mx = max(mx, dx); my = max(my, dy); sx += dx; sy += dy; n += 1
        if n:
            print("%-24s pages %s: n=%4d max|dx|=%.4f max|dy|=%.4f mean|dx|=%.5f mean|dy|=%.5f" % (
                key, pages, n, mx, my, sx / n, sy / n))