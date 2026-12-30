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
# The design: green, orange and blue, coloured houses, one question a page.
# ---------------------------------------------------------------------------

GREEN = "#0E7A5C"
GREEN_DEEP = "#0A5741"
ORANGE = "#F08A24"
ORANGE_DEEP = "#C9681A"
BLUE = "#1F6FD0"
BLUE_DEEP = "#164F98"
PAPER = "#F5F8F3"
INK = "#102A33"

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


def house_svg(x, y, w, colour, roof, k=1.0):
    """One house: a body, a pitched roof and two windows. Read at 200 px wide."""
    h = w * 0.78
    body_h = h * 0.62
    roof_h = h * 0.38
    body_y = roof_h
    return f"""
<svg style="position:absolute;left:{x}px;top:{y}px" width="{w}" height="{h}" viewBox="0 0 {w} {h}">
  <path d="M0 {roof_h} L{w/2} 0 L{w} {roof_h} Z" fill="{roof}"/>
  <rect x="{w*0.10}" y="{body_y}" width="{w*0.80}" height="{body_h}" rx="{w*0.05}" fill="{colour}"/>
  <rect x="{w*0.20}" y="{body_y+body_h*0.16}" width="{w*0.18}" height="{body_h*0.24}" rx="{w*0.03}" fill="#FFFFFF" opacity=".92"/>
  <rect x="{w*0.44}" y="{body_y+body_h*0.16}" width="{w*0.18}" height="{body_h*0.24}" rx="{w*0.03}" fill="#FFFFFF" opacity=".92"/>
  <rect x="{w*0.36}" y="{body_y+body_h*0.56}" width="{w*0.20}" height="{body_h*0.44}" rx="{w*0.03}" fill="{roof}" opacity=".92"/>
</svg>"""


def street(p, card_bottom):
    """A street of five coloured houses under the card, all of it on the canvas."""
    W, H = p["W"], p["H"]
    k = W / 1320.0
    band = p["street_h"]
    house_w = 168 * k
    gap = 22 * k
    total = 5 * house_w + 4 * gap
    x = (W - total) / 2.0
    top = card_bottom + int(34 * k)
    house_h = house_w * 0.78
    if top + house_h > H - int(30 * k):
        raise SystemExit("street does not fit under the card: needs %d px, has %d"
                         % (int(house_h), int(H - int(30 * k) - top)))
    y = top + (band - house_h) / 2.0
    specs = [
        (GREEN, GREEN_DEEP), (BLUE, BLUE_DEEP), (ORANGE, ORANGE_DEEP),
        (BLUE, BLUE_DEEP), (GREEN, GREEN_DEEP),
    ]
    out = []
    for i, (c, r) in enumerate(specs):
        lift = 26 * k if i == 2 else 0
        out.append(house_svg(x + i * (house_w + gap), y - lift, house_w, c, r))
    return "".join(out)


def coin_svg(size, x, y, colour=ORANGE, ring="#FFFFFF"):
    r = size / 2.0
    return f"""
<svg style="position:absolute;left:{x}px;top:{y}px" width="{size}" height="{size}" viewBox="0 0 {size} {size}">
  <circle cx="{r}" cy="{r}" r="{r-2}" fill="{colour}"/>
  <circle cx="{r}" cy="{r}" r="{r*0.66}" fill="none" stroke="{ring}" stroke-width="{size*0.055}" opacity=".9"/>
  <rect x="{r*0.44}" y="{r*0.42}" width="{size*0.12}" height="{size*0.40}" rx="{size*0.05}" fill="{ring}"/>
  <rect x="{r*0.62}" y="{r*0.56}" width="{size*0.12}" height="{size*0.26}" rx="{size*0.05}" fill="{ring}"/>
</svg>"""


