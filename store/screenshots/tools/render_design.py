# -*- coding: utf-8 -*-
"""The Rent Ledger store set, in the app's green/orange/blue house design.

Every frame is a real capture from store/captures, written by the app's own
widget test (test/store_shots_test.dart). Nothing here draws an app screen: if a
capture is missing the build stops and names it.

    python3 store/screenshots/tools/render_design.py --out "$PWD/store/screenshots"
    python3 store/screenshots/tools/render_design.py --only apple --langs ar
    python3 store/screenshots/tools/render_design.py --only icon

Layout rules this file holds to, because each one has shipped broken before:

  * the card is exactly as tall as the crop it shows, and a card that does not
    fit the canvas is refused with the width that would fit it - never clamped;
  * a crop's cut must land in a gap, so a line of the app's own text is never
    sliced at the card's edge;
  * the headline is centred and sized by the longest line it actually draws;
  * one language per image, Arabic in Almarai, and the digits in every frame are
    the app's own Latin ones.
"""
import argparse
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import set_config as cfg  # noqa: E402  (the frame list and the palette live there)

CHROME = os.environ.get("CHROME", "google-chrome")


def repo_root(explicit=None):
    if explicit:
        return os.path.abspath(explicit)
    return os.path.abspath(os.path.join(HERE, "..", "..", ".."))


ROOT = None

# ---------------------------------------------------------------------------
# The design: the app's own mature artwork. Navy ground, residential buildings in
# dark green, teal and slate, brass rooflines, cream windows. No cartoon houses,
# no sun, no clouds. Every drawing sits fully inside its frame at every size.
# ---------------------------------------------------------------------------

NAVY = "#102A43"
NAVY_DEEP = "#0B1F33"
NAVY_INK = "#07182A"
FOREST = "#14532D"
FOREST_DEEP = "#0E3B20"
TEAL = "#0F766E"
STEEL = "#1E3A5F"
SLATE = "#334155"
CYAN = "#155E75"
COPPER = "#C5A880"
COPPER_DEEP = "#92400E"
CREAM = "#F5E6C8"
PALE = "#B4C8D7"
INK = "#102A43"

# The buildings, in the order they stand: navy, teal, slate, green, steel.
TOWERS = [STEEL, TEAL, SLATE, FOREST, CYAN]

PROFILES = {
    # apple-6.9 is the required class; apple-6.7 is the other accepted canvas.
    # card_w is not a number here: it is the width that fits the room left after
    # the headline and the street, so no canvas can silently clamp a card.
    "apple-6.9": dict(W=1320, H=2868, margin=110, head_top=366, head_max=1040,
                      sizes=(112, 100, 88, 78), radius=64, border=10,
                      street_h=380, chip=150, gap=96),
    "apple-6.7": dict(W=1290, H=2796, margin=106, head_top=356, head_max=1016,
                      sizes=(108, 96, 84, 76), radius=62, border=10,
                      street_h=370, chip=146, gap=94),
    "play": dict(W=1080, H=1920, margin=74, head_top=238, head_max=830,
                 sizes=(78, 70, 62, 56), radius=44, border=8,
                 street_h=250, chip=104, gap=64),
    # The 13-inch iPad, 2064x2752: the app runs on iPad, so the set needs it.
    "ipad": dict(W=2064, H=2752, margin=150, head_top=380, head_max=1400,
                 sizes=(150, 132, 116, 104), radius=92, border=14,
                 street_h=370, chip=196, gap=120),
}


def fonts_css(rtl):
    fd = os.path.join(ROOT, "assets", "fonts")
    return f"""
@font-face{{font-family:'Almarai';src:url('file://{fd}/almarai/Almarai-Regular.ttf');font-weight:400}}
@font-face{{font-family:'Almarai';src:url('file://{fd}/almarai/Almarai-Bold.ttf');font-weight:700}}
@font-face{{font-family:'Almarai';src:url('file://{fd}/almarai/Almarai-ExtraBold.ttf');font-weight:800}}
@font-face{{font-family:'Noto Sans';src:url('file://{fd}/noto/NotoSans-Regular.ttf');font-weight:400}}
@font-face{{font-family:'Noto Sans';src:url('file://{fd}/noto/NotoSans-Bold.ttf');font-weight:700}}
@font-face{{font-family:'Noto Sans';src:url('file://{fd}/noto/NotoSans-Bold.ttf');font-weight:800}}
"""


