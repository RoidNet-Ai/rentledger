# -*- coding: utf-8 -*-
"""The Rent Ledger store set, frame by frame.

Every frame is a real capture from store/captures, rendered by the app's own
widget tests (test/store_shots_test.dart). Nothing here draws an app screen: if
a capture is missing the frame cannot be built, which is the point.

`offset` moves the capture up inside the card, in logical pixels, and the
optional fifth value cuts the bottom off the same way. A tuple is (en, ar) when
the two languages lay out differently. Both numbers are rows in the capture
itself, measured on this app: a config copied from another app crops the wrong
band.

The repeated numbers, one line each, so no reader has to reverse-engineer them:

  69 records  the seed's payment count: 39 rent rows, 3 deposits and 3 repairs
              typed for the three original units, plus 24 generated for the two
              extra units at one rent row a month. The badge under the app name
              and the total card count the same 69 rows.
  $83,430     the sum of those 69 rows, and nothing else.
  $72,000     the 2026 rent roll: five units at their monthly rents, twelve
              months, which is the grid on the first frame.
"""

APP = {
    "name_en": "Rent Ledger: Landlord Records",
    "name_ar": "دفتر الإيجار: سجلات المالك",
    "palette": dict(primary="#0E5A4A", paper="#F7F4EC", accent="#B8862F", ink="#1B1A17"),
    "motif": "ledger",
    # Captures live here, not in test/goldens: they are store art, not
    # regression goldens.
    "captures_dir": "store/captures",
    # Play is its own capture pass at 1080x1920, so its frames show the
    # layout the app draws on a 9:16 phone instead of an Apple capture
    # squeezed into that window.
    "captures_dir_play": "store/captures_play",
    "captures_commit": "580ff4f",
}

# capture, offset, caption en, caption ar
APPLE = [
    # The kicker at the top of this screen is the app name in small caps, and it
    # truncates at phone width ("RENT LEDGER: LANDLORD…"). The card starts at the
    # year stepper instead, which leaves the year total and the twelve-month grid
    # with nothing cut and no second printing of the app name. No bottom cut: the
    # page ends at the add button and the tab bar, and cutting above them leaves
    # more blank paper in the card than the screen has.
    ("tab_signature", (400, 400), "Five units, twelve months, one page",
                                 "خمس وحدات واثنا عشر شهراً في صفحة واحدة"),
    # Cut in the white between the third and the fourth row of the list, not
    # lower: this app draws the list under its own nav bar and also clips the
    # last row inside the card, so every band below this one ships half a date
    # line. The cut is the inter-row gap measured on each language's own
    # capture (en 1598-1665, ar 1584-1674). This frame therefore ends inside the
    # list card rather than in paper: the list card runs to the nav bar and there
    # is no paper gap under it to end in. Named exception, this frame only.
    # The Play canvas is shorter, so the same crop pushes the card past its
    # bottom edge and the edge slices the last row's date line. Its own cut sits
    # two rows higher, still inside the inter-row gap, and the card then ends
    # with a strip of paper under it.
    ("tab_records",   (0, 0), "Every payment, written down the day it lands",
                              "كل دفعة مسجّلة في يومها",
                              {"apple": (1632, 1630), "play": (1625, 1625)}),
    # Cut in the paper between the third and the fourth chapter card. Measured on
    # each language's own capture: the page-paper band between those two cards is
    # en 1887-1928 and ar 1680-1721, and the cut sits inside it. The number this
    # replaces, 1988/1782, was sixty to eighty rows lower and landed inside the
    # fourth card, so the frame shipped its blank top edge sliced by the card's
    # own bottom. Arabic's band sits higher: its cards wrap to more lines.
    ("tab_library",   (0, 0), "The whole tenancy, one step at a time",
                              "الإيجار كله، خطوة بخطوة", (1907, 1700)),
    # Not a filler tab: this is the export and backup card, the reason a landlord
    # can take the ledger somewhere else.
    # Bottom cut in the paper between the Your-data card and the unlock card:
    # measured on each language's capture at en 1842-1883 and ar 1674-1715, and
    # the cut sits inside it. The number this replaces, 1930/1760, landed inside
    # the unlock card and shipped its blank top sliced. Left whole, the page runs
    # that card's heading under the tab bar instead. The export and backup card is
    # the story here and it stays whole.
    # The play values written here are not read: the play profile walks PLAY
    # below, which carries its own settings line. Only the "apple" key is used.
    ("tab_settings",  (0, 0), "Your ledger leaves as a file you own",
                              "دفترك يخرج ملفاً تملكه",
                              {"apple": (1862, 1694), "play": (1530, 1560)}),
]

# Play has a shorter canvas, and on this app the play card fills it: the frame's
# last row is the crop's last row, so a bottom that works at Apple's height (where
# the card simply ends and paper follows) can land in the middle of a row here.
# These two carry their own play cut, measured in the page-paper gaps of each
# language's capture at abcbfcf (library en 1890-1925 / ar 1683-1718, settings
# en 1845-1880 / ar 1677-1712).
PLAY = APPLE[:2] + [
    ("tab_library",  (0, 0), "The whole tenancy, one step at a time",
                             "الإيجار كله، خطوة بخطوة", {"apple": (1907, 1700), "play": (1400, 1265)}),
    ("tab_settings", (0, 0), "Your ledger leaves as a file you own",
                             "دفترك يخرج ملفاً تملكه", {"apple": (1862, 1694), "play": (1862, 1694)}),
] + APPLE[4:5]

FEATURE = {
    "capture": "home",
    # The break is deliberate: without it the block wraps to three lines and the
    # third one is the word "ledger" alone. Broken here, the two lines end on the
    # two halves of the promise.
    "promise_en": "Rent, deposits, repairs\nand what the year made,\nin one ledger",
    "promise_ar": "الإيجار والتأمينات والإصلاحات ونتيجة السنة في دفتر واحد",
}

# Notes on the play cuts, measured at abcbfcf.
#   play records   ends at the card's own bottom edge in both languages; the list
#                  card runs to the nav bar, so there is no paper gap to end in.
#                  Named exception, this frame only.
#   play library   en 1400 / ar 1265, both in a page-paper gap. 1907/1700 looked
#                  right on paper but the play canvas clipped them: the card is
#                  laid out inside a fixed 1080x1920 page, so a crop taller than
#                  the space left under the card top is cut by the page edge, not
#                  by the crop, and the last row ships sliced.
#   play settings  en 1862 / ar 1694. Both keep the Your-data card's export and
#                  backup buttons whole and end inside that card, with the play
#                  page edge slicing its bottom padding. The number this replaces
#                  for Arabic, 960, stopped above the Your-data card entirely: the
#                  frame showed language and currency under a caption promising
#                  the ledger leaves as a file. Checked on both rendered frames.
