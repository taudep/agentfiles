#!/usr/bin/env python3
"""Art Deco cover kit for taude.xyz HN posts.

Import it from a per-post cover script, draw one motif, then save():

    import sys; sys.path.insert(0, "<skill dir>/scripts")
    from deco import *
    s = rays(CX, 640, 31, DEEP, NAVY) + hairline()
    s += rect(CX - 100, 300, 200, 330, TEAL)      # ... the motif
    save("out/my-slug-cover", s)                  # writes .svg and a 2400x1260 .png

Canvas is 1200x630 (the Open Graph size), rendered at 2x with headless Chrome.
Worked examples: ../reference/covers/examples.py
"""
import math, pathlib, subprocess, tempfile

DEEP, NAVY, MID = "#061827", "#09243A", "#0E3650"
CREAM, ORANGE, AMBER = "#F8F1DE", "#F04B16", "#F5A900"
TEAL, TEAL_DARK, SAND = "#12A5A4", "#0C8584", "#EAD9B0"
W, H, CX = 1200, 630, 600
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"


def poly(pts, fill="none", extra=""):
    return f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x, y in pts)}" fill="{fill}" {extra}/>'


def rect(x, y, w, h, fill="none", extra=""):
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{fill}" {extra}/>'


def line(x1, y1, x2, y2, c, w=2):
    return f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{c}" stroke-width="{w}"/>'


def circle(cx, cy, r, fill="none", extra=""):
    return f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="{fill}" {extra}/>'


def pt(cx, cy, r, deg):
    """Point at radius r and angle deg (0 = right, 90 = up)."""
    a = math.radians(deg)
    return cx + r * math.cos(a), cy - r * math.sin(a)


def wedge(cx, cy, r0, r1, a0, a1, fill, extra=""):
    """Annular sector between radii r0..r1 and angles a0..a1 (degrees, counter-clockwise)."""
    x1, y1 = pt(cx, cy, r1, a0); x2, y2 = pt(cx, cy, r1, a1)
    x3, y3 = pt(cx, cy, r0, a1); x4, y4 = pt(cx, cy, r0, a0)
    return (f'<path d="M{x1:.1f} {y1:.1f}A{r1} {r1} 0 0 0 {x2:.1f} {y2:.1f}'
            f'L{x3:.1f} {y3:.1f}A{r0} {r0} 0 0 1 {x4:.1f} {y4:.1f}Z" fill="{fill}" {extra}/>')


def rays(cx, cy, n, c1, c2, a0=0, a1=180):
    """Sunburst background: n alternating rays from (cx, cy) between angles a0..a1."""
    s = rect(0, 0, W, H, c1); st = (a1 - a0) / n
    for i in range(0, n, 2):
        s += poly([(cx, cy), pt(cx, cy, 1500, a0 + i * st), pt(cx, cy, 1500, a0 + (i + 1) * st)], c2)
    return s


def _ring_pts(i, s):
    return [(i+2*s, i), (W-i-2*s, i), (W-i-2*s, i+s), (W-i-s, i+s), (W-i-s, i+2*s), (W-i, i+2*s),
            (W-i, H-i-2*s), (W-i-s, H-i-2*s), (W-i-s, H-i-s), (W-i-2*s, H-i-s), (W-i-2*s, H-i),
            (i+2*s, H-i), (i+2*s, H-i-s), (i+s, H-i-s), (i+s, H-i-2*s), (i, H-i-2*s), (i, i+2*s),
            (i+s, i+2*s), (i+s, i+s), (i+2*s, i+s)]


def ring(i, s, w):
    """Stepped-corner amber frame inset i px, step size s, stroke width w."""
    return poly(_ring_pts(i, s), "none", f'stroke="{AMBER}" stroke-width="{w}"')


def hairline():
    """Thin inner frame line; add it right after the background."""
    return ring(27, 14, 1.5)


def save(path, body, defs=""):
    """Wrap body in the frame, write <path>.svg, render <path>.png (2400x1260). Returns the PNG path."""
    p = pathlib.Path(path); p.parent.mkdir(parents=True, exist_ok=True)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">'
           f'<defs><clipPath id="f">{poly(_ring_pts(16, 14), "#fff")}</clipPath>{defs}</defs>'
           f'{rect(0, 0, W, H, DEEP)}<g clip-path="url(#f)">{body}</g>{ring(16, 14, 4)}</svg>')
    p.with_suffix(".svg").write_text(svg)
    return render(p.with_suffix(".svg"))


def render(svg_path):
    svg_path = pathlib.Path(svg_path).resolve(); png = svg_path.with_suffix(".png")
    with tempfile.TemporaryDirectory() as tmp:
        html = pathlib.Path(tmp, "c.html")
        html.write_text("<!doctype html><style>*{margin:0}svg{display:block}</style>" + svg_path.read_text())
        subprocess.run([CHROME, "--headless", "--disable-gpu", f"--user-data-dir={tmp}/chrome",
                        "--hide-scrollbars", "--force-device-scale-factor=2", f"--window-size={W},{H}",
                        f"--screenshot={png}", html.as_uri()],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return png


__all__ = [n for n in dir() if not n.startswith("_") and n not in ("math", "pathlib", "subprocess", "tempfile")]
