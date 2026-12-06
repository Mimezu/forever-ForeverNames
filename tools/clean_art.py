"""Clean Forever art for Forever Names' own windows (Media/Clean).

    python tools/clean_art.py                  # write the PNGs
    python tools/clean_art.py --preview X.png  # also draw a mock settings window

Ported from BindCards' tools/clean_art.py: the same pieces, pixel for pixel,
so both addons look alike (plus a check tick for checkboxes). Every image is a
power-of-two 9-slice: fixed corners of `margin` texels, stretchable edges and
centre. Vertical gradients live only between the top and bottom margins, so
stretching never bends them. Sizes, margins and outsets must match ART in
CleanSkin.lua (tests/CleanSkin.lua checks them). "Neutral" pieces are grey
ramps tinted by vertex colour in game.
"""
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

SS = 8  # supersampling
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "Media", "Clean")


def rgb(hex_):
    return tuple(int(hex_[i:i + 2], 16) for i in (0, 2, 4))


# Tokens (docs/CLEAN-SKIN.md)
WINDOW_TOP, WINDOW_BOTTOM = rgb("261910"), rgb("17100A")
WELL_TOP, WELL_BOTTOM = rgb("0F0A06"), rgb("150E09")
BUTTON_TOP, BUTTON_BOTTOM = rgb("6B4A1C"), rgb("3F2A10")
GOLD = rgb("F2CC6B")
TOP_LIGHT = (255, 225, 160)

# name -> (size, margin, outset); mirrored by ART in CleanSkin.lua
SPEC = {
    "window": (64, 12, 0), "panel": (64, 8, 0), "well": (64, 8, 0),
    "tile": (64, 6, 0), "button": (64, 6, 0), "button_down": (64, 6, 0),
    "tab": (64, 6, 0), "tab_selected": (64, 10, 0),
    "rim8": (64, 12, 0), "rim6": (64, 8, 0), "rim5": (64, 6, 0), "rim3": (64, 6, 0),
    "glow": (64, 22, 14), "shadow": (128, 48, 24),
}


def shape(size, inset, radius, dy=0.0):
    """Anti-aliasing source: a rounded rectangle mask at SS resolution."""
    mask = Image.new("L", (size * SS, size * SS), 0)
    a, b = inset * SS, (size - inset) * SS - 1
    ImageDraw.Draw(mask).rounded_rectangle(
        (a, a + dy * SS, b, b + dy * SS), radius=max(0, radius) * SS, fill=255)
    return mask


def ramp(size, margin, top, bottom):
    """Vertical gradient: flat inside the margins, linear between them."""
    image = Image.new("RGB", (size * SS, size * SS))
    draw = ImageDraw.Draw(image)
    first, last = margin * SS, (size - margin) * SS
    for y in range(size * SS):
        t = min(1.0, max(0.0, (y - first) / float(last - first)))
        draw.line((0, y, size * SS, y),
                  fill=tuple(int(round(top[i] + (bottom[i] - top[i]) * t)) for i in range(3)))
    return image


def flat(size, color):
    return Image.new("RGB", (size * SS, size * SS), color)


def scale(mask, factor):
    return mask.point(lambda v: int(v * factor))


def blur(mask, radius):
    return mask.filter(ImageFilter.GaussianBlur(radius * SS))


