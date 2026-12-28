---
name: hacker-news-thread-summary
description: Use when the user wants a taude.xyz blog post written from a Hacker News comment thread — e.g. "summarize this HN thread", "write a post about this HN discussion", "/hacker-news-thread-summary <url>". Triggers on a news.ycombinator.com/item link paired with a request to write it up, or the request alone with no link yet given.
---

# Hacker News Thread Summary

Turns a Hacker News comments thread into a taude.xyz post: the thread's
best-evidenced finding, not a chronological list of comments.

## Steps

1. **Get the link.** If not given, ask for it before doing anything else —
   don't guess or search for "the" relevant thread.
2. **Fetch the whole thread from Algolia.** `curl`
   `https://hn.algolia.com/api/v1/items/<id>` to a scratch file: one request
   returns the full nested comment tree as JSON. Flatten it to indented text
   that keeps each comment's id, author and depth, then compare the comment
   count with `descendants` from
   `https://hacker-news.firebaseio.com/v0/item/<id>.json` and mention any gap
   in the report. Read the flattened file directly, in chunks if it is long;
   this step is done when every comment has been read. If Algolia fails or
   is badly short, walk the `kids` ids through that same Firebase API.
   `WebFetch` returns a summary of a page, so keep it for articles the
   thread links to.
3. **Find the real finding.** Don't aggregate comments as a listicle.
   Identify the thread's actual payoff — the fact that reframes the
   headline claim, the debate's real resolution, or the practical technique
   that emerged from it.
4. **Draft the post**, modeled on this structure (see
   `reference/example-skip-ollama.md` for a full worked example):
   - **Title**: a concrete claim or action, not "HN discusses X". Never
     phrase it as antithesis — any title that pairs an affirmative claim
     with its explicit negation, in *any* wording ("Stop X, Start Y",
     "It's not X, it's Y", "X, Not Y", "X Instead of Y") — state the claim
     directly instead (e.g. "Pick a Model That Works and Stop There", not
     "Stop Optimising Your Model Choice, Start Satisficing"; "Bend's
     Author Knew Formal Verification All Along", not "Bend's Linked Lists
     Are a Tradeoff, Not a Blind Spot"). If a draft title contains "not,"
     "instead of," or "rather than" contrasting two claims, that's the
     pattern — rewrite without it, don't just swap the wording.
   - Attribution line under the title:
     `*Prompted by an HN thread: [<thread title>](<url>)*`
   - **Opening paragraph**: state the subject and claim directly in
     sentence one, active voice. No throat-clearing or meta-commentary
     about the source ("a thread turned into...", "the real lesson is...",
     "what's interesting is...") — say the thing, don't narrate discovering
     it.
   - **Body**: organized by argument structure (case-for/case-against, a
     comparison table, a how-to) — never by comment chronology. Attribute
     specific claims to commenters only where it adds credibility, not on
     every sentence.
   - **Closing**: one paragraph on the upshot — what to actually believe
     or do now.
5. **Edit pass.** **REQUIRED SUB-SKILL:** run the draft through
   `economist-style` before saving — clarity, precision, brevity.
6. **Save to the vault** at
   `~/Library/Mobile Documents/com~apple~CloudDocs/Todd's Obsidian Vault/1 Projects/taude.xyz Blog/ai-drafted/<Title>.md`
   (title used verbatim as the filename), with frontmatter:
   ```yaml
   ---
   title: <Title>
   description: "<one-sentence summary>"
   date: <today, YYYY-MM-DD>
   slug: "<short-keyword-slug>"
   images: ["/images/posts/<slug>-cover.jpg"]
   draft: true
   tags:
     - ai-drafted
   ---

   ![[<slug>-cover.png|<alt text describing the cover>]]

   *Prompted by an HN thread: ...*
   ```
   `description` is a one-sentence summary for search results and link previews, about 120–155 characters, readable on its own. Never start it with "Prompted by…" or "This one's ai-slop…": those openers are what search engines show when it's missing.
   Write real values directly — never leave literal `<% tp.... %>`
   Templater syntax in the file; this note isn't created through Obsidian's
   template flow, so there's nothing to evaluate it.
7. **Make the cover.** Every post gets an Art Deco cover drawn with
   `scripts/deco.py` (palette, stepped amber frame, sunburst rays, 1200×630
   canvas, PNG rendering). Read `reference/covers/examples.py` first: it
   holds the three published covers.
   - **Concept**: one bold motif that carries the post's finding, plus one
     off-note detail that is the joke: the tower with every window lit but
     one (breaks gone from programming), the lift dial stopped at floor 3
     (pick a model and stop), the llama with its lead cut (skip Ollama).
     Geometric, flat, symmetric; no words beyond a numeral or two.
   - **Draw**: write `cover.py` in the session scratchpad that imports
     `deco`, builds the motif, and calls
     `save("<scratch>/<slug>-cover", body)`, which writes the SVG and a
     2400×1260 PNG.
   - **Look**: `Read` the PNG and redraw until the motif reads at a glance
     and nothing collides with the frame.
   - **Place**: copy the PNG to the vault's attachment folder
     `~/Library/Mobile Documents/com~apple~CloudDocs/Todd's Obsidian Vault/4 Archive/download/images/<slug>-cover.png`;
     the note already carries the embed line and `images:` from step 6.
     The publish script turns the embed into
     `/images/posts/<slug>-cover.jpg`, the path `images:` points to, so
     keep `<slug>-cover` lowercase and hyphenated.

   Done when the note shows the cover in Obsidian and `images:` names the
   same `<slug>-cover`.
8. **Report back**: where the file landed, the cover's path, and that it's still `draft:
   true` — the user reviews and flips it to `false`, then runs
   `publish-taude-blog` (or the taude.xyz repo's own publish flow) when
   ready. Don't publish it yourself.

## Common Mistakes

| Mistake | Fix |
|---|---|
| Listing comments in thread order | Organize by argument, not chronology |
| Skipping the economist-style pass | Always run it before saving |
| Abstract or decorative cover with no tie to the finding | Draw the post's claim as one motif plus one joke detail, as in `reference/covers/examples.py` |
| Saving with `draft: false` | Always `draft: true` — publishing is the user's call |
| Guessing the thread when no link given | Ask first |
| Writing to `posts/` or `til/` directly | Always `ai-drafted/` — that's what tags it `ai-drafted` and routes it to `content/posts/` on sync |
| Opening paragraph narrates the source ("a thread turned into...") | State the subject and claim directly in sentence one instead |
| Title/framing uses "Stop X, Start Y" or "It's not X, it's Y" (antithesis) | State the claim directly — this is a well-known LLM writing tic, not a hook |
| Title reads as antithesis in a *different* wording than the two listed examples (e.g. "X, Not Y") | The rule is about the pattern, not the exact phrase — any title contrasting a claim with its explicit negation needs a full rewrite, not a synonym swap |
