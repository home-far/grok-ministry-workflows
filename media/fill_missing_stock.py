#!/usr/bin/env python3
"""Fill the scenes that stock footage could not cover with a Grok image (16:9).

Used for a series of 1-minute book-insight videos. For each scene the pipeline first
searches stock video APIs; a scene with no usable candidate (or one marked "g" by the
editor) gets a Grok image instead, and the timeline builder adds a slow 4% zoom.
We tried Grok's reference_to_video too, but its 5 s / 736x400 clips smeared when
stretched over a long narration line, so stills won.

    python3 fill_missing_stock.py <episode_dir> [...]

<episode_dir>/work/stock_cands.json   {scene: {"cands": [...], "grok": "<English prompt>"}}
<episode_dir>/work/stock_pick.json    {scene: "g" | "x" | <chosen id>}   (optional)
Output: <episode_dir>/source/grok_<scene>.jpg  (skipped if it already exists)
"""
import glob, json, os, shutil, subprocess, sys, tempfile
from pathlib import Path

GROK = os.environ.get("GROK_BIN", "grok")
SESS = Path.home() / ".grok/sessions"

for ep in map(Path, sys.argv[1:]):
    cands = json.loads((ep / "work/stock_cands.json").read_text())
    pf = ep / "work/stock_pick.json"
    picks = json.loads(pf.read_text()) if pf.exists() else {}
    todo = [k for k, v in cands.items()
            if not k.startswith("_") and (picks.get(k) == "g" or (not v["cands"] and picks.get(k) != "x"))]
    (ep / "source").mkdir(exist_ok=True)
    for k in todo:
        dst = ep / f"source/grok_{k}.jpg"
        if dst.exists():
            continue
        prompt = cands[k]["grok"].replace("five-second", "").replace("5-second", "")
        cwd = tempfile.mkdtemp(prefix=f"grok_{k}_")
        q = ("Do not ask questions. Create exactly one photorealistic 16:9 landscape image with image_gen, "
             "cinematic lighting, no text, no logos, no watermark, faces small or from behind. "
             "Reply only 'done'. Prompt: " + prompt)
        subprocess.run([GROK, "-m", "grok-4.7", "--tools", "image_gen", "--allow", "image_gen",
                        "--disable-web-search", "--max-turns", "3", "--cwd", cwd, "--output-format", "json", "-p", q],
                       stdin=subprocess.DEVNULL, capture_output=True, timeout=600)
        # Sessions are stored under the URL-encoded working directory; on macOS the temp dir
        # may resolve to /private/var/..., so try both.
        enc = cwd.replace("/", "%2F")
        imgs = sorted(glob.glob(str(SESS / enc / "*/images/*.jpg")) +
                      glob.glob(str(SESS / ("%2Fprivate" + enc) / "*/images/*.jpg")))
        if imgs:
            shutil.copy(imgs[-1], dst); os.chmod(dst, 0o644); print(ep.name, k, "->", dst.name)
        else:
            print(ep.name, k, "no image")