def paint(base, color, mask):
    """Composite a solid colour through a mask onto an RGB image."""
    base.paste(flat(base.size[0] // SS, color), (0, 0), mask)


def finish(rgb_image, alpha):
    image = rgb_image.convert("RGBA")
    image.putalpha(alpha)
    return image.resize((image.size[0] // SS, image.size[1] // SS), Image.BOX)


def inner_shadow(size, inset, radius, dy, sigma, strength):
    """Soft shadow cast by the rim onto the inside (CSS inset shadow)."""
    inside = shape(size, inset, radius)
    hole = ImageChops.invert(shape(size, inset, radius, dy))
    return scale(ImageChops.multiply(blur(hole, sigma), inside), strength)


def top_light(size, inset, radius):
    """One-pixel crescent that follows the top edge."""
    return ImageChops.subtract(shape(size, inset, radius), shape(size, inset, radius, 1))


def gray(v):
    c = int(round(v * 255))
    return (c, c, c)


def surface(name, radius, top, bottom, edge=True, light=None, shadow=None, glow=None):
    """A filled piece: optional 1 px black outer edge, gradient, light, shadows."""
    size, margin, _ = SPEC[name]
    inset = 1 if edge else 0
    fill = shape(size, inset, radius - inset)
    image = flat(size, (0, 0, 0)) if edge else ramp(size, margin, top, bottom)
    image.paste(ramp(size, margin, top, bottom), (0, 0), fill)
    if glow:      # warm glow from the rim inwards
        color, sigma, strength = glow
        paint(image, color, inner_shadow(size, inset, radius - inset, 0, sigma, strength))
    if shadow:    # dark inner shadow from the top
        dy, sigma, strength = shadow
        paint(image, (0, 0, 0), inner_shadow(size, inset, radius - inset, dy, sigma, strength))
    if light:
        color, strength = light
        paint(image, color, scale(top_light(size, inset + 1, radius - inset - 1), strength))
    return finish(image, shape(size, 0, radius))


def rim(name, radius, inset):
    size = SPEC[name][0]
    ring = ImageChops.subtract(shape(size, inset, radius - inset),
                               shape(size, inset + 1, radius - inset - 1))
    return finish(flat(size, (255, 255, 255)), ring)


def glow():
    size, _, outset = SPEC["glow"]
    body = shape(size, outset, 6)
    halo = blur(body, 5.0)
    ring = blur(ImageChops.subtract(shape(size, outset - 2, 8), shape(size, outset + 1, 5)), 0.6)
    return finish(flat(size, (255, 255, 255)), ImageChops.lighter(halo, scale(ring, 0.9)))


def drop_shadow():
    size, _, outset = SPEC["shadow"]
    return finish(flat(size, (0, 0, 0)), scale(blur(shape(size, outset, 8, 5), 7.0), 0.75))


def stroke_glyph(lines, width):
    size = 32
    mask = Image.new("L", (size * SS, size * SS), 0)
    draw = ImageDraw.Draw(mask)
    w = int(width * SS)
    for line in lines:
        points = [(x * SS, y * SS) for x, y in line]
        draw.line(points, fill=255, width=w, joint="curve")
        for x, y in points:
            draw.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
    return finish(flat(size, (255, 255, 255)), mask)


def close():
    return stroke_glyph((((9.5, 9.5), (22.5, 22.5)), ((22.5, 9.5), (9.5, 22.5))), 2.6)


def check():
    """A white tick (tinted gold in game), drawn over a 32 px box."""
    return stroke_glyph((((8.5, 16.5), (13.5, 21.5), (23.5, 10.0)),), 3.4)


def build():
    art = {
        "window": surface("window", 8, WINDOW_TOP, WINDOW_BOTTOM, light=(TOP_LIGHT, 0.10)),
        "panel": surface("panel", 6, gray(0.88), gray(0.80), light=((255, 255, 255), 1.0)),
        "well": surface("well", 5, WELL_TOP, WELL_BOTTOM, edge=False, shadow=(1.5, 2.2, 0.80)),
        "tile": surface("tile", 3, WELL_TOP, WELL_BOTTOM, shadow=(1.0, 1.6, 0.70)),
        "button": surface("button", 5, gray(0.88), gray(0.52), edge=False,
                          light=((255, 255, 255), 0.45)),
        "button_down": surface("button_down", 5, gray(0.50), gray(0.60), edge=False,
                               shadow=(1.5, 1.6, 0.55)),
        "tab": surface("tab", 5, gray(0.92), gray(0.80), edge=False, light=((255, 255, 255), 0.5)),
        "tab_selected": surface("tab_selected", 5, BUTTON_TOP, BUTTON_BOTTOM, edge=False,
                                glow=(GOLD, 3.0, 0.30), light=(TOP_LIGHT, 0.25)),
        "rim8": rim("rim8", 8, 1), "rim6": rim("rim6", 6, 1),
        "rim5": rim("rim5", 5, 0), "rim3": rim("rim3", 3, 1),
        "glow": glow(), "shadow": drop_shadow(), "close": close(), "check": check(),
    }
    os.makedirs(OUT, exist_ok=True)
    for name, image in art.items():
        image.save(os.path.join(OUT, name + ".png"), optimize=True)
    return art


# Preview ---------------------------------------------------------------------
# Composites the pieces the way CleanSkin.lua does (same slices, insets, tints).
def tinted(image, color):
    r, g, b = [min(1.0, c) for c in color[:3]]
    a = color[3] if len(color) > 3 else 1.0
    bands = image.split()
    return Image.merge("RGBA", (bands[0].point(lambda v: int(v * r)), bands[1].point(lambda v: int(v * g)),
                                bands[2].point(lambda v: int(v * b)), bands[3].point(lambda v: int(v * a))))


def nine(canvas, art, name, x, y, w, h, color=(1, 1, 1, 1), hollow=False, add=False):
    size, margin, outset = SPEC[name]
    image = tinted(art[name], color)
    x, y, w, h = x - outset, y - outset, w + 2 * outset, h + 2 * outset
    m = int(min(margin, w // 2, h // 2))
    xs = ((0, m, 0, margin), (m, w - 2 * m, margin, size - margin), (w - m, m, size - margin, size))
    ys = ((0, m, 0, margin), (m, h - 2 * m, margin, size - margin), (h - m, m, size - margin, size))
    for row, (dy, dh, v0, v1) in enumerate(ys):
        for col, (dx, dw, u0, u1) in enumerate(xs):
            if dw <= 0 or dh <= 0 or (hollow and row == 1 and col == 1):
                continue
            piece = image.crop((u0, v0, u1, v1)).resize((dw, dh), Image.BILINEAR)
            if add:  # additive blend (the hover lift)
                region = canvas.crop((x + dx, y + dy, x + dx + dw, y + dy + dh))
                rgb_ = Image.composite(piece, Image.new("RGBA", piece.size, (0, 0, 0, 0)), piece.split()[3])
                lit = ImageChops.add(region.convert("RGB"), rgb_.convert("RGB"))
                canvas.paste(lit.convert("RGBA"), (x + dx, y + dy), piece.split()[3])
            else:
                canvas.alpha_composite(piece, (x + dx, y + dy))


def hexc(hex_, alpha=1.0):
    return tuple(c / 255.0 for c in rgb(hex_)) + (alpha,)


def lift(color, k, shade=1.0):
    top = max(color[0], color[1], color[2], 0.001)
    k = min(k, 1 / top) * shade
    return (color[0] * k, color[1] * k, color[2] * k, color[3])


def preview(art, path):
    """A mock of the settings window (Players > Names) with every role."""
    W, H = 980, 680
    canvas = Image.new("RGBA", (W, H), rgb("0B0806") + (255,))
    draw = ImageDraw.Draw(canvas)

    def font(size, bold=False):
        names = ("frizqt__.ttf", "georgiab.ttf" if bold else "georgia.ttf", "segoeui.ttf", "arial.ttf")
        for name in names:
            try:
                return ImageFont.truetype(name, size)
            except OSError:
                pass
        return ImageFont.load_default()

    def text(x, y, value, color, size=12, anchor="la", bold=False):
        draw.text((x, y), value, fill=rgb(color), font=font(size, bold), anchor=anchor)

    gold, line, border, strong = hexc("F2CC6B"), hexc("4A3620"), hexc("5A4326"), hexc("7A5C2E")
    raised, panel, tab_fill = hexc("2A1D11"), hexc("1C130C"), hexc("150E09")
    hover_rim = (0.780, 0.620, 0.300, 1)

    def hover(x, y, w, h, rim_=hover_rim):
        nine(canvas, art, "button", x, y, w, h, (0.16, 0.11, 0.05, 1), add=True)
        nine(canvas, art, "rim5", x, y, w, h, rim_, hollow=True)

    def button(x, y, w, h, label, state="normal", kind=None):
        if kind == "primary":
            shade = {"pressed": 0.80, "disabled": 0.55}.get(state, 1.0)
            nine(canvas, art, "tab_selected", x, y, w, h, (shade, shade, shade, 1))
            nine(canvas, art, "rim5", x, y, w, h, gold, hollow=True)
            if state == "hover":
                nine(canvas, art, "glow", x, y, w, h, hexc("F2CC6B", 0.35), hollow=True)
                hover(x, y, w, h, gold)
            text(x + w // 2, y + h // 2, label, "FFE7A6", 12, "mm")
            return
        if state == "selected":
            nine(canvas, art, "glow", x, y, w, h, hexc("F2CC6B", 0.6), hollow=True)
            nine(canvas, art, "tab_selected", x, y, w, h)
            nine(canvas, art, "rim5", x, y, w, h, gold, hollow=True)
            text(x + w // 2, y + h // 2, label, "FFE7A6", 12, "mm")
            return
        shade = 0.6 if state == "disabled" else 1.0
        nine(canvas, art, "button_down" if state == "pressed" else "button", x, y, w, h, lift(raised, 1 / 0.70, shade))
        rim_ = gold if state == "pressed" else border
        nine(canvas, art, "rim5", x, y, w, h, rim_ if state != "disabled" else hexc("5A4326", 0.5), hollow=True)
        if state == "hover":
            hover(x, y, w, h)
        text(x + w // 2, y + h // 2, label, "8F7D60" if state == "disabled" else "F0E2C4", 12, "mm")

    def checkbox(x, y, label, checked, size=24, inset=3, hovered=False):
        bx, by, bw = x + inset, y + inset, size - 2 * inset
        nine(canvas, art, "tile", bx, by, bw, bw)
        nine(canvas, art, "rim3", bx, by, bw, bw, gold if checked else border, hollow=True)
        if hovered and not checked:
            nine(canvas, art, "rim5", bx, by, bw, bw, hover_rim, hollow=True)
        if checked:
            tick = tinted(art["check"], gold).resize((bw + 4, bw + 4), Image.LANCZOS)
            canvas.alpha_composite(tick, (bx - 2, by - 2))
        if label:
            text(x + size + 2, y + size // 2, label, "FFFFFF", 12, "lm")

    def card(x, y, w, h, title):
        nine(canvas, art, "panel", x, y, w, h, lift(panel, 1 / 0.84))
        nine(canvas, art, "rim6", x, y, w, h, line, hollow=True)
        text(x + 14, y + 11, title, "FFD100", 13)

    def seg(x, y, w, labels, picked, hovered=None, cell_widths=None):
        nine(canvas, art, "well", x, y, w, 22)
        nine(canvas, art, "rim5", x, y, w, 22, line, hollow=True)
        widths = cell_widths or [w // len(labels)] * len(labels)
        widths[-1] = w - sum(widths[:-1])
        cx = x
        for i, label in enumerate(labels):
            cw = widths[i]
            if i > 0:
                draw.line((cx, y + 4, cx, y + 17), fill=(0x6E, 0x52, 0x2E))
            if i == picked:
                nine(canvas, art, "glow", cx + 2, y + 2, cw - 4, 18, hexc("F2CC6B", 0.45), hollow=True)
                nine(canvas, art, "tab_selected", cx + 2, y + 2, cw - 4, 18)
                nine(canvas, art, "rim5", cx + 2, y + 2, cw - 4, 18, gold, hollow=True)
            elif i == hovered:
                hover(cx + 2, y + 2, cw - 4, 18)
            text(cx + cw // 2, y + 11, label, "FFE7A6" if i == picked else "F0E2C4", 12, "mm")
            cx += cw

    def stepper(x, y, value, vw=44):
        seg(x, y, 48 + vw, ["-", "", "+"], None, cell_widths=[24, vw, 24])
        text(x + 24 + vw // 2, y + 11, value, "FFFFFF", 12, "mm")

    # Window: drop shadow, gradient, rim (CleanSkin WINDOW_INSET 6, 8, 4, 3).
    fx, fy, fw, fh = 40, 30, 860, 600
    wx, wy, ww, wh = fx + 6, fy + 8, fw - 10, fh - 11
    nine(canvas, art, "shadow", wx, wy, ww, wh)
    nine(canvas, art, "window", wx, wy, ww, wh)
    nine(canvas, art, "rim8", wx, wy, ww, wh, strong, hollow=True)
    text(fx + fw // 2, fy + 27, "Forever Names", "FFF3D6", 17, "mm")
    text(fx + fw - 40, fy + 20, "v1.26.0", "808080", 10, "ra")
    # Close: the cross alone at rest.
    cross = tinted(art["close"], hexc("D9C7A3")).resize((13, 13), Image.LANCZOS)
    canvas.alpha_composite(cross, (wx + ww - 6 - 20 + 4, wy + 8 + 4))

    # Side tabs (outside the right edge), the first one picked.
    tx = fx + fw - 4
    icons = (("E6C46A", "6E4A1C"), ("C95A4A", "4A1410"), ("E8C35A", "7A5A10"), ("9FB4D8", "33456E"))
    for i, pair in enumerate(icons):
        ty = fy + 40 + i * 47
        x0, y0, w0, h0 = tx, ty + 3, 31, 39
        if i == 0:
            nine(canvas, art, "glow", x0, y0, w0, h0, hexc("F2CC6B", 0.6), hollow=True)
            nine(canvas, art, "tab_selected", x0, y0, w0, h0)
            nine(canvas, art, "rim5", x0, y0, w0, h0, gold, hollow=True)
        else:
            nine(canvas, art, "button", x0, y0, w0, h0, lift(raised, 1 / 0.70))
            nine(canvas, art, "rim5", x0, y0, w0, h0, border if i != 2 else hover_rim, hollow=True)
        a, b = rgb(pair[0]), rgb(pair[1])
        icon = Image.new("RGB", (25, 25))
        icon.putdata([tuple(int(a[k] + (b[k] - a[k]) * (px + py) / 48.0) for k in range(3))
                      for py in range(25) for px in range(25)])
        canvas.paste(icon, (x0 + 3, y0 + 7))

    # Page header: title, view tabs, master switch.
    cx, cy = fx + 26, fy + 42
    text(cx + 4, cy + 9, "Players", "FFD100", 17)
    tab_x = cx + 4 + 70 + 20
    for i, label in enumerate(("Names", "Icons & health")):
        w = 16 + len(label) * 7
        if i == 0:
            nine(canvas, art, "glow", tab_x + 2, cy + 9, w - 4, 24, hexc("F2CC6B", 0.6), hollow=True)
            nine(canvas, art, "tab_selected", tab_x + 2, cy + 9, w - 4, 24)
            nine(canvas, art, "rim5", tab_x + 2, cy + 9, w - 4, 24, gold, hollow=True)
        else:
            nine(canvas, art, "tab", tab_x + 2, cy + 9, w - 4, 24, lift(tab_fill, 1.12))
            nine(canvas, art, "rim5", tab_x + 2, cy + 9, w - 4, 24, border, hollow=True)
        text(tab_x + w // 2, cy + 21, label, "FFE7A6" if i == 0 else "B8A584", 13, "mm")
        tab_x += w + 4
    checkbox(cx + 810 - 260, cy + 8, "Custom names for friendly players", True)
    draw.line((cx, cy + 36, cx + 812, cy + 36), fill=(0x56, 0x40, 0x22))

    # Preview strip: an inset well.
    py = cy + 46
    nine(canvas, art, "well", cx, py, 810, 80)
    nine(canvas, art, "rim5", cx, py, 810, 80, hexc("3A2A18"), hollow=True)
    text(cx + 8, py + 5, "PREVIEW", "8F7D60", 9)
    for i, (name, color, guild, caption) in enumerate((
            ("Aerynwen", "8787ED", "<Dawnwatch>", "In your group and guild, hurt · 8 yd"),
            ("Stranger", "C79C6E", "", "Someone you don't know · 20 yd"),
            ("Lysandre", "3FC7EB", "", "Your target, a friend · 38 yd"))):
        sx = cx + i * 270 + 135
        text(sx, py + 30, name, color, 14, "mm")
        if guild:
            text(sx, py + 46, guild, "EDE6D4", 10, "mm")
        text(sx, py + 70, caption, "7F7F7F", 10, "mm")

    # Two columns of cards.
    top = py + 88
    left, right = cx, cx + 410
    card(left, top, 400, 156, "Name")
    seg(left + 150, top + 35, 236, ["Class", "Custom", "White"], 0, hovered=2)
    text(left + 14, top + 46, "Color", "FFFFFF", 12, "lm")
    text(left + 14, top + 74, "Size", "FFFFFF", 12, "lm")
    stepper(left + 150, top + 63, "14")
    button(left + 150 + 98, top + 63, 46, 22, "Auto", "selected")
    checkbox(left + 10, top + 92, "Show level", True)
    checkbox(left + 10, top + 120, "Title", False, hovered=True)
    card(left, top + 166, 400, 120, "Strangers")
    text(left + 14, top + 166 + 46, "Name", "FFFFFF", 12, "lm")
    seg(left + 150, top + 166 + 35, 236, ["Stranger", "Race", "Race & class"], 1)
    checkbox(left + 10, top + 166 + 62, "Hide guild", False)
    button(left + 14, top + 166 + 90, 120, 22, "Reset colors")
    button(left + 140, top + 166 + 90, 90, 22, "Pressed", "pressed")
    button(left + 236, top + 166 + 90, 60, 22, "Off", "disabled")

    card(right, top, 400, 112, "Guild line")
    checkbox(right + 10, top + 34, "Guild name", True)
    checkbox(right + 140, top + 34, "Rank", False)
    text(right + 14, top + 74, "Size", "FFFFFF", 12, "lm")
    stepper(right + 150, top + 63, "10")
    card(right, top + 122, 400, 164, "Look")
    text(right + 14, top + 122 + 46, "Theme", "FFFFFF", 12, "lm")
    seg(right + 150, top + 122 + 35, 236, ["Legacy", "Clean Forever"], 1, cell_widths=[90, 146])
    # A color popover over the card: window, swatches, primary Done.
    ox, oy, ow, oh = right + 80, top + 122 + 66, 340, 156
    pwx, pwy, pww, pwh = ox + 6, oy + 8, ow - 10, oh - 11
    nine(canvas, art, "shadow", pwx, pwy, pww, pwh)
    nine(canvas, art, "window", pwx, pwy, pww, pwh)
    nine(canvas, art, "rim8", pwx, pwy, pww, pwh, strong, hollow=True)
    text(ox + ow // 2, oy + 26, "Choose a color", "FFF3D6", 13, "mm")
    canvas.alpha_composite(cross, (pwx + pww - 26 + 4, pwy + 12))
    swatches = ("FFD100", "40C040", "3FC7EB", "C41E3A", "F48CBA", "FFFFFF")
    for i, hx in enumerate(swatches):
        bx = ox + 22 + i * 50
        button(bx, oy + 42, 44, 22, "", "selected" if i == 0 else "normal")
        draw.rectangle((bx + 6, oy + 48, bx + 37, oy + 57), fill=rgb(hx))
    button(ox + 76, oy + 106, 78, 22, "Wheel...", "hover")
    button(ox + 162, oy + 106, 76, 22, "Cancel")
    button(ox + 244, oy + 106, 76, 22, "Done", kind="primary")

    # Footer.
    checkbox(fx + 22, fy + fh - 40, "Enable Forever Names", True, size=26, inset=4)
    button(fx + fw - 18 - 100, fy + fh - 38, 100, 24, "Close")
    button(fx + fw - 126 - 90, fy + fh - 38, 90, 24, "Journal")
    button(fx + fw - 126 - 184, fy + fh - 38, 90, 24, "Names", "disabled")

    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    canvas = canvas.convert("RGB")
    canvas.save(path)
    root, ext = os.path.splitext(path)
    canvas.resize((W * 2, H * 2), Image.BICUBIC).save(root + "@2x" + ext)


if __name__ == "__main__":
    pieces = build()
    print("wrote %d images to %s" % (len(pieces), os.path.normpath(OUT)))
    if "--preview" in sys.argv:
        target = sys.argv[sys.argv.index("--preview") + 1]
        preview(pieces, target)
        print("preview " + target)
