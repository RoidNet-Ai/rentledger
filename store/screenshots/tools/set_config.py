# -*- coding: utf-8 -*-
"""The Rent Ledger store set: the app, and one line per frame.

Every frame is a real capture from store/captures, written by the app's own
widget test (test/store_shots_test.dart). Nothing here draws an app screen: if a
capture is missing the frame cannot be built, which is the point.

A FRAMES entry is:

    (capture, headline_en, headline_ar[, (top, bottom)])

`top` and `bottom` are rows of the capture itself, and 0 means "the edge". They
are only for a screen whose lower half repeats what is already shown above; the
build refuses a cut that lands inside a line of the app's own text. No entry
carries a cut today: every frame is one whole screen, so nothing is sliced at
either edge.

The headline is the one question the frame answers, in the app's own words. No
frame carries a price, the word free, a discount, a phone number or the
developer's name: those are refused by the store rules, not by taste.

Captures are shot at 390x740 logical, one screenful, so a card is exactly one
phone screen and ends where the screen ends.
"""

APP = {
    "name_en": "Rent Ledger: Landlord Records",
    "name_ar": "دفتر الإيجار: سجلات المالك",
    "palette": dict(navy="#102A43", navy_deep="#0B1F33", forest="#14532D",
                    teal="#0F766E", slate="#334155", copper="#C5A880",
                    cream="#F5E6C8"),
    "captures_dir": "store/captures",
    "captures_dir_play": "store/captures_play",
    "captures_dir_ipad": "store/captures_ipad",
}

# capture, headline en, headline ar[, cut]
#
# The unit detail page and the unit statement page are pushed screens with no
# navigation bar, so their lists run to the last row of the capture and the
# card's bottom edge would slice a row of text in half. Both carry a cut that
# lands in the gap under a row, measured off the capture; the renderer refuses a
# cut that crosses a line of the app's own text.
# iPad rows: the statement and unit frames carry their action line inside the card.
FRAMES = [
    ("home", "Who paid this month?",
             "مَن دفع هذا الشهر؟"),
    ("reports", "What the year looks like",
                "سنتك كلها بلمحة",
     {"all": (0, 2830), "ipad": (0, 1850), "play": (0, 2340)}),
    ("units", "Every unit, and who is in it",
              "كل وحدة ومَن يسكنها"),
    ("unit_detail", "One unit, the whole story",
                    "وحدة واحدة، القصة كاملة",
     {"all": (0, 2794), "play": (0, 2299), "ipad": (0, 2665)}),
    ("money", "Where the money went",
              "أين ذهب المال"),
    ("entry_wizard", "Record a payment in three taps",
                     "سجّل دفعة بثلاث لمسات"),
    ("unit_wizard", "Add a unit without a form",
                    "أضف وحدة بلا استمارة"),
    ("money_overdue", "Who is behind this month?",
                      "مَن تأخر هذا الشهر؟"),
    ("unit_statement", "Every payment, in one statement",
                       "كل دفعة في كشف حساب",
     {"all": (0, 2790), "play": (0, 2290), "ipad": (0, 2705)}),
    ("onboarding", "Start with one unit",
                   "ابدأ بوحدة واحدة"),
]

# Play takes eight frames. Onboarding is a first-run screen and is left out of a
# store set because it is not the app at work; the unit statement is the same page
# as the unit detail frame, so the short set keeps the one that reads first.
SKIP_PLAY = {"unit_statement", "onboarding"}

COPY = {
    "promise_en": "Rent, deposits and repairs,\nunit by unit, month by month",
    "promise_ar": "الإيجار والتأمينات والإصلاحات،\nوحدة وحدة وشهر شهر",
    # The feature graphic's one line: short enough to stand at 46 px in 1024.
    "promise_head_en": "Every unit, every payment, one ledger",
    "promise_head_ar": "كل وحدة وكل دفعة في دفتر واحد",
    "header_en": "One ledger for every unit you rent out",
    "header_ar": "دفتر واحد لكل وحدة تؤجّرها",
    "search_en": "Know who paid, and who is behind",
    "search_ar": "اعرف مَن دفع ومَن تأخر",
    "hero_capture": "home",
    "short_en": "Rent Ledger",
    "short_ar": "دفتر الإيجار",
}