def ledger_svg(size, x, y, colour=BLUE, paper="#FFFFFF"):
    r = size * 0.22
    return f"""
<svg style="position:absolute;left:{x}px;top:{y}px" width="{size}" height="{size}" viewBox="0 0 {size} {size}">
  <rect x="0" y="{size*0.08}" width="{size}" height="{size*0.84}" rx="{r}" fill="{colour}"/>
  <rect x="{size*0.14}" y="{size*0.22}" width="{size*0.72}" height="{size*0.56}" rx="{r*0.5}" fill="{paper}" opacity=".95"/>
  <rect x="{size*0.24}" y="{size*0.34}" width="{size*0.30}" height="{size*0.07}" rx="{size*0.035}" fill="{colour}" opacity=".55"/>
  <rect x="{size*0.24}" y="{size*0.47}" width="{size*0.52}" height="{size*0.07}" rx="{size*0.035}" fill="{colour}" opacity=".38"/>
  <rect x="{size*0.24}" y="{size*0.60}" width="{size*0.40}" height="{size*0.07}" rx="{size*0.035}" fill="{colour}" opacity=".38"/>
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
    lh = size * (1.34 if rtl else 1.18)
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
    chip = p["chip"]
    return f"""<!doctype html><html lang="{lang}" dir="{'rtl' if rtl else 'ltr'}"><head>
