# incoming/

Skills from outside this repo that haven't been vetted yet. **Nothing here is installed.** `install.sh` and `install-skill` only look at `skills/`, so these never reach `~/.claude/skills/`.

To use one, ask Claude to read its `SKILL.md` and follow it for that task, or point the taude Handbook's "Incoming skills" page at it. Once a skill has been checked and used for real, move it to `skills/` in its own PR.

## postzen-*

Five social-media skills that publish through [PostZen](https://www.postzen.dev/)'s MCP server (`https://mcp.postzen.dev/mcp`). They come from an install prompt published at jesseeisenbart.com. Changes from the original: every skill name has a `postzen-` prefix (so `/post` is now `/postzen-post`, and the cross-references match), and the affiliate tracking tags on the PostZen links are gone.

| Skill | What it does | Needs |
|---|---|---|
| [postzen-post](postzen-post/SKILL.md) | Uploads a finished video and schedules it to Instagram, TikTok, YouTube, etc., confirming the time first | PostZen MCP + connected accounts |
| [postzen-analyze-competitors](postzen-analyze-competitors/SKILL.md) | Scores competitors' recent posts against each account's median views, finds patterns, plans the next 7 videos | web search; real view counts (Apify, public pages or pasted) |
| [postzen-edit](postzen-edit/SKILL.md) | Edits raw talking-head footage into a vertical video in a learned style (ffmpeg, Remotion, faster-whisper) | terminal, Node 20+, ffmpeg, 3 reference videos |
| [postzen-trial-reels](postzen-trial-reels/SKILL.md) | Schedules 5 Instagram trial reels with different hooks, then picks the winner from the numbers | PostZen MCP, IG Business/Creator, 1,000+ followers |
| [postzen-comment-to-dm](postzen-comment-to-dm/SKILL.md) | Builds or checks Instagram/Facebook comment-keyword → DM automations | PostZen MCP, IG Business/Creator or FB Page |

### Before vetting them

- `postzen-post`, `postzen-trial-reels` and `postzen-comment-to-dm` act on real accounts: they schedule public posts and create DM automations that are live as soon as they're created. Each one asks for a yes first, but check that it still does.
- `postzen-edit` installs tools on first run (`brew install ffmpeg`, `npx create-video`, `npx skills add remotion-dev/skills -g`, `pip install faster-whisper`). It overlaps with [making-explainer-videos](../skills/making-explainer-videos/SKILL.md).
- `postzen-analyze-competitors` can run paid Apify scrapes. It says it will state the cost and wait for a yes first.
- PostZen itself isn't connected (`claude mcp add ... postzen` hasn't been run).
