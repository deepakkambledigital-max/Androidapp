#!/usr/bin/env python3
"""Generate Rohit Properties brand assets (icons, splash, notification icon).

The gold "R + towers" mark is drawn from code so every size stays sharp.
Requires: pillow  (pip install pillow)
Run from the project root:  python3 tool/generate_brand_assets.py
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONTS = ROOT / "assets" / "fonts"
RES = ROOT / "android" / "app" / "src" / "main" / "res"
IMAGES = ROOT / "assets" / "images"
NAVY = (10, 25, 49, 255)

GOLD_STOPS = [
    (0.00, (255, 246, 200)),
    (0.28, (255, 215, 0)),
    (0.62, (212, 175, 55)),
    (1.00, (156, 114, 28)),
]
R_STOPS = [
    (0.00, (255, 244, 194)),
    (0.42, (255, 215, 0)),
    (1.00, (188, 144, 34)),
]


def font(name: str, size: int, weight: int | None = None) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(str(FONTS / name), size)
    if weight is not None:
        try:
            f.set_variation_by_axes([weight])
        except Exception:
            pass
    return f


def lerp_color(stops, t):
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]
        p1, c1 = stops[i + 1]
        if t <= p1 or i == len(stops) - 2:
            local = 0 if p1 == p0 else max(0.0, min(1.0, (t - p0) / (p1 - p0)))
            return tuple(int(c0[k] + (c1[k] - c0[k]) * local) for k in range(3))
    return stops[-1][1]


def vgradient(size, stops):
    w, h = size
    strip = Image.new("RGB", (1, h))
    px = strip.load()
    for y in range(h):
        px[0, y] = lerp_color(stops, y / max(1, h - 1))
    return strip.resize((w, h))


def fill_mask(canvas, mask, stops, shade=1.0):
    grad = vgradient(canvas.size, stops)
    if shade != 1.0:
        grad = grad.point(lambda v: max(0, min(255, int(v * shade))))
    canvas.paste(grad, (0, 0), mask)


def text_mask(text, fnt, spacing=0):
    dummy = ImageDraw.Draw(Image.new("L", (10, 10)))
    widths = [dummy.textlength(ch, font=fnt) for ch in text]
    asc, desc = fnt.getmetrics()
    w = int(sum(widths) + spacing * max(0, len(text) - 1)) + 8
    img = Image.new("L", (w, asc + desc + 8), 0)
    d = ImageDraw.Draw(img)
    x = 4
    for ch, cw in zip(text, widths):
        d.text((x, 2), ch, font=fnt, fill=255)
        x += cw + spacing
    return img.crop(img.getbbox())


def draw_r_mask(height):
    """Return an L mask of the serif R fitted to `height` px."""
    f = font("PlayfairDisplay-Bold.ttf", int(height * 1.7), 700)
    tmp = Image.new("L", (int(height * 2.0), int(height * 2.2)), 0)
    ImageDraw.Draw(tmp).text((20, 20), "R", font=f, fill=255)
    crop = tmp.crop(tmp.getbbox())
    scale = height / crop.height
    return crop.resize((max(1, int(crop.width * scale)), height), Image.Resampling.LANCZOS)


def draw_mark(height=600, silhouette=False):
    """Draw the R + towers mark. Returns tightly cropped RGBA image."""
    ss = 2
    r_height = int(height * 0.69)
    baseline = int(height * 0.93)
    r = draw_r_mask(r_height * ss)
    r_x = int(height * 0.035) * ss
    r_y = baseline * ss - r.height
    mark_w = r_x + r.width + int(height * 0.055) + int(height * 0.76) + int(height * 0.04)
    W, H = mark_w, height * ss
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bx = r_x + r.width + int(height * 0.055)
    unit = height / 640.0  # geometry below is authored for a 640px-tall mark
    base = baseline * ss
    top = base - int(590 * unit * ss)

    def P(x, y):
        return (int(bx + x * unit * ss), int(top + y * unit * ss))

    def rect_mask(points):
        m = Image.new("L", (W, H), 0)
        ImageDraw.Draw(m).polygon(points, fill=255)
        return m

    if silhouette:
        white = Image.new("RGBA", (W, H), (255, 255, 255, 0))
        rm = Image.new("L", (W, H), 0)
        rm.paste(r, (r_x, r_y))
        white.putalpha(rm)
        canvas = Image.alpha_composite(canvas, white)
        face_alpha = 255
        win_alpha = 0
    else:
        rm = Image.new("L", (W, H), 0)
        rm.paste(r, (r_x, r_y))
        fill_mask(canvas, rm, R_STOPS)
        face_alpha = 255
        win_alpha = 255

    def face(points, shade=1.0):
        nonlocal canvas
        m = rect_mask([P(x, y) for x, y in points])
        if silhouette:
            layer = Image.new("RGBA", (W, H), (255, 255, 255, 0))
            layer.putalpha(m)
            canvas = Image.alpha_composite(canvas, layer)
        else:
            fill_mask(canvas, m, GOLD_STOPS, shade)

    def window(x0, y0, x1, y1):
        nonlocal canvas
        m = rect_mask([P(x0, y0), P(x1, y0), P(x1, y1), P(x0, y1)])
        if silhouette:
            a = canvas.getchannel("A")
            cut = Image.new("L", (W, H), 0)
            ImageDraw.Draw(cut).rectangle([P(x0, y0), P(x1, y1)], fill=255)
            canvas.putalpha(Image.composite(Image.new("L", (W, H), 0), a, cut))
        else:
            navy = Image.new("RGBA", (W, H), (10, 25, 49, 235))
            canvas.paste(navy, (0, 0), m)

    # Side wings first, central tower in front.
    face([(0, 255), (138, 198), (138, 575), (0, 575)], 1.0)
    face([(138, 198), (154, 210), (154, 575), (138, 575)], 0.80)
    face([(262, 195), (440, 258), (440, 575), (262, 575)], 0.90)
    face([(262, 195), (280, 202), (280, 575), (262, 575)], 0.76)
    face([(132, 575), (132, 128), (204, 82), (204, 575)], 1.04)
    face([(204, 82), (272, 106), (272, 575), (204, 575)], 0.82)
    # Roof highlights + ground plinth.
    face([(132, 128), (204, 82), (204, 93), (132, 139)], 1.12)
    face([(-16, 575), (452, 575), (452, 590), (-16, 590)], 0.72)

    if win_alpha:
        # Left wing windows
        for x0, x1, start in ((24, 45, 288), (86, 107, 270)):
            for row in range(8):
                y = start + row * 35
                window(x0, y, x1, y + 19)
        # Right wing windows
        for x0, x1, start in ((296, 318, 248), (358, 380, 268)):
            for row in range(9):
                y = start + row * 34
                window(x0, y, x1, y + 18)
        # Centre tower windows (two columns on each face)
        for x0, x1 in ((148, 171), (181, 195)):
            for row in range(13):
                y = 142 + row * 32
                window(x0, y, x1, y + 18)
        for x0, x1 in ((213, 232), (241, 260)):
            for row in range(13):
                y = 134 + row * 32
                window(x0, y, x1, y + 18)

    canvas = canvas.resize((W // ss, H // ss), Image.Resampling.LANCZOS)
    return canvas.crop(canvas.getbbox())


def put_centered(canvas, img, cx, cy):
    x = int(cx - img.width / 2)
    y = int(cy - img.height / 2)
    canvas.alpha_composite(img, (x, y))
    return x, y


def icon_image(size=1024, mark_fraction=0.60, bg=True):
    bgimg = Image.new("RGBA", (size, size), NAVY)
    if bg:
        # Subtle royal-blue radial lift behind the mark.
        glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        d = ImageDraw.Draw(glow)
        for i in range(18, 0, -1):
            r = int(size * (0.60 * i / 18))
            a = int(26 * (1 - i / 18) ** 1.4)
            d.ellipse([size // 2 - r, int(size * 0.46) - r, size // 2 + r, int(size * 0.46) + r],
                      fill=(21, 62, 117, a))
        bgimg = Image.alpha_composite(bgimg, glow)
    mark = draw_mark(int(size * 0.90))
    mw = int(size * mark_fraction if bg else size * mark_fraction)
    mh = int(mark.height * mw / mark.width)
    mark = mark.resize((mw, mh), Image.Resampling.LANCZOS)
    put_centered(bgimg, mark, size // 2, int(size * (0.50 if bg else 0.50)))
    return bgimg


def lockup_image(size=1024, bg=True, compact=False):
    canvas = Image.new("RGBA", (size, size), NAVY if bg else (0, 0, 0, 0))
    mark = draw_mark(int(size * 0.86))
    mw = int(size * 0.615)
    mark = mark.resize((mw, int(mark.height * mw / mark.width)), Image.Resampling.LANCZOS)

    f_title = font("Poppins-Bold.ttf", int(size * 0.064))
    f_sub = font("Poppins-SemiBold.ttf", int(size * 0.029))
    t_mask = text_mask("ROHIT PROPERTIES", f_title, spacing=int(size * 0.0042))
    s_mask = text_mask("PMC & PCMC", f_sub, spacing=int(size * 0.0065))
    gap1 = int(size * 0.035)
    gap2 = int(size * 0.032)
    block_h = mark.height + gap1 + t_mask.height + gap2 + s_mask.height
    top = (size - block_h) // 2 - int(size * 0.005)

    canvas.alpha_composite(mark, ((size - mark.width) // 2, top))
    y_title = top + mark.height + gap1
    title_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    title_mask_full = Image.new("L", (size, size), 0)
    title_mask_full.paste(t_mask, ((size - t_mask.width) // 2, y_title))
    grad = vgradient((size, size), [(0, (255, 243, 190)), (0.5, (255, 215, 0)), (1, (212, 175, 55))]).convert("RGBA")
    if bg:
        canvas.paste(grad, (0, 0), title_mask_full)
    else:
        layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        layer.paste(grad, (0, 0), title_mask_full)
        canvas = Image.alpha_composite(canvas, layer)
    y_sub = y_title + t_mask.height + gap2
    sub_mask_full = Image.new("L", (size, size), 0)
    sub_mask_full.paste(s_mask, ((size - s_mask.width) // 2, y_sub))
    sub_color = Image.new("RGBA", (size, size), (235, 197, 92, 255))
    sub_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sub_layer.paste(sub_color, (0, 0), sub_mask_full)
    canvas = Image.alpha_composite(canvas, sub_layer)
    return canvas


def save(img, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, optimize=True)
    print("wrote", path.relative_to(ROOT))


def main():
    app_icon = icon_image(1024, 0.62, True)
    save(app_icon, IMAGES / "app_icon.png")
    save(app_icon.resize((512, 512), Image.Resampling.LANCZOS), IMAGES / "play_store_icon_512.png")

    mark = draw_mark(900)
    save(mark, IMAGES / "logo_mark.png")
    save(lockup_image(1024, bg=True), IMAGES / "splash_logo.png")

    # Legacy launcher icons
    for dpi, px in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        icon = app_icon.resize((px, px), Image.Resampling.LANCZOS)
        save(icon, RES / f"mipmap-{dpi}" / "ic_launcher.png")
        save(icon, RES / f"mipmap-{dpi}" / "ic_launcher_round.png")

    # Adaptive icon foreground (content inside the 66dp safe zone of 108dp)
    for dpi, px in (("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)):
        fg = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        fg_mark = mark.copy()
        mw = int(px * 0.51)
        fg_mark = fg_mark.resize((mw, int(fg_mark.height * mw / fg_mark.width)), Image.Resampling.LANCZOS)
        put_centered(fg, fg_mark, px // 2, px // 2)
        save(fg, RES / f"mipmap-{dpi}" / "ic_launcher_foreground.png")

    # Native splash lockup (transparent; window background is navy)
    splash = lockup_image(1024, bg=False)
    for dpi, px in (("mdpi", 250), ("hdpi", 375), ("xhdpi", 500), ("xxhdpi", 750), ("xxxhdpi", 1000)):
        save(splash.resize((px, px), Image.Resampling.LANCZOS), RES / f"drawable-{dpi}" / "splash_logo.png")

    # Monochrome notification icon
    notif = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    nm = draw_mark(400, silhouette=True)
    nm = nm.resize((88, int(nm.height * 88 / nm.width)), Image.Resampling.LANCZOS)
    put_centered(notif, nm, 48, 46)
    save(notif, RES / "drawable-xxxhdpi" / "ic_notification.png")
    for dpi in ("mdpi", "hdpi", "xhdpi", "xxhdpi"):
        (RES / f"drawable-{dpi}" / "ic_notification.png").write_bytes((RES / "drawable-xxxhdpi" / "ic_notification.png").read_bytes())


if __name__ == "__main__":
    main()