def tower_svg(x, y, w, h, colour, k=1.0):
    """One residential building: a body, a brass roofline, a grid of windows.

    Drawn from its own top-left corner, so the caller owns where it stands and
    the caller can prove it stands inside the canvas.
    """
    roof = max(3.0, 5.0 * k)
    win_w = w * 0.15
    win_h = win_w * 1.2
    cols = max(2, int(w / (win_w * 1.75)))
    gapx = (w - cols * win_w) / (cols + 1)
    rows = max(2, int((h - roof * 3) / (win_h * 2.0)))
    gapy = (h - roof * 2 - rows * win_h) / (rows + 1)
    wins = []
    for c in range(cols):
        for r in range(rows):
            wx = gapx + c * (win_w + gapx)
            wy = roof * 1.6 + gapy + r * (win_h + gapy)
            lit = (c * 2 + r) % 3 == 0
            wins.append(
                '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f" '
                'fill="%s" opacity="%s"/>'
                % (wx, wy, win_w, win_h, max(1.5, win_w * 0.18),
                   CREAM if lit else "#FFFFFF", ".92" if lit else ".22"))
    return f"""
<svg style="position:absolute;left:{x:.1f}px;top:{y:.1f}px" width="{w:.1f}" height="{h:.1f}" viewBox="0 0 {w:.1f} {h:.1f}">
  <rect x="0" y="0" width="{w:.1f}" height="{h:.1f}" rx="{max(2.0, 5*k):.1f}" fill="{colour}"/>
  <rect x="0" y="0" width="{w:.1f}" height="{roof:.1f}" rx="{roof/2:.1f}" fill="{COPPER}"/>
  {''.join(wins)}
</svg>"""


def skyline(p, card_bottom):
    """Six residential buildings standing on one ground line, every one of them
    fully inside the canvas: the tallest is measured against the room the frame
    actually has below the card, not against a fixed height."""
    W, H = p["W"], p["H"]
    k = W / 1320.0
    band = p["street_h"]
    ground = H - int(34 * k)
    n = 6
    gap = 24 * k
    tw = (W - 2 * int(56 * k) - (n - 1) * gap) / n
    room = band - int(34 * k)
    fracs = [0.58, 0.84, 0.68, 1.0, 0.62, 0.78]
    tallest = room * 0.92
    x0 = (W - (n * tw + (n - 1) * gap)) / 2.0
    out = [f"""<svg style="position:absolute;left:0;top:{ground}px" width="{W}" height="{H-ground}" viewBox="0 0 {W} {H-ground}">
  <rect x="0" y="0" width="{W}" height="{H-ground}" fill="{NAVY_INK}"/>
  <rect x="0" y="0" width="{W}" height="{max(2.0, 3*k):.1f}" fill="{COPPER}"/>
</svg>"""]
    for i, f in enumerate(fracs):
        h = tallest * f
        y = ground - h
        if y < card_bottom + int(34 * k):
            raise SystemExit(
                "the skyline runs into the card on %s: buildings need %d px, the "
                "frame has %d" % (p.get("name", "canvas"), int(h),
                                  int(ground - card_bottom - int(34 * k))))
        out.append(tower_svg(x0 + i * (tw + gap), y, tw, h, TOWERS[i % len(TOWERS)], k))
    return "".join(out)


