# Store screenshot generator: Rent Ledger

This builds the store set from the app's own captures. No screen is ever drawn
here: each frame is a real PNG from `store/captures` placed inside a frame with a
caption. If a capture is missing, the build stops and names the missing file.

`store/captures` is not a golden directory. The PNGs there are written by
`test/store_shots_test.dart`, which pumps the real app at phone size and writes
what it draws through a `RepaintBoundary`; nothing is compared. Re-run that test
after an app change, then re-run the build: the frames follow the app instead of
going stale.

## Files

| File | What it is |
|------|------------|
| `render.py` | Entry point. Finds the repo, points the Arabic face at the app's own fonts, builds every frame and the two graphics. |
| `set_config.py` | The set: app name and palette, and one line per frame - which capture, how far it is scrolled, where it stops, and the caption in both languages. Edit this to change a frame. |
| `canvas2.py` | The frame itself: gradient, brand line, caption block, phone card, and the two store profiles (Apple 1290x2796, Play 1080x1920). Every number of the layout lives in `PROFILES`. |
| `framelib.py` | Palette maths, the SVG motif set, and the Arabic font-face block. |

## Run

Needs python3 and `google-chrome` on PATH (`CHROME=/path/to/chrome` to override).

```
cd <repo>
python3 store/screenshots/tools/render.py --out "$PWD/store/screenshots"
python3 store/screenshots/tools/render.py --langs ar --out "$PWD/store/screenshots"
python3 store/screenshots/tools/render.py --profile play --out "$PWD/store/screenshots"
```

Pass `--out` as an absolute path. Chrome resolves `--screenshot` against its own
working directory, so a relative `--out` writes nothing and the build stops with
"render failed". Afterwards delete the `.html` files the build leaves beside the
frames: `find store/screenshots -name '*.html' -delete`.

## The frames

Each `APPLE` entry in `set_config.py` is:

```
("tab_signature", (400, 400), "English caption", "التعليق العربي", (1980, 1910))
```

- the capture name in `store/captures` (the `_ar` file is picked automatically
  for Arabic)
- where the card starts, in rows of the capture, cropped with PIL before the
  card is built. A tuple is (English, Arabic) when the two lay out differently.
  Each number sits in a blank band, measured on this app, so no glyph is cut
- the two captions
- optional: where the card stops, same units, same tuple rule. Use it when the
  screen's lower half would put a card's heading under the tab bar or repeat rows
  already shown above

Current App Store set (four frames; Play carries the same four at 1080x1920):

| # | Capture | English caption |
|---|---------|-----------------|
| 01 | tab_signature | Five units, twelve months, one page |
| 02 | tab_records | Every payment, written down the day it lands |
| 03 | tab_library | The whole tenancy, one step at a time |
| 04 | tab_settings | Your ledger leaves as a file you own |

`graphics/<lang>/feature.png` is the 1024x500 feature graphic, built from the
home capture into its own slot. It is the only file that slot holds: the schema
in `roidnet-workflows/checks/store-tree-schema.md` keeps the search graphic out
of the store set, and the frames are what the search results show.

## Rules the set follows

- One language per image; a frame never mixes Arabic and English. The settings
  frame's language picker is the one place a second script appears, because each
  language is named in its own script there.
- A caption states the app's promise and does not repeat a phrase printed on the
  card below it.
- Numbers on a card are the app's own seeded records, never invented.
- The card is exactly as tall as the capture it shows (`phone_h` is computed from
  the image), so the app's tab bar ends the card and no strip of blank paper is
  left under it.
- Captures are shot at 390x740 logical, one screenful. At 390x966 the pages
  ended in blank paper above the tab bar and every card carried the gap.

## Why a capture is one screenful

Captures are shot at 390x740 logical, which is a real phone screen and nothing
more. The first pass used 390x966 to give the lists room above the floating
button, and every page ended in blank paper between its last row and the tab
bar; the card then shipped that paper as part of the screen. One screenful
means the bottom of the capture is the tab bar, which is where a phone screen
actually ends.

## Why the card is as tall as the capture

`phone_h` is computed from the cropped capture's own height instead of being
left to the canvas floor. Left to the floor, a capture shorter than the floor
sits at the top of a taller card and the extra height is blank paper under the
app's tab bar. Matching the card to the capture means the card ends exactly
where the screen does, in both languages and in both store profiles.

## Why home is not a frame

The home screen prints its own name as the page title, its tagline twice (kicker
and hero art), and its "Recent" block repeats the three rows "Coming up" has just
shown: `lib/ui/home_page.dart:26` takes `records.take(3)` from `sortedRecords`,
which sorts by due date descending (`lib/data/store.dart:233`), so the three
farthest-future records are both the next rents and the "recent" ones. A frame of
that screen shows the same three rows twice. It is used for search and feature,
where the phone is 224 px wide and the repetition does not read, and it is not
shipped as a full frame.

## Capturing: one test, two languages

`test/store_shots_test.dart` writes every capture in a single `testWidgets`: it
boots the app in English, shoots its six screens, then boots it again in Arabic
and shoots the same six. Keep it that way. Split into two tests, the second one
hangs: the prefs instance the first test completed never resolves again in the
same process, so the run sits until its timeout and writes nothing for the second
language. One test, two boots, twelve captures, three seconds.

Two things that waste a run:

- `_shoot` skips a PNG that already exists. Delete `store/captures/*.png` before
  a re-shoot, or the old frames stay and the new build ships them.
- A first run in a freshly fetched repo can stop at "loading" while it compiles
  the test's frontend. Run the same command again before treating it as a failure;
  after `flutter pub get --offline`, the second run takes about six seconds.

Records are seeded through the same prefs keys the app reads (`records`, `tasks`,
`example_active`, `example_seeded`, `intro_seen`, `language`), so every screen
opens on filled data and the checklist progress bars show a landlord mid-tenancy
instead of 0 of 12.
