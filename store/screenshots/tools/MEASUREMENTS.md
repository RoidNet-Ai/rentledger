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