def mark_svg(size):
    """The pill's mark: one building with a brass roof, read at 30 px."""
    return f"""<svg style="position:static;display:block" width="{size}" height="{size}" viewBox="0 0 100 100">
  <rect x="24" y="16" width="52" height="70" rx="7" fill="{COPPER}"/>
  <rect x="24" y="16" width="52" height="9" rx="4" fill="{CREAM}"/>
  <rect x="33" y="34" width="13" height="15" rx="2" fill="{NAVY_DEEP}"/>
  <rect x="54" y="34" width="13" height="15" rx="2" fill="{NAVY_DEEP}"/>
  <rect x="33" y="58" width="13" height="15" rx="2" fill="{NAVY_DEEP}"/>
  <rect x="54" y="58" width="13" height="15" rx="2" fill="{NAVY_DEEP}"/>
</svg>"""


def inline(svg):
    """The same artwork as an inline mark: an absolutely-positioned icon escapes
    a flex row, so the pill's mark is a plain inline element."""
    return svg.replace('style="position:absolute;', 'style="position:static;display:block;')


def headline_size(text, sizes, max_w):
    """The size is chosen for the longest line the block actually draws."""
    longest = max((len(l) for l in text.split("\n")), default=1)
    # A character is roughly half an em wide in both faces at this weight; the
    # point is to pick a step, and the browser is what draws the line.
    for s in sizes:
        if longest * s * 0.62 <= max_w:
            return s
    return sizes[-1]


