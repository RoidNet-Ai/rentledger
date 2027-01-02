# -*- coding: utf-8 -*-
"""Store frame copy, read by the shared price gate (gate-35).

Every line below is the headline as it is printed on the committed frame of the
same index in store/screenshots/app-store/<lang>/, read off the frame itself:
this repo has no HTML and no renderer, so the pixels are the only source the
copy has ever had, and this file is now the written record of what they say.

It is a record, not a generator. Nothing in this repo draws a frame from this
file today; the frames were composed outside it and committed as PNGs. What the
file buys is that the shared price gate can read the copy behind each frame
instead of reporting UNCHECKED, and that the next person can see the words
without opening twenty images.

tools/check_store_copy.py keeps the file honest in the one direction a file can:
one entry per committed frame, in the same order, in both languages.
"""

APP_NAME_EN = "Rent Ledger: Landlord Records"
APP_NAME_AR = "دفتر الإيجار: سجلات المالك"

# index, capture name, English headline, Arabic headline
FRAMES = [
    ("01", "home", "Who paid this month?", "مَن دفع هذا الشهر؟"),
    ("02", "year", "What the year looks like", "سنتك كلها بلمحة"),
    ("03", "units", "Every unit, and who is in it", "كل وحدة ومَن يسكنها"),
    ("04", "unit", "One unit, the whole story", "وحدة واحدة، القصة كاملة"),
    ("05", "money", "Where the money went", "أين ذهب المال"),
    ("06", "record_payment", "Record a payment in three taps", "سجّل دفعة بثلاث لمسات"),
    ("07", "add_unit", "Add a unit without a form", "أضف وحدة بلا استمارة"),
    ("08", "behind", "Who is behind this month?", "مَن تأخر هذا الشهر؟"),
    ("09", "statement", "Every payment, in one statement", "كل دفعة في كشف حساب"),
    ("10", "start", "Start with one unit", "ابدأ بوحدة واحدة"),
]

CONFIG = {
    "frames": {
        "en": [{"capture": name, "lines": [[(en, False)]], "sub": ""}
               for _i, name, en, _ar in FRAMES],
        "ar": [{"capture": name, "lines": [[(ar, False)]], "sub": ""}
               for _i, name, _en, ar in FRAMES],
    },
    "brand": {"en": (APP_NAME_EN, "", []), "ar": (APP_NAME_AR, "", [])},
}
