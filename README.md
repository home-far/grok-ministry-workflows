# grok-ministry-workflows

Scripts I used to put Grok to work in a Korean church's youth and young-adult ministry, from September to November 2026. I'm a pastor who builds his own tools with AI coding agents. These are working scripts taken from that setup, cleaned of local paths and personal data. They are not a packaged product.

Live projects from the same practice (web apps, worship tools, guides): https://hs123.dothome.co.kr

## What Grok did

### 1. A seat on a multi-model review council (`council/`)

Before an outreach event, an equipment purchase or a new production workflow, I sent the same briefing to several models at once and judged their answers myself. `run_round.sh` runs one round: every seat gets the briefing, the summaries of earlier rounds, a role from `roles.md` and the task, all in parallel, with a watchdog and one retry for an empty answer.

Grok (`grok-4.7` through the CLI) usually took the red-team seat that looks from the outside:

- the non-church middle-schooler who comes because a friend asked (outreach events)
- the busy youth pastor who has to maintain all this (tool and workflow reviews)
- the teenage audience hearing a stock-music track or a cheap synth sound (music)
- live-stream stability first, before anyone buys more cameras (broadcast room)
- what people on X actually save and share, or call out as "obviously AI" (slide design, writing style); these councils allowed web search

Record in my working folders: **42 Grok answers across 15 councils, 2026-09-08 to 2026-11-20.** `roles.example.md` shows the shape of the role file. The real ones named volunteers, so they are not published.

### 2. Images and short video clips for ministry media (`media/`)

- `grok_media.sh`: source art for weekly youth announcement shorts. It makes a new illustration (`img`), recomposes a vertical image into 16:9 for the projector version (`wide` via `image_edit`), or animates a still into a 6–10 s 720p clip (`video` via `image_to_video`). Final Cut Pro timelines are then built from these, with all text added as editable titles.
- `fill_missing_stock.py`: a series of 1-minute book-insight videos used stock footage first; any scene with no usable stock got a Grok image instead.
- `logo_symbol.sh` + `logo_specs.py`: logo-mark candidates for six church departments, two takes each, compared side by side with GPT images from the same brief.

Things I learned the hard way are left in the comments. For example, `image_to_video` falls back to 480p/6 s unless you say otherwise, clips arrive with an audio track, and generated media has to be fished out of `~/.grok/sessions/<sessionId>/` by session id.

## Requirements

- Grok CLI on `PATH` (or set `GROK_BIN`), logged in
- zsh, Python 3, Pillow (for resizing in `grok_media.sh`)
- The council also calls `codex` and `agy` (Antigravity); drop those seats if you don't have them: `./run_round.sh 1 grok`

## Status

I paused paid Grok use on 2026-11-23 for budget reasons, and the scripts are archived as they last ran. Original prompts were in Korean and are translated here.

## License

MIT