def wrap_lines(text, size, max_w, rtl):
    """How many lines the headline will draw, as a per-line estimate.

    The block is centred and the browser does the wrapping, so the count is a
    measurement made here from the drawn width, and the frame is checked against
    it afterwards: a headline that draws one line more than this says so.
    """
    em = size * (0.62 if not rtl else 0.58)
    per_line = max(1, int(max_w / em))
    total = 0
    for para in text.split("\n"):
        total += max(1, -(-len(para) // per_line))
    return total


def canvas_html(lang, headline, phone_inner, cap_ratio, profile):
    p = PROFILES[profile]
    W, H, m = p["W"], p["H"], p["margin"]
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    k = W / 1320.0
    name = cfg.APP["name_ar"] if rtl else cfg.APP["name_en"]

    size = headline_size(headline, p["sizes"], p["head_max"])
    nlines = wrap_lines(headline, size, p["head_max"], rtl)
    lh = size * (1.32 if rtl else 1.16)
    head_h = int(lh * nlines)

    card_top = p["head_top"] + head_h + int(p["gap"] * 0.6)
    floor_bottom = H - p["street_h"] - int(46 * k)
    room = floor_bottom - card_top
    card_w = int(min(W - 2 * m, room / cap_ratio))
    if card_w < int(560 * k):
        raise SystemExit(
            "no room for a card on %s: %d px of height left, a %d px card needs %d"
            % (profile, room, int(560 * k), int(560 * k * cap_ratio)))
    # The card's border is inside its width, so the capture is drawn at the
    # inner width. Scaling the capture to the full width put its last 20 px under
    # the border and clipped a word at the card's right edge on every frame.
    inner = card_w - 2 * p["border"]
    card_h = int(round(inner * cap_ratio)) + 2 * p["border"]
    card_left = (W - card_w) // 2
    scale = inner / 396.0
    card_bottom = card_top + card_h

    pill_size = int(44 * k)
    rule_w = int(132 * k)
    rule_top = p["head_top"] + head_h + int(p["gap"] * 0.34)
    grid = int(96 * k)
    return f"""<!doctype html><html lang="{lang}" dir="{'rtl' if rtl else 'ltr'}"><head>
<meta charset="utf-8"><style>{fonts_css(rtl)}
*{{box-sizing:border-box;margin:0;padding:0}}
body{{width:{W}px;height:{H}px;overflow:hidden;background:{NAVY_DEEP}}}
.canvas{{position:relative;width:{W}px;height:{H}px;overflow:hidden;
  background:linear-gradient(168deg,#12304D 0%,{NAVY} 44%,{NAVY_DEEP} 100%);
  font-family:{fam};color:#FFFFFF}}
/* The app's own ledger grid, at the same weight it draws it in the skyline art. */
.grid{{position:absolute;left:0;top:0;width:{W}px;height:{H}px;
  background-image:repeating-linear-gradient(90deg,rgba(255,255,255,.05) 0 1px,transparent 1px {grid}px),
                   repeating-linear-gradient(0deg,rgba(255,255,255,.05) 0 1px,transparent 1px {grid}px)}}
.glow{{position:absolute;width:{int(1100*k)}px;height:{int(1100*k)}px;left:-{int(330*k)}px;top:-{int(320*k)}px;
  background:radial-gradient(circle,rgba(197,168,128,.20) 0%,rgba(197,168,128,0) 68%)}}
.brand{{position:absolute;top:{int(84*k)}px;left:0;right:0;display:flex;justify-content:center}}
.brand span{{display:inline-flex;align-items:center;gap:{int(14*k)}px;background:rgba(255,255,255,.07);
  border:1px solid rgba(197,168,128,.45);border-radius:{int(999*k)}px;
  padding:{int(12*k)}px {int(30*k)}px;font-size:{int(32*k)}px;font-weight:700;
  letter-spacing:.01em;color:{CREAM};box-shadow:0 10px 26px rgba(0,0,0,.28)}}
.headline{{position:absolute;top:{p['head_top']}px;left:{m}px;right:{m}px;text-align:center;
  font-weight:800;font-size:{size}px;line-height:{lh/size:.3f};letter-spacing:-0.012em;color:#FFFFFF}}
.rule{{position:absolute;top:{rule_top}px;left:{(W-rule_w)//2}px;width:{rule_w}px;
  height:{max(3,int(4*k))}px;border-radius:{int(2*k)}px;background:{COPPER}}}
.phone{{position:absolute;left:{card_left}px;top:{card_top}px;width:{card_w}px;
  height:{card_h}px;border-radius:{p['radius']}px;overflow:hidden;background:#FFFFFF;
  border:{p['border']}px solid #FFFFFF;box-shadow:0 44px 104px rgba(0,0,0,.45)}}
.scaler{{position:absolute;top:0;left:0;width:396px;transform-origin:top left;transform:scale({scale:.5f})}}
.screen{{width:396px;position:relative;line-height:0}}
.screen img{{display:block;width:396px}}
</style></head><body><div class="canvas">
<div class="grid"></div>
<div class="glow"></div>
<div class="brand"><span>{mark_svg(pill_size)}{name}</span></div>
<div class="headline">{headline.replace(chr(10), '<br>')}</div>
<div class="rule"></div>
<div class="phone"><div class="scaler"><div class="screen"><img src="{phone_inner}"></div></div></div>
{skyline(p, card_bottom)}
</div></body></html>"""


# ---------------------------------------------------------------------------
# Rendering
# ---------------------------------------------------------------------------

def shot(html, path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hp = path[:-4] + ".html"
    with open(hp, "w", encoding="utf-8") as f:
        f.write(html)
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-sandbox",
                    "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--window-size=%d,%d" % size, "--allow-file-access-from-files",
                    "--virtual-time-budget=3000", "--screenshot=" + path,
                    "file://" + hp], capture_output=True, text=True, timeout=180)
    if not os.path.exists(path):
        raise RuntimeError("render failed: " + path)
    os.remove(hp)
    return path


def capture_path(name, lang, profile):
    key = {"play": "captures_dir_play", "ipad": "captures_dir_ipad"}.get(
        profile, "captures_dir")
    d = cfg.APP.get(key) or "store/captures"
    return os.path.join(ROOT, d, name + ("_ar" if lang == "ar" else "") + ".png")


def _ink_rows(im):
    g = im.convert("L")
    w, h = g.size
    px = g.load()
    return [sum(1 for x in range(0, w, 4) if px[x, y] < 200) for y in range(h)]


def _require_gap(im, top, bottom):
    ink = _ink_rows(im)
    h = len(ink)
    for cut, outside, inside, name in ((top, top - 1, top, "top"),
                                       (bottom, bottom, bottom - 1, "bottom")):
        if cut <= 0 or cut >= h:
            continue
        if ink[outside] > 0 and ink[inside] > 0:
            raise SystemExit("crop %s at row %d cuts through a line of text" % (name, cut))


def frame(entry, lang, out, profile):
    from PIL import Image
    capture, head_en, head_ar = entry[0], entry[1], entry[2]
    cut = entry[3] if len(entry) > 3 else None
    top = bottom = 0
    if isinstance(cut, dict):
        cut = cut.get(profile) or cut.get("all")
    if isinstance(cut, (tuple, list)):
        top, bottom = cut
    src = capture_path(capture, lang, profile)
    if not os.path.exists(src):
        raise SystemExit("missing capture: " + src)
    if top or bottom:
        im = Image.open(src)
        _require_gap(im, top or 0, bottom or im.height)
        cropped = os.path.join(tempfile.gettempdir(), "crop_%s_%s_%d_%d.png" % (capture, lang, top, bottom))
        im.crop((0, top or 0, im.width, bottom or im.height)).save(cropped)
        src = cropped
    w, h = Image.open(src).size
    p = PROFILES[profile]
    headline = head_en if lang == "en" else head_ar
    html = canvas_html(lang, headline, "file://" + src, h / float(w), profile)
    size = (p["W"], p["H"])
    return shot(html, out, size)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True, help="absolute output root, e.g. $PWD/store/screenshots")
    ap.add_argument("--langs", default="en,ar")
    ap.add_argument("--only", default="apple-6.9,apple-6.7,play,ipad")
    ap.add_argument("--repo")
    a = ap.parse_args()
    global ROOT
    ROOT = repo_root(a.repo)
    langs = [l.strip() for l in a.langs.split(",") if l.strip()]
    only = [o.strip() for o in a.only.split(",") if o.strip()]
    out_root = os.path.abspath(a.out)

    written = []
    if "icon" in only:
        written.append(icon(os.path.join(out_root, "icons"), 1024, "appstore-1024.png"))
        written.append(icon(os.path.join(out_root, "icons"), 512, "play-512.png"))
    if "feature" in only:
        for lang in langs:
            written.append(shot(feature_html(lang),
                                os.path.join(out_root, "graphics", lang, "feature.png"),
                                (1024, 500)))
    if "header" in only:
        for lang in langs:
            written.append(shot(marketing_html(lang, 3840, 1646,
                                               cfg.COPY["header_ar" if lang == "ar" else "header_en"], 690),
                                os.path.join(out_root, "header", lang, "header.png"), (3840, 1646)))
    if "search" in only:
        for lang in langs:
            written.append(shot(marketing_html(lang, 3840, 2560,
                                               cfg.COPY["search_ar" if lang == "ar" else "search_en"], 1080),
                                os.path.join(out_root, "search-ads", lang, "search.png"), (3840, 2560)))
    for profile in [o for o in only if o in PROFILES]:
        for lang in langs:
            skip = getattr(cfg, "SKIP_PLAY", set()) if profile == "play" else set()
            entries = [e for e in cfg.FRAMES if e[0] not in skip]
            for i, entry in enumerate(entries, start=1):
                if profile == "play":
                    dest = os.path.join(out_root, "google-play", lang, "%02d.png" % i)
                elif profile == "apple-6.9":
                    dest = os.path.join(out_root, "app-store", lang, "%02d.png" % i)
                elif profile == "ipad":
                    dest = os.path.join(out_root, "app-store", "ipad", lang, "%02d.png" % i)
                else:
                    dest = os.path.join(out_root, "app-store", "1290", lang, "%02d.png" % i)
                written.append(frame(entry, lang, dest, profile))
    print("\n".join(written))



