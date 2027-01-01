#!/usr/bin/env python3
"""One entry per committed frame, in the same order, in both languages.

store/sheet_config.py is the written record of what the frames say. This is the
half of it a script can hold: that the record covers every frame that ships and
names them in the order they are numbered. It cannot read a PNG, so it does not
claim the words match the pixels - that half is the eye check recorded in the
file's own docstring.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
sys.path.insert(0, os.path.join(ROOT, "store"))

from sheet_config import CONFIG, FRAMES  # noqa: E402

SETS = ("app-store", "google-play", "ipad")
bad = []
for lang in ("en", "ar"):
    entries = CONFIG["frames"][lang]
    if len(entries) != len(FRAMES):
        bad.append("%s: %d entries for %d frames" % (lang, len(entries), len(FRAMES)))
    for store in SETS:
        d = os.path.join(ROOT, "store", "screenshots", store, lang)
        if not os.path.isdir(d):
            continue
        pngs = sorted(n for n in os.listdir(d) if n.endswith(".png"))
        # Play takes the first eight of the ten screens; Apple and iPad take all ten.
        want = [f[0] + ".png" for f in (FRAMES if store != "google-play" else FRAMES[:8])]
        if pngs != want:
            bad.append("%s/%s: holds %d frame(s), the config names %d"
                       % (store, lang, len(pngs), len(want)))

if bad:
    for line in bad:
        print("::error::store copy: " + line)
    sys.exit(1)
print("store copy ok: %d frame(s) recorded per language, every set matches"
      % len(FRAMES))
