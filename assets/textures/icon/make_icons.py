"""Three game icon options for Dusk & Dawn (512x512 PNGs) and a sheet that shows each at
512 and at 150 px (the size Roblox shows in lists), so the owner can pick one.
Run: python -I make_icons.py  ->  icon_a.png, icon_b.png, icon_c.png, icon_sheet.png here."""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = 1024  # drawn at 2x, saved at 512
HERE = os.path.dirname(os.path.abspath(__file__))
GOLD, EMBER, CYAN, NAVY, INK = (255, 200, 70), (240, 120, 45), (80, 225, 255), (14, 24, 64), (12, 14, 28)


def lerp(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def background(split=0.0):
    """Day (gold to ember) above the diagonal, Night (navy) below, with stars."""
    img = Image.new("RGB", (S, S))
    px = img.load()
    for y in range(S):
        for x in range(S):
            d = (x + y) / S - 1.0 - split  # < 0 is day
            if d < 0:
                px[x, y] = lerp((255, 226, 130), EMBER, (x + y) / S)
            else:
                px[x, y] = lerp((30, 46, 104), (6, 9, 26), d)
    d = ImageDraw.Draw(img)
    rng = random.Random(3)
    for _ in range(90):
        x, y = rng.randrange(S), rng.randrange(S)
        if (x + y) / S - 1.0 - split > 0.08:
            r = rng.choice([2, 2, 3, 4])
            d.ellipse((x - r, y - r, x + r, y + r), fill=(225, 238, 255))
    return img


def glow(img, draw_fn, color, blur, strength=255):
    """Paints a blurred copy of the shape drawn by draw_fn(ImageDraw) in color."""
    mask = Image.new("L", (S, S), 0)
    draw_fn(ImageDraw.Draw(mask))
    mask = mask.filter(ImageFilter.GaussianBlur(blur)).point(lambda v: min(255, v * strength // 255))
    return Image.composite(Image.new("RGB", (S, S), color), img, mask)


def portal(img, cx, cy, rx, ry, color):
    box = (cx - rx, cy - ry, cx + rx, cy + ry)
    img = glow(img, lambda d: d.ellipse(box, outline=255, width=60), color, 40)
    inner = Image.new("L", (S, S), 0)
    ImageDraw.Draw(inner).ellipse(box, fill=150)
    img = Image.composite(Image.new("RGB", (S, S), lerp(color, (255, 255, 255), 0.5)), img, inner.filter(ImageFilter.GaussianBlur(30)))
    d = ImageDraw.Draw(img)
    d.ellipse((box[0] - 16, box[1] - 16, box[2] + 16, box[3] + 16), outline=INK, width=8)  # reads on gold
    d.ellipse(box, outline=lerp(color, (255, 255, 255), 0.6), width=26)
    d.ellipse((box[0] + 13, box[1] + 13, box[2] - 13, box[3] - 13), outline=lerp(color, INK, 0.35), width=6)
    return img


def rect(cx, cy, w, h, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    pts = []
    for dx, dy in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)):
        pts.append((cx + dx * c - dy * s, cy + dx * s + dy * c))
    return pts


def leaper(d, x, y, k):
    """A blocky figure mid-leap, facing right, pointing a portal gun forward. k = scale."""
    d.polygon(rect(x, y, 86 * k, 120 * k, 18), fill=255)  # torso
    d.polygon(rect(x + 26 * k, y - 104 * k, 72 * k, 72 * k, 12), fill=255)  # head
    d.polygon(rect(x + 70 * k, y - 30 * k, 110 * k, 34 * k, -8), fill=255)  # front arm
    d.polygon(rect(x + 140 * k, y - 44 * k, 70 * k, 44 * k, -8), fill=255)  # gun
    d.polygon(rect(x - 52 * k, y - 10 * k, 34 * k, 104 * k, 60), fill=255)  # back arm
    d.polygon(rect(x + 30 * k, y + 104 * k, 38 * k, 112 * k, -35), fill=255)  # front leg
    d.polygon(rect(x - 40 * k, y + 92 * k, 38 * k, 112 * k, 55), fill=255)  # back leg


def figure(img, x, y, k, rim):
    img = glow(img, lambda d: leaper(d, x, y, k), rim, 16)
    mask = Image.new("L", (S, S), 0)
    leaper(ImageDraw.Draw(mask), x, y, k)
    return Image.composite(Image.new("RGB", (S, S), INK), img, mask)


def font(size):
    for f in ("seguibl.ttf", "ariblk.ttf", "arialbd.ttf"):
        p = os.path.join("C:/Windows/Fonts", f)
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def title(img, text, y, size, fill=(255, 228, 120)):
    d = ImageDraw.Draw(img)
    f = font(size)
    w = d.textlength(text, font=f)
    x = (S - w) / 2
    d.text((x, y), text, font=f, fill=fill, stroke_width=14, stroke_fill=INK)
    return img


def option_a():
    """Portal Leap: a figure jumps from a gold Day portal into a cyan Night portal."""
    img = background()
    img = portal(img, 250, 420, 150, 250, GOLD)
    img = portal(img, 790, 560, 150, 250, CYAN)
    trail = lambda d: d.line([(330, 520), (430, 470), (520, 470)], fill=255, width=40)
    img = glow(img, trail, (255, 250, 220), 25)
    img = figure(img, 520, 470, 1.25, (255, 245, 200))
    return title(img, "DUSK & DAWN", 830, 118)


def option_b():
    """Eclipse: a big half-sun half-moon inside a portal ring, title stacked large."""
    img = background()
    cx, cy, R = S // 2, 400, 300
    box = (cx - R, cy - R, cx + R, cy + R)
    img = glow(img, lambda d: d.ellipse(box, fill=255), (255, 236, 170), 70, 200)
    d = ImageDraw.Draw(img)
    for k in range(13):
        a = math.radians(135 + k * 15)
        d.line((cx + math.cos(a) * (R + 30), cy + math.sin(a) * (R + 30), cx + math.cos(a) * (R + 110), cy + math.sin(a) * (R + 110)), fill=(255, 246, 200), width=22)
    d.pieslice(box, 135, 315, fill=GOLD)
    d.pieslice(box, 315, 135, fill=NAVY)
    d.ellipse((cx + 10, cy + 10 - 120, cx + 230, cy + 230 - 120), fill=(220, 242, 255))
    d.ellipse((cx + 70, cy - 150, cx + 290, cy + 70), fill=NAVY)
    d.ellipse((cx - 200, cy - 200, cx - 40, cy - 40), fill=(255, 240, 160))
    d.arc(box, 135, 315, fill=(255, 250, 225), width=40)
    d.arc(box, 315, 135, fill=CYAN, width=40)
    img = title(img, "DUSK", 700, 150)
    return title(img, "& DAWN", 850, 130, fill=(150, 235, 255))


def option_c():
    """Cube Run: a glowing cube flies out of a Day portal toward a Night portal."""
    img = background(split=0.0)
    img = portal(img, 230, 300, 130, 210, GOLD)
    img = portal(img, 800, 640, 130, 210, CYAN)
    for i, t in enumerate((0.15, 0.3, 0.45)):  # motion trail
        x, y = 280 + 400 * t, 340 + 260 * t
        s = 40 + 40 * t
        img = glow(img, lambda d, x=x, y=y, s=s: d.rectangle((x - s, y - s, x + s, y + s), fill=255), (255, 240, 190), 20, 120 + 40 * i)
    cube = rect(560, 520, 210, 210, 20)
    img = glow(img, lambda d: d.polygon(cube, fill=255), (255, 250, 220), 40)
    d = ImageDraw.Draw(img)
    d.polygon(cube, fill=(255, 214, 90), outline=INK, width=14)
    d.polygon(rect(560, 520, 110, 110, 20), fill=(120, 230, 255))
    return title(img, "DUSK & DAWN", 830, 118)


def main():
    outs = []
    for name, fn in (("a", option_a), ("b", option_b), ("c", option_c)):
        img = fn().resize((512, 512), Image.LANCZOS)
        path = os.path.join(HERE, f"icon_{name}.png")
        img.save(path)
        outs.append(img)
        print(path)
    sheet = Image.new("RGB", (3 * 540 + 20, 540 + 190), (24, 26, 34))
    d = ImageDraw.Draw(sheet)
    for i, img in enumerate(outs):
        x = 20 + i * 540
        sheet.paste(img, (x, 20))
        sheet.paste(img.resize((150, 150), Image.LANCZOS), (x, 550))
        d.text((x + 170, 600), "ABC"[i], font=font(80), fill=(240, 240, 240))
    sheet.save(os.path.join(HERE, "icon_sheet.png"))
    print(os.path.join(HERE, "icon_sheet.png"))


if __name__ == "__main__":
    main()
