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
"""

APP = {
    "name_en": "Rent Ledger: Landlord Records",
    "name_ar": "دفتر الإيجار: سجلات المالك",
    "palette": dict(primary="#0E5A4A", paper="#F7F4EC", accent="#B8862F", ink="#1B1A17"),
    "motif": "ledger",
    # Captures live here, not in test/goldens: they are store art, not
    # regression goldens.
    "captures_dir": "store/captures",
    "captures_commit": None,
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
    # Cut in the paper above the fourth chapter card, which otherwise starts at
    # the card's bottom edge with its title half under the nav bar. Arabic's
    # band sits higher: its cards wrap to more lines.
    ("tab_library",   (0, 0), "The whole tenancy, one step at a time",
                              "الإيجار كله، خطوة بخطوة", (1988, 1782)),
    # Not a filler tab: this is the export and backup card, the reason a landlord
    # can take the ledger somewhere else.
    # Bottom cut in the blank band above the unlock card: left whole, the page
    # runs that card's heading under the tab bar and the frame ships a clipped
    # heading. The export and backup card is the story here and it stays whole.
    # The Play canvas is shorter, so it stops earlier on the same screen: there
    # the card edge lands mid-button and ships half of "Save a backup". Its own
    # cut ends each language in the blank band above that button instead.
    ("tab_settings",  (0, 0), "Your ledger leaves as a file you own",
                              "دفترك يخرج ملفاً تملكه",
                              {"apple": (1930, 1760), "play": (1530, 1560)}),
]

PLAY = APPLE[:5]

SEARCH = {
    "capture": "home",
    "claim_en": "The rent roll, the money and the paperwork in one place",
    "claim_ar": "سجل الإيجار والمال والأوراق في مكان واحد",
    "phone_top": 1080,
    "headline_size": 124,
}

FEATURE = {
    "capture": "home",
    "promise_en": "Rent, deposits, repairs and what the year made, in one ledger",
    "promise_ar": "الإيجار والتأمينات والإصلاحات ونتيجة السنة في دفتر واحد",
}