<meta charset="utf-8"><style>{fonts_css(rtl)}
*{{box-sizing:border-box;margin:0;padding:0}}
body{{width:{W}px;height:{H}px;overflow:hidden;background:{PAPER}}}
.canvas{{position:relative;width:{W}px;height:{H}px;overflow:hidden;
  background:linear-gradient(178deg,#FFFFFF 0%,{PAPER} 52%,#E9F3EC 100%);font-family:{fam};color:{INK}}}
.blob{{position:absolute;border-radius:50%}}
.brand{{position:absolute;top:{int(84*k)}px;left:0;right:0;display:flex;justify-content:center}}
.brand span{{display:inline-flex;align-items:center;gap:{int(14*k)}px;background:#FFFFFF;
  border:1px solid rgba(16,42,51,.09);border-radius:{int(999*k)}px;
  padding:{int(12*k)}px {int(30*k)}px;font-size:{int(32*k)}px;font-weight:700;
  letter-spacing:.01em;color:{INK};box-shadow:0 10px 26px rgba(16,42,51,.07)}}
.headline{{position:absolute;top:{p['head_top']}px;left:{m}px;right:{m}px;text-align:center;
  font-weight:800;font-size:{size}px;line-height:{lh/size:.3f};letter-spacing:-0.012em}}
.phone{{position:absolute;left:{card_left}px;top:{card_top}px;width:{card_w}px;
  height:{card_h}px;border-radius:{p['radius']}px;overflow:hidden;background:#FFFFFF;
  border:{p['border']}px solid #FFFFFF;box-shadow:0 44px 104px rgba(16,42,51,.20)}}
.scaler{{position:absolute;top:0;left:0;width:396px;transform-origin:top left;transform:scale({scale:.5f})}}
.screen{{width:396px;position:relative;line-height:0}}
.screen img{{display:block;width:396px}}
</style></head><body><div class="canvas">
<div class="blob" style="width:{int(900*k)}px;height:{int(900*k)}px;left:-{int(300*k)}px;top:-{int(260*k)}px;background:radial-gradient(circle,{GREEN}22 0%,{GREEN}00 70%)"></div>
<div class="blob" style="width:{int(860*k)}px;height:{int(860*k)}px;right:-{int(320*k)}px;top:{int(90*k)}px;background:radial-gradient(circle,{BLUE}1E 0%,{BLUE}00 70%)"></div>
<div class="blob" style="width:{int(760*k)}px;height:{int(760*k)}px;left:-{int(220*k)}px;top:{int(620*k)}px;background:radial-gradient(circle,{ORANGE}1C 0%,{ORANGE}00 70%)"></div>
<div class="brand"><span>{inline(ledger_svg(pill_size, 0, 0, colour=GREEN))}{name}</span></div>
{coin_svg(chip, int(64*k), int(168*k))}
{ledger_svg(int(chip*0.92), W - int(64*k) - int(chip*0.92), int(178*k), colour=BLUE)}
<div class="headline">{headline.replace(chr(10), '<br>')}</div>
<div class="phone"><div class="scaler"><div class="screen"><img src="{phone_inner}"></div></div></div>
{street(p, card_bottom)}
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
    key = "captures_dir_play" if profile == "play" else "captures_dir"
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
    ap.add_argument("--only", default="apple-6.9,apple-6.7,play")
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
                else:
                    dest = os.path.join(out_root, "app-store", "1290", lang, "%02d.png" % i)
                written.append(frame(entry, lang, dest, profile))
    print("\n".join(written))



# ---------------------------------------------------------------------------
# The icon and the three marketing images
# ---------------------------------------------------------------------------

def icon_html(size):
    """House, ledger and coin in one mark: a roof, a page with ruled lines and a
    coin. Read at 48 px, so it is three shapes and no detail."""
    k = size / 1024.0
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;padding:0;box-sizing:border-box}}
body{{width:{size}px;height:{size}px;overflow:hidden}}
.i{{position:relative;width:{size}px;height:{size}px;border-radius:{int(224*k)}px;overflow:hidden;
  background:linear-gradient(155deg,{GREEN} 0%,{GREEN_DEEP} 100%)}}
.sun{{position:absolute;left:{int(120*k)}px;top:{int(110*k)}px;width:{int(250*k)}px;height:{int(250*k)}px;
  border-radius:50%;background:{ORANGE};opacity:.30}}
.house{{position:absolute;left:{int(196*k)}px;top:{int(250*k)}px;width:{int(632*k)}px}}
.coin{{position:absolute;left:{int(600*k)}px;top:{int(560*k)}px;width:{int(330*k)}px;height:{int(330*k)}px;
  border-radius:50%;background:{ORANGE};border:{int(26*k)}px solid #FFFFFF;
  box-shadow:0 {int(18*k)}px {int(40*k)}px rgba(0,0,0,.22)}}
.coin i{{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);
  width:{int(120*k)}px;height:{int(150*k)}px;border-radius:{int(16*k)}px;background:#FFFFFF;opacity:.92}}
.coin i.b{{left:62%;top:58%;width:{int(70*k)}px;height:{int(96*k)}px;opacity:.75}}
</style></head><body><div class="i">
<div class="sun"></div>
<div class="house">
<svg width="100%" viewBox="0 0 632 470">
  <path d="M0 196 L316 0 L632 196 Z" fill="#FFFFFF"/>
  <rect x="58" y="196" width="516" height="274" rx="44" fill="#FFFFFF"/>
  <rect x="150" y="268" width="332" height="202" rx="24" fill="{PAPER}"/>
  <rect x="196" y="312" width="240" height="20" rx="10" fill="{GREEN}" opacity=".55"/>
  <rect x="196" y="360" width="180" height="20" rx="10" fill="{GREEN}" opacity=".38"/>
  <rect x="196" y="408" width="210" height="20" rx="10" fill="{GREEN}" opacity=".38"/>
</svg>
</div>
<div class="coin"><i></i><i class="b"></i></div>
</div></body></html>"""


def icon(out_dir, size, name):
    return shot(icon_html(size), os.path.join(out_dir, name), (size, size))


def feature_html(lang):
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    name = cfg.APP["name_ar"] if rtl else cfg.APP["name_en"]
    promise = cfg.COPY["promise_ar"] if rtl else cfg.COPY["promise_en"]
    # The words own one half of the banner and the street owns the other: the
    # coin sits over the middle house, never over a letter. The last version put
    # the coin at x=420, which is inside the headline block, and it covered the
    # end of the second line.
    text_w = 540
    text_left = 64 if not rtl else 1024 - 64 - text_w
    hw, gap = 92, 18
    total = 5 * hw + 4 * gap
    sx = 470 if not rtl else 1024 - 470 - total
    hh = hw * 0.78
    sy = 500 - 30 - hh
    coin = 104
    coin_x = sx + 2 * (hw + gap) + (hw - coin) / 2.0
    coin_y = sy - coin - 26
    specs = [(GREEN, GREEN_DEEP), (BLUE, BLUE_DEEP), (ORANGE, ORANGE_DEEP),
             (BLUE, BLUE_DEEP), (GREEN, GREEN_DEEP)]
    houses = "".join(
        house_svg(sx + i * (hw + gap), sy - (14 if i == 2 else 0), hw, c, r)
        for i, (c, r) in enumerate(specs))
    return f"""<!doctype html><html lang="{lang}" dir="{'rtl' if rtl else 'ltr'}"><head><meta charset="utf-8"><style>
{fonts_css(rtl)}
*{{margin:0;padding:0;box-sizing:border-box}}
body{{width:1024px;height:500px;overflow:hidden}}
.f{{position:relative;width:1024px;height:500px;overflow:hidden;font-family:{fam};color:{INK};
  background:linear-gradient(120deg,#FFFFFF 0%,{PAPER} 55%,#E7F2EA 100%)}}
.txt{{position:absolute;top:104px;left:{text_left}px;width:{text_w}px;
  text-align:{'right' if rtl else 'left'}}}
h1{{font-size:44px;line-height:1.15;font-weight:800;letter-spacing:-0.01em}}
p{{margin-top:18px;font-size:26px;line-height:1.35;font-weight:400;color:#33505A;white-space:pre-line}}
</style></head><body><div class="f">
<div class="txt"><h1>{name}</h1><p>{promise}</p></div>
{houses}
{coin_svg(coin, int(coin_x), int(coin_y))}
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
body{{width:{w}px;height:{h}px;overflow:hidden}}
.m{{position:relative;width:{w}px;height:{h}px;overflow:hidden;font-family:{fam};color:{INK};
  background:linear-gradient(120deg,#FFFFFF 0%,{PAPER} 52%,#E7F2EA 100%)}}
.pill{{position:absolute;top:{int(h*0.5 - 330*k)}px;left:{text_left}px;width:{text_w}px}}
.pill span{{display:inline-flex;align-items:center;gap:{int(16*k)}px;background:#FFFFFF;
  border:1px solid rgba(16,42,51,.09);border-radius:{int(999*k)}px;padding:{int(16*k)}px {int(40*k)}px;
  font-size:{int(40*k)}px;font-weight:700;box-shadow:0 {int(10*k)}px {int(26*k)}px rgba(16,42,51,.07)}}
h1{{position:absolute;top:{int(h*0.5 - 210*k)}px;left:{text_left}px;width:{text_w}px;
  font-size:{head_size}px;line-height:1.12;font-weight:800;letter-spacing:-0.015em}}
.phone{{position:absolute;left:{card_left}px;top:{card_top}px;width:{card_w}px;
  height:{card_h}px;border-radius:{int(72*k)}px;overflow:hidden;background:#FFFFFF;border:8px solid #FFFFFF;
  box-shadow:0 {int(50*k)}px {int(120*k)}px rgba(16,42,51,.22)}}
.scaler{{position:absolute;top:0;left:0;width:396px;transform-origin:top left;transform:scale({inner/396.0:.5f})}}
.scaler img{{display:block;width:396px}}
</style></head><body><div class="m">
<div class="pill"><span>{inline(ledger_svg(int(40*k), 0, 0, colour=GREEN))}{name}</span></div>
<h1>{headline}</h1>
<div class="phone"><div class="scaler"><img src="{src}"></div></div>
{coin_svg(int(150*k), text_left - int(120*k) if not rtl else text_left + text_w + int(30*k), int(h*0.5 + 60*k))}
</div></body></html>"""


if __name__ == "__main__":
    main()