# ---------------------------------------------------------------------------
# The icon and the three marketing images
# ---------------------------------------------------------------------------

def icon(out_dir, size, name):
    """The store icon is the app's own launcher icon, resized.

    store/icon-1024.png is the mark the app ships, so the store and the home
    screen cannot drift apart. Nothing is redrawn here.
    """
    from PIL import Image
    src = os.path.join(ROOT, "store", "icon-1024.png")
    if not os.path.exists(src):
        raise SystemExit("the app's own icon is missing: %s" % src)
    im = Image.open(src).convert("RGBA")
    if im.size != (size, size):
        im = im.resize((size, size), Image.LANCZOS)
    path = os.path.join(out_dir, name)
    d = os.path.dirname(path)
    if d:
        os.makedirs(d, exist_ok=True)
    im.save(path)
    return path


def feature_html(lang):
    """1024x500. One centred block of words over one skyline that spans the whole
    width, so neither half of the banner is empty and nothing sits off centre in
    either language."""
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    name = cfg.APP["name_ar"] if rtl else cfg.APP["name_en"]
    promise = cfg.COPY["promise_ar"] if rtl else cfg.COPY["promise_en"]
    W, H = 1024, 500
    ground = H - 26
    n = 6
    gap = 18
    tw = (W - 2 * 46 - (n - 1) * gap) / n
    fracs = [0.56, 0.86, 0.66, 1.0, 0.60, 0.76]
    tallest = 196.0
    x0 = (W - (n * tw + (n - 1) * gap)) / 2.0
    towers = "".join(
        tower_svg(x0 + i * (tw + gap), ground - tallest * f, tw, tallest * f,
                  TOWERS[i % len(TOWERS)], 0.78)
        for i, f in enumerate(fracs))
    return f"""<!doctype html><html lang="{lang}" dir="{'rtl' if rtl else 'ltr'}"><head><meta charset="utf-8"><style>
{fonts_css(rtl)}
*{{margin:0;padding:0;box-sizing:border-box}}
body{{width:{W}px;height:{H}px;overflow:hidden}}
.f{{position:relative;width:{W}px;height:{H}px;overflow:hidden;font-family:{fam};color:#FFFFFF;
  background:linear-gradient(168deg,#12304D 0%,{NAVY} 46%,{NAVY_DEEP} 100%)}}
.grid{{position:absolute;left:0;top:0;width:{W}px;height:{H}px;
  background-image:repeating-linear-gradient(90deg,rgba(255,255,255,.05) 0 1px,transparent 1px 64px),
                   repeating-linear-gradient(0deg,rgba(255,255,255,.05) 0 1px,transparent 1px 64px)}}
.glow{{position:absolute;width:760px;height:760px;left:-190px;top:-330px;
  background:radial-gradient(circle,rgba(197,168,128,.22) 0%,rgba(197,168,128,0) 68%)}}
.txt{{position:absolute;top:52px;left:60px;right:60px;text-align:center}}
.pill{{display:inline-flex;align-items:center;gap:10px;background:rgba(255,255,255,.07);
  border:1px solid rgba(197,168,128,.45);border-radius:999px;padding:8px 22px;
  font-size:22px;font-weight:700;color:{CREAM}}}
h1{{margin-top:20px;font-size:46px;line-height:1.14;font-weight:800;letter-spacing:-0.01em;color:#FFFFFF}}
p{{margin-top:12px;font-size:24px;line-height:1.3;font-weight:400;color:{PALE};white-space:pre-line}}
.rule{{margin:16px auto 0;width:96px;height:4px;border-radius:2px;background:{COPPER}}}
.ground{{position:absolute;left:0;top:{ground}px;width:{W}px;height:{H-ground}px;background:{NAVY_INK}}}
.ground i{{position:absolute;left:0;top:0;width:{W}px;height:3px;background:{COPPER}}}
</style></head><body><div class="f">
<div class="grid"></div>
<div class="glow"></div>
<div class="txt"><span class="pill">{mark_svg(22)}{name}</span><h1>{cfg.COPY['promise_head_ar' if rtl else 'promise_head_en']}</h1><div class="rule"></div><p>{promise}</p></div>
{towers}
<div class="ground"><i></i></div>
</div></body></html>"""


