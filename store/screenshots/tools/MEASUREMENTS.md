# The frame template, measured off the shipped frames

Every number here was read off the committed frames in `store/screenshots/app-store/en/`,
not chosen. The drawer reproduces these, and a render is only accepted when the
frame it produces stands next to its shipped counterpart and the difference is
explained.

Canvas: **1320 x 2868** (Apple). Play set: 1080 x 1920. iPad: 2064 x 2752.

## Ground

A vertical gradient with a slight horizontal shift, sampled at the corners of
frame 01:

| corner | colour |
| --- | --- |
| top left | `#203850` |
| top right | `#12304B` |
| bottom left | `#07182A` |
| bottom right | `#07182A` |

A hairline grid sits on the ground at 8% of the width and 16% of the height,
white at about 7% alpha, the same grid the app's own `SkylineArt` paints.

## Headline

- Cap band: y **381** to **447** on a one-line headline (frame 03), 381 to 438
  on frame 01's shorter line. Top of the band is fixed at 381.
- Weight: the app's extra-bold; colour `#FFFFFF`; one run per frame is the
  accent colour.
- A brass rule sits under the headline: y **603** to **612**, centred.

## The card

The screen sits on a paper card, `#FBF7EE`, rounded, with a soft shadow. Its
bounds differ per frame because the bleed differs:

| frame | card x0..x1 | card y0 | width |
| --- | --- | --- | --- |
| 01 home | 226..1092 | 523 | 867 |
| 03 units | 247..1072 | 613 | 826 |
| 08 behind | 247..1072 | 613 | 826 |

So the default card is **826 wide at x=247, top 613**; a frame that wants a
larger screen takes a wider card and starts higher (frame 01: 867 wide, top
523). The card is cut by the frame's bottom edge, not drawn to a bottom.

## Skyline

The artwork strip starts at y **2064** in every frame and runs to the bottom,
full width, drawn behind the card. It is the app's own `_SkylinePainter`
(`lib/ui/artwork.dart`): gradient ground, ledger grid, five buildings with a
brass roofline and windows.

## What this means for the drawer

The template is not the shared sheet renderer's: that one puts a dark bezel
around the screen and draws two corner glows, and these frames have a paper card
with no bezel and a skyline instead. So the drawer is written for this app, in
the app's own test suite, so the skyline and the fonts are the app's own code
rather than a second copy in Python that can drift from it.

## What the first renders found

- **The shipped frames were cut from a 480pt-wide capture**, not a phone-width
  one: at 1170 and at 1290 the home panel's stats row wraps "Remaining this
  month" onto two lines and the panel comes out 1.58:1, where the shipped
  panel is 1.69:1. At 1440x3120 the panel is 1.684:1 and, drawn at the card's
  width, it lands on the shipped pixels: shipped panel x 255..994, y 713..1150;
  drawn x 255..988, y 713..1150. So the harness shoots `captures_1290` at
  1440x3120 and the drawer composes from that set.
- **The card's bottom edge is y 2374**, not the frame's bottom: the capture is
  cut there and the skyline shows below it.

## The card, per frame and per language

The shipped set is not one card repeated. Measured off each shipped frame at
y 1200, the paper edge inside the rounded corner, converted back to the corner's
true edge:

| frame | en x / w / top / bottom | ar x / w / top / bottom |
|---|---|---|
| 01 | 216 / 886 / 537 / 2393 | 222 / 874 / 563 / 2393 |
| 02 | 192 / 934 / 627 / 2397 | 180 / 959 / 579 / 2398 |
| 03 | 237 / 845 / 627 / 2394 | 222 / 874 / 563 / 2393 |
| 04 | 157 / 1005 / 627 / 2400 | 163 / 992 / 652 / 2401 |
| 05 | 216 / 886 / 537 / 2393 | 229 / 860 / 594 / 2393 |
| 06 | 237 / 845 / 627 / 2394 | 219 / 881 / 549 / 2394 |
| 07 | 237 / 845 / 627 / 2394 | 219 / 881 / 549 / 2394 |
| 08 | 237 / 845 / 627 / 2394 | 222 / 874 / 563 / 2393 |
| 09 | 174 / 970 / 627 / 2399 | 157 / 1004 / 563 / 2400 |
| 10 | 219 / 881 / 549 / 2394 | 226 / 867 / 579 / 2394 |

## The skyline

Six buildings, each 181-182px wide, 25px apart, first at x 56, standing on a
brass line at y 2834 (3px, #C5A880). Rooflines, measured: 2649, 2567, 2618,
2516, 2637, 2586 for buildings 1-6. Bodies use the app's palette (#1E3A5F,
#0F766E, #334155, #14532D, #155E75, #1E3A5F); bright panes are #F5E6C8 at
0.92, dim panes white at 0.22. Panes are 27x32 in three columns 25, 77 and 130
from the building's left edge.

The app's `SkylineArt` widget draws five buildings inside a rounded gradient
card, so it cannot reproduce this. The shipped frames' own drawing tooling is
in neither this repo nor the musa repo; these measured numbers are the art's
only source.
