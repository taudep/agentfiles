#!/usr/bin/env -S uv run --no-config --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["pypdf>=4"]
# ///
"""
build_sources.py — turn a web article plus Hacker News comments into the video's source PDF.

  npm run sources -- OUT.pdf ARTICLE_URL [COMMENT_ID ...] [--article-pages N] [--thread T.json]

- The article prints as narrow pages (--article-width, default 380 px) so its text stays legible
  once PaperZoom fits a passage to the 9:16 stage. Use --article-pages N to keep only the body:
  pages after it often carry webmentions, likes and comment widgets full of other people's names.
- Each comment's own HN page is fetched. Replies are dropped and every username link is replaced
  by a grey bar *in the HTML* before printing, so no name survives in the PDF text layer (a CSS
  blur would leave it there). The comment prints at 420 px, like a phone.
- Leak check: every name seen in a username link (plus every author in --thread, an HN Algolia
  items JSON) is searched for in the finished PDF's text. Any hit is printed as LEAK? and exits 1.
- Pages: the article first, then one or more pages per comment in the order given. Find them
  afterwards with `npm run inspect -- --find "…"`.

Needs curl and Google Chrome (override the path with $CHROME).
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

CHROME = os.environ.get(
    "CHROME", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
)
UA = "Mozilla/5.0 (Macintosh) AppleWebKit/537.36 Chrome/131 Safari/537.36"
BAR = (
    '<span style="display:inline-block;width:5.5em;height:.85em;vertical-align:middle;'
    'background:#c9c9c9;border-radius:3px"></span>'
)
# Fixed/sticky headers would repeat on every printed page.
KILL_FIXED = (
    "<script>setInterval(()=>document.querySelectorAll('body *').forEach(e=>{"
    "const p=getComputedStyle(e).position;if(p==='fixed'||p==='sticky')e.remove()}),200)</script>"
)


def fetch(url: str) -> str:
    out = subprocess.run(["curl", "-sL", "-A", UA, url], check=True, capture_output=True)
    return out.stdout.decode("utf-8", "ignore")


def inject(html: str, base: str, css: str) -> str:
    head = f'<base href="{base}"><meta name="viewport" content="width=device-width"><style>{css}</style>'
    return re.sub(r"(?i)<head[^>]*>", lambda m: m.group(0) + head, html, count=1)


def print_pdf(html: str, out: str, tmp: str) -> None:
    html = html.replace("</body>", KILL_FIXED + "</body>") if "</body>" in html else html + KILL_FIXED
    src = os.path.join(tmp, os.path.basename(out) + ".html")
    with open(src, "w") as f:
        f.write(html)
    subprocess.run(
        [CHROME, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
         "--virtual-time-budget=8000", f"--print-to-pdf={out}", "file://" + src],
        check=True, capture_output=True,
    )


def thread_authors(path: str) -> set[str]:
    seen: set[str] = set()

    def walk(n: dict) -> None:
        if n.get("author"):
            seen.add(n["author"])
        for c in n.get("children", []):
            walk(c)

    with open(path) as f:
        walk(json.load(f))
    return seen


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out")
    ap.add_argument("article_url")
    ap.add_argument("comment_ids", nargs="*")
    ap.add_argument("--article-pages", type=int, help="keep only the article's first N pages")
    ap.add_argument("--article-width", type=int, default=380, help="article page width in px")
    ap.add_argument("--thread", help="HN Algolia items JSON; its authors join the leak check")
    a = ap.parse_args()

    from pypdf import PdfReader, PdfWriter

    tmp = tempfile.mkdtemp()
    names: set[str] = thread_authors(a.thread) if a.thread else set()
    w = PdfWriter()

    art = fetch(a.article_url)
    art = re.sub(r"(?is)<(nav|footer)[^>]*>.*?</\1>", "", art)
    art = inject(
        art, re.match(r"https?://[^/]+/", a.article_url).group(0),
        f"@page{{size:{a.article_width}px {round(a.article_width * 1.78)}px;margin:14px}}"
        " header,nav,footer,[class*=cookie]{display:none!important}",
    )
    p = os.path.join(tmp, "00-article.pdf")
    print_pdf(art, p, tmp)
    pages = PdfReader(p).pages
    for pg in pages[: a.article_pages or len(pages)]:
        w.add_page(pg)
    print(f"article: {min(len(pages), a.article_pages or len(pages))} of {len(pages)} pages")

    for i, cid in enumerate(a.comment_ids, 1):
        h = fetch(f"https://news.ycombinator.com/item?id={cid}")
        names |= set(re.findall(r'href="user\?id=([^"&]+)"', h))
        cut = h.find('class="comment-tree"')  # drop all replies: truncate at the reply tree
        if cut != -1:
            h = h[: h.rfind("<table", 0, cut)] + "</td></tr></table></center></body></html>"
        h = re.sub(r'(?is)<a[^>]*href="user\?id=[^"]*"[^>]*>.*?</a>', BAR, h)  # every username link
        h = re.sub(r'(?is)<form[^>]*action="comment".*?</form>', "", h)  # reply box
        h = inject(
            h, "https://news.ycombinator.com/",
            "@page{size:420px 760px;margin:10px} #hnmain{width:100%!important;min-width:0!important}"
            " *{max-width:100%!important;box-sizing:border-box} .comment,.commtext,.comhead"
            "{white-space:normal!important;overflow-wrap:anywhere} .commtext{font-size:15px!important}"
            ' td[bgcolor="#ff6600"],.comment-tree,.votelinks{display:none!important}',
        )
        p = os.path.join(tmp, f"{i:02d}-{cid}.pdf")
        print_pdf(h, p, tmp)
        start = len(w.pages) + 1
        for pg in PdfReader(p).pages:
            w.add_page(pg)
        print(f"comment {cid}: page {start}" + (f"-{len(w.pages)}" if len(w.pages) > start else ""))

    w.write(a.out)
    shutil.rmtree(tmp)

    # Leak check: names of 4+ characters, as whole tokens, anywhere in the text layer.
    texts = [pg.extract_text() or "" for pg in PdfReader(a.out).pages]
    leaks = sorted(
        {(n, k + 1) for k, t in enumerate(texts) for n in names
         if len(n) >= 4 and re.search(rf"(?<![\w/.-]){re.escape(n)}(?![\w.-])", t)}
    )
    print(f"wrote {a.out}: {len(texts)} pages, checked {len(names)} usernames")
    for n, pg in leaks:
        print(f"  LEAK? '{n}' on page {pg}")
    if leaks:
        sys.exit(1)
    print("  no usernames found in the text layer")


if __name__ == "__main__":
    main()