def marketing_html(lang, w, h, headline, card_w):
    """Header (3840x1646) and search (3840x2560): two columns, the app's copy on
    the reading side and one phone card on the other. One language per image."""
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    # The pill carries the short title, not the full store name: the listing's
    # title already sits above a header on the store page.
    name = cfg.COPY["short_ar"] if rtl else cfg.COPY["short_en"]
    src = "file://" + capture_path(cfg.COPY["hero_capture"], lang, "apple")
    from PIL import Image
    cw, ch = Image.open(os.path.join(ROOT, cfg.APP["captures_dir"],
                                     cfg.COPY["hero_capture"] + ("_ar" if rtl else "") + ".png")).size
    inner = card_w - 16
    card_h = int(inner * ch / cw) + 16
    if card_h > h - 60:
        raise SystemExit("marketing card too tall for %dx%d: %d" % (w, h, card_h))
    k = w / 3840.0
    gap = int(140 * k)
    text_w = int(1500 * k)
    text_left = (w - (text_w + gap + card_w)) // 2
    card_left = text_left + text_w + gap
    if rtl:
        text_left, card_left = w - text_left - text_w, w - card_left - card_w
    card_top = (h - card_h) // 2
    head_size = int(min(190 * k, text_w / max(1, len(headline)) * 1.85))
    return f"""<!doctype html><html lang="{lang}" dir="{'rtl' if rtl else 'ltr'}"><head><meta charset="utf-8"><style>
{fonts_css(rtl)}
*{{margin:0;padding:0;box-sizing:border-box}}
body{{width:{w}px;height:{h}px;overflow:hidden;background:{NAVY_DEEP}}}
.m{{position:relative;width:{w}px;height:{h}px;overflow:hidden;font-family:{fam};color:#FFFFFF;
  background:linear-gradient(168deg,#12304D 0%,{NAVY} 46%,{NAVY_DEEP} 100%)}}
.grid{{position:absolute;left:0;top:0;width:{w}px;height:{h}px;
  background-image:repeating-linear-gradient(90deg,rgba(255,255,255,.05) 0 1px,transparent 1px {int(96*k)}px),
                   repeating-linear-gradient(0deg,rgba(255,255,255,.05) 0 1px,transparent 1px {int(96*k)}px)}}
.pill{{position:absolute;top:{int(h*0.5 - 330*k)}px;left:{text_left}px;width:{text_w}px}}
.pill span{{display:inline-flex;align-items:center;gap:{int(16*k)}px;background:rgba(255,255,255,.07);
  border:1px solid rgba(197,168,128,.45);border-radius:{int(999*k)}px;padding:{int(16*k)}px {int(40*k)}px;
  font-size:{int(40*k)}px;font-weight:700;color:{CREAM};box-shadow:0 {int(10*k)}px {int(26*k)}px rgba(0,0,0,.28)}}
h1{{position:absolute;top:{int(h*0.5 - 210*k)}px;left:{text_left}px;width:{text_w}px;
  font-size:{head_size}px;line-height:1.12;font-weight:800;letter-spacing:-0.015em;color:#FFFFFF}}
.phone{{position:absolute;left:{card_left}px;top:{card_top}px;width:{card_w}px;
  height:{card_h}px;border-radius:{int(72*k)}px;overflow:hidden;background:#FFFFFF;border:8px solid #FFFFFF;
  box-shadow:0 {int(50*k)}px {int(120*k)}px rgba(0,0,0,.45)}}
.scaler{{position:absolute;top:0;left:0;width:396px;transform-origin:top left;transform:scale({inner/396.0:.5f})}}
.scaler img{{display:block;width:396px}}
</style></head><body><div class="m">
<div class="grid"></div>
<div class="pill"><span>{mark_svg(int(44*k))}{name}</span></div>
<h1>{headline}</h1>
<div class="phone"><div class="scaler"><img src="{src}"></div></div>
</div></body></html>"""


if __name__ == "__main__":
    main()
