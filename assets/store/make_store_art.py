"""Store art for Dusk & Dawn: game pass and developer product icons (512x512) and 16:9 page
thumbnails (1920x1080), in the game icon's style (assets/textures/make_icon.py): gold Day top
left, navy Night bottom right, a portal ring, no purple.
Run: python -I make_store_art.py  ->  PNGs in assets/store/out (thumbnails read the Studio shots in
assets/store/shots: Play with CoreGui and the HUD hidden, a Scriptable camera)."""
import math
import os
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
SHOTS = os.path.join(HERE, "shots")
S = 1024  # icons are drawn at 2x and scaled to 512

GOLD = (255, 200, 61)
EMBER = (224, 122, 46)
CREAM = (255, 244, 214)
NAVY = (18, 30, 70)
CYAN = (92, 225, 230)
SNOW = (232, 240, 255)
MINT = (143, 240, 192)
CORAL = (255, 156, 122)


def font(size):
    for f in ("seguibl.ttf", "ariblk.ttf", "arialbd.ttf"):
        p = os.path.join("C:/Windows/Fonts", f)
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def lerp(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def glow(img, mask, colour, radius):
    """Adds `colour` light shaped like `mask` (L), blurred by `radius`."""
    soft = mask.filter(ImageFilter.GaussianBlur(radius))
    return Image.composite(Image.new("RGB", img.size, colour), img, soft)


def background(seed=7):
    """The icon's split: Day gradient top left, Night bottom right, stars, a centre glow."""
    img = Image.new("RGB", (S, S))
    px = img.load()
    for y in range(S):
        for x in range(S):
            t = (x + y) / (2 * S)
            px[x, y] = lerp((255, 214, 112), EMBER, t * 2) if x + y < S else lerp((26, 40, 88), (8, 12, 32), (t - 0.5) * 2)
    d = ImageDraw.Draw(img)
    rng = random.Random(seed)
    for _ in range(60):
        x, y = rng.randrange(S), rng.randrange(S)
        if x + y > S + 80:
            r = rng.choice([2, 2, 3, 4])
            d.ellipse((x - r, y - r, x + r, y + r), fill=SNOW)
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).ellipse((S * 0.18, S * 0.18, S * 0.82, S * 0.82), fill=120)
    return glow(img, m, (255, 240, 200), 90)


def frame(img):
    """A thin gold-to-cyan frame inside the edge (Roblox rounds the corners)."""
    ring = Image.new("L", (S, S), 0)
    rd = ImageDraw.Draw(ring)
    rd.rounded_rectangle((26, 26, S - 27, S - 27), radius=96, outline=255, width=12)
    grad = Image.new("RGB", (S, S))
    gp = grad.load()
    for y in range(S):
        for x in range(S):
            gp[x, y] = GOLD if x + y < S else CYAN
    return Image.composite(grad, img, ring)


def sparkle(d, x, y, r, colour):
    """A four-point star."""
    d.polygon([(x, y - r), (x + r * 0.22, y - r * 0.22), (x + r, y), (x + r * 0.22, y + r * 0.22),
               (x, y + r), (x - r * 0.22, y + r * 0.22), (x - r, y), (x - r * 0.22, y - r * 0.22)], fill=colour)


def label(img, text, colour=CREAM, y=None, size=120):
    """Bold text with a dark shadow, centred, near the bottom."""
    d = ImageDraw.Draw(img)
    f = font(size)
    w = d.textlength(text, font=f)
    x, y = (S - w) / 2, (S - 230) if y is None else y
    for dx, dy in ((-6, 0), (6, 0), (0, -6), (0, 6), (5, 7)):
        d.text((x + dx, y + dy), text, font=f, fill=(10, 12, 26))
    d.text((x, y), text, font=f, fill=colour)


def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".png")
    img.resize((512, 512), Image.LANCZOS).save(path)
    return path


# ---------- game passes ----------

def flash_pack():
    img = background(1)
    cx, cy = S // 2, S // 2
    rays = Image.new("L", (S, S), 0)
    rd = ImageDraw.Draw(rays)
    for k in range(16):
        a = math.radians(k * 22.5)
        L = 400 if k % 2 == 0 else 270
        w = 0.09
        rd.polygon([(cx + math.cos(a - w) * 70, cy + math.sin(a - w) * 70), (cx + math.cos(a) * L, cy + math.sin(a) * L),
                    (cx + math.cos(a + w) * 70, cy + math.sin(a + w) * 70)], fill=255)
    img = glow(img, rays, (255, 250, 220), 24)
    img = Image.composite(Image.new("RGB", (S, S), (255, 248, 210)), img, rays)
    d = ImageDraw.Draw(img)
    for i, r in enumerate((210, 290, 370)):  # the Ripple flash
        d.arc((cx - r, cy - r, cx + r, cy + r), 20 + i * 30, 160 + i * 30, fill=CYAN, width=14 - i * 3)
    for k in range(6):  # the Petals flash: warm petals around the core
        a = math.radians(k * 60 + 30)
        px_, py_ = cx + math.cos(a) * 150, cy + math.sin(a) * 150
        petal = Image.new("L", (S, S), 0)
        ImageDraw.Draw(petal).ellipse((px_ - 46, py_ - 22, px_ + 46, py_ + 22), fill=255)
        petal = petal.rotate(-k * 60 - 30, center=(px_, py_))
        img = Image.composite(Image.new("RGB", (S, S), (255, 176, 120)), img, petal)
    d = ImageDraw.Draw(img)
    core = Image.new("L", (S, S), 0)
    ImageDraw.Draw(core).ellipse((cx - 95, cy - 95, cx + 95, cy + 95), fill=255)
    img = glow(img, core, (255, 255, 240), 40)
    d = ImageDraw.Draw(img)
    d.ellipse((cx - 80, cy - 80, cx + 80, cy + 80), fill=(255, 255, 245))
    rng = random.Random(3)  # the Stardust flash
    for _ in range(14):
        a, r = rng.uniform(0, 6.28), rng.uniform(230, 400)
        sparkle(d, cx + math.cos(a) * r, cy + math.sin(a) * r, rng.choice([16, 22, 30]), SNOW)
    return frame(img)


def figure_mask(scale=1.0, ox=0, oy=0):
    """A blocky avatar: head, torso, arms, legs."""
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    c = S // 2 + ox

    def box(x0, y0, x1, y1, r=18):
        d.rounded_rectangle((c + x0 * scale, oy + y0 * scale, c + x1 * scale, oy + y1 * scale), radius=r, fill=255)
    box(-70, 170, 70, 300, 30)  # head
    box(-110, 315, 110, 560)  # torso
    box(-190, 320, -122, 545)  # arms
    box(122, 320, 190, 545)
    box(-105, 570, -10, 820)  # legs
    box(10, 570, 105, 820)
    return m


def outline_tints():
    img = background(2)
    body = figure_mask()
    ring = body.filter(ImageFilter.MaxFilter(41))
    ring = ImageChops.subtract(ring, body)
    tint = Image.new("RGB", (S, S))
    tp = tint.load()
    for y in range(S):
        for x in range(S):
            t = (x + 0.6 * y) / (1.6 * S)  # three tints in slanted bands: mint, coral, snow
            tp[x, y] = MINT if t < 0.45 else (CORAL if t < 0.55 else SNOW)
    soft = ring.filter(ImageFilter.GaussianBlur(26))
    img = Image.composite(tint, img, soft)
    img = Image.composite(tint, img, ring)
    img = Image.composite(Image.new("RGB", (S, S), (16, 22, 46)), img, body)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((S // 2 - 40, 215, S // 2 - 14, 245), radius=8, fill=SNOW)  # eyes
    d.rounded_rectangle((S // 2 + 14, 215, S // 2 + 40, 245), radius=8, fill=SNOW)
    return frame(img)


def bezier(p0, p1, p2, t):
    return ((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
            (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1])


def ribbon(img, p0, p1, p2, c0, c1, width):
    layer = Image.new("RGB", (S, S))
    mask = Image.new("L", (S, S), 0)
    ld, md = ImageDraw.Draw(layer), ImageDraw.Draw(mask)
    n = 220
    for i in range(n):
        t = i / (n - 1)
        x, y = bezier(p0, p1, p2, t)
        r = 6 + width * t
        col = lerp(c1, c0, t)
        ld.ellipse((x - r, y - r, x + r, y + r), fill=col)
        md.ellipse((x - r, y - r, x + r, y + r), fill=int(70 + 185 * t))
    img = Image.composite(layer, img, mask.filter(ImageFilter.GaussianBlur(18)))
    return Image.composite(layer, img, mask)


def trails():
    img = background(3)
    head = (720, 330)
    img = ribbon(img, (110, 860), (300, 300), head, (242, 181, 58), EMBER, 66)  # Sunribbon
    img = ribbon(img, (170, 930), (520, 640), (760, 420), CYAN, (40, 120, 160), 56)  # Moondust
    img = ribbon(img, (60, 700), (240, 420), (690, 250), SNOW, CYAN, 46)  # Starlight
    d = ImageDraw.Draw(img)
    orb = Image.new("L", (S, S), 0)
    ImageDraw.Draw(orb).ellipse((head[0] - 70, head[1] - 70, head[0] + 70, head[1] + 70), fill=255)
    img = glow(img, orb, (255, 250, 230), 50)
    d = ImageDraw.Draw(img)
    d.ellipse((head[0] - 58, head[1] - 58, head[0] + 58, head[1] + 58), fill=(255, 252, 240))
    rng = random.Random(5)
    for _ in range(12):
        t = rng.uniform(0.2, 0.9)
        x, y = bezier((110, 860), (300, 300), head, t)
        sparkle(d, x + rng.uniform(-60, 60), y + rng.uniform(-60, 60), rng.choice([12, 18, 24]), SNOW)
    return frame(img)


def lantern(img, cx, cy, sc, body, trim, kind):
    """One lantern: handle, cap, glowing glass, base; `kind` adds the skin's detail."""
    flame = Image.new("L", (S, S), 0)
    ImageDraw.Draw(flame).ellipse((cx - 70 * sc, cy - 90 * sc, cx + 70 * sc, cy + 90 * sc), fill=255)
    img = glow(img, flame, (255, 214, 120), 60 * sc)
    d = ImageDraw.Draw(img)
    d.arc((cx - 55 * sc, cy - 245 * sc, cx + 55 * sc, cy - 135 * sc), 180, 360, fill=trim, width=int(16 * sc))
    d.polygon([(cx - 95 * sc, cy - 120 * sc), (cx + 95 * sc, cy - 120 * sc), (cx + 60 * sc, cy - 175 * sc), (cx - 60 * sc, cy - 175 * sc)], fill=trim)
    d.rounded_rectangle((cx - 100 * sc, cy - 125 * sc, cx + 100 * sc, cy + 125 * sc), radius=int(40 * sc), fill=body)
    d.rounded_rectangle((cx - 72 * sc, cy - 100 * sc, cx + 72 * sc, cy + 100 * sc), radius=int(30 * sc), fill=(255, 236, 170))
    d.ellipse((cx - 30 * sc, cy - 50 * sc, cx + 30 * sc, cy + 50 * sc), fill=(255, 250, 225))
    d.rounded_rectangle((cx - 110 * sc, cy + 118 * sc, cx + 110 * sc, cy + 160 * sc), radius=int(16 * sc), fill=trim)
    if kind == "paper":  # paper ribs
        for k in (-60, -20, 20, 60):
            d.line((cx - 100 * sc, cy + k * sc, cx + 100 * sc, cy + k * sc), fill=(190, 70, 40), width=int(7 * sc))
    elif kind == "sunflower":  # a ring of petals round the cap
        for k in range(10):
            a = math.radians(k * 36)
            px_, py_ = cx + math.cos(a) * 140 * sc, cy - 10 * sc + math.sin(a) * 160 * sc
            d.ellipse((px_ - 24 * sc, py_ - 24 * sc, px_ + 24 * sc, py_ + 24 * sc), fill=(255, 196, 40))
    elif kind == "clockwork":  # a gear on the glass
        gx, gy, gr = cx, cy + 10 * sc, 46 * sc
        for k in range(8):
            a = math.radians(k * 45)
            d.rectangle((gx + math.cos(a) * gr - 10 * sc, gy + math.sin(a) * gr - 10 * sc, gx + math.cos(a) * gr + 10 * sc, gy + math.sin(a) * gr + 10 * sc), fill=trim)
        d.ellipse((gx - gr, gy - gr, gx + gr, gy + gr), outline=trim, width=int(14 * sc))
        d.ellipse((gx - 12 * sc, gy - 12 * sc, gx + 12 * sc, gy + 12 * sc), fill=trim)
    return img


def lantern_skins():
    img = background(4)
    img = lantern(img, 255, 560, 0.85, (232, 96, 60), (120, 40, 30), "paper")
    img = lantern(img, 769, 560, 0.85, (70, 120, 130), (176, 132, 70), "clockwork")
    img = lantern(img, 512, 500, 1.12, (240, 170, 40), (150, 90, 20), "sunflower")
    return frame(img)


# ---------- developer products ----------

def gem(d, cx, cy, r, tint=CYAN):
    """A cut Dawn Gem: crown and pavilion facets in three cyan shades."""
    light, mid, dark = lerp(tint, (255, 255, 255), 0.55), tint, lerp(tint, (10, 40, 70), 0.45)
    top = cy - r * 0.35
    pts = [(cx - r, top), (cx - r * 0.55, cy - r * 0.8), (cx + r * 0.55, cy - r * 0.8), (cx + r, top)]
    d.polygon(pts, fill=light)
    d.polygon([(cx - r * 0.55, cy - r * 0.8), (cx - r * 0.15, top), (cx + r * 0.15, top), (cx + r * 0.55, cy - r * 0.8)], fill=(250, 255, 255))
    d.polygon([(cx - r, top), (cx, cy + r), (cx - r * 0.15, top)], fill=mid)
    d.polygon([(cx - r * 0.15, top), (cx, cy + r), (cx + r * 0.15, top)], fill=lerp(mid, (255, 255, 255), 0.25))
    d.polygon([(cx + r * 0.15, top), (cx, cy + r), (cx + r, top)], fill=dark)
    d.line(pts + [(cx, cy + r), (cx - r, top)], fill=(20, 50, 80), width=max(3, int(r * 0.05)))


def gem_pack(n_gems, amount, bonus, seed):
    img = background(seed)
    rng = random.Random(seed)
    centre = Image.new("L", (S, S), 0)
    ImageDraw.Draw(centre).ellipse((S * 0.2, S * 0.18, S * 0.8, S * 0.72), fill=200)
    img = glow(img, centre, (190, 250, 255), 70)
    d = ImageDraw.Draw(img)
    spots = [(512, 430, 190)] if n_gems == 1 else []
    if n_gems > 1:  # a pile: back row first, bigger and lower in front
        rows = {3: [(2, 150), (1, 175)], 5: [(3, 125), (2, 160)], 8: [(3, 110), (3, 130), (2, 160)], 12: [(4, 95), (4, 112), (3, 130), (1, 170)]}[n_gems]
        y = 330
        for count, r in rows:
            for k in range(count):
                x = 512 + (k - (count - 1) / 2) * r * 1.55 + rng.uniform(-14, 14)
                spots.append((x, y + rng.uniform(-10, 10), r))
            y += 85
    for x, y, r in spots:
        gem(d, x, y, r)
    for _ in range(8):
        sparkle(d, rng.uniform(150, 870), rng.uniform(140, 640), rng.choice([16, 22, 30]), SNOW)
    label(img, amount, CYAN)
    if bonus:
        d = ImageDraw.Draw(img)
        d.rounded_rectangle((640, 70, 950, 180), radius=40, fill=(255, 200, 61), outline=(120, 60, 10), width=6)
        f = font(64)
        t = "+%d%%" % bonus
        d.text((795 - d.textlength(t, font=f) / 2, 82), t, font=f, fill=(60, 30, 5))
    return frame(img)


def skip_level():
    img = background(11)
    cx, cy, R = 512, 440, 250
    ring = Image.new("L", (S, S), 0)
    ImageDraw.Draw(ring).ellipse((cx - R, cy - R, cx + R, cy + R), outline=255, width=40)
    img = glow(img, ring, (255, 240, 200), 30)
    d = ImageDraw.Draw(img)
    d.arc((cx - R, cy - R, cx + R, cy + R), 135, 315, fill=GOLD, width=40)
    d.arc((cx - R, cy - R, cx + R, cy + R), 315, 135, fill=CYAN, width=40)
    for off in (-95, 55):  # fast-forward chevrons
        x = cx + off
        d.polygon([(x - 60, cy - 130), (x + 90, cy), (x - 60, cy + 130), (x - 60 + 55, cy)], fill=CREAM, outline=(40, 30, 20))
    label(img, "SKIP", CREAM)
    return frame(img)


def hint():
    img = background(12)
    cx, cy = 512, 400
    bulb = Image.new("L", (S, S), 0)
    ImageDraw.Draw(bulb).ellipse((cx - 170, cy - 200, cx + 170, cy + 140), fill=255)
    img = glow(img, bulb, (255, 236, 160), 70)
    d = ImageDraw.Draw(img)
    d.pieslice((cx - 170, cy - 200, cx + 170, cy + 140), 135, 315, fill=(255, 226, 120))  # Day half
    d.pieslice((cx - 170, cy - 200, cx + 170, cy + 140), 315, 135, fill=(150, 236, 240))  # Night half
    d.rounded_rectangle((cx - 85, cy + 120, cx + 85, cy + 230), radius=20, fill=(190, 196, 210))
    for k in range(3):
        d.line((cx - 85, cy + 150 + k * 28, cx + 85, cy + 150 + k * 28), fill=(120, 126, 140), width=8)
    f = font(230)
    q = "?"
    d.text((cx - d.textlength(q, font=f) / 2, cy - 205), q, font=f, fill=NAVY)
    label(img, "HINT", CREAM)
    return frame(img)


def spin():
    img = background(13)
    cx, cy, R = 512, 430, 260
    d = ImageDraw.Draw(img)
    for k in range(8):
        d.pieslice((cx - R, cy - R, cx + R, cy + R), k * 45 - 90, k * 45 - 45, fill=GOLD if k % 2 == 0 else CYAN, outline=(30, 30, 50), width=6)
    d.ellipse((cx - R, cy - R, cx + R, cy + R), outline=CREAM, width=22)
    d.ellipse((cx - 50, cy - 50, cx + 50, cy + 50), fill=CREAM, outline=(30, 30, 50), width=6)
    d.polygon([(cx - 45, cy - R - 60), (cx + 45, cy - R - 60), (cx, cy - R + 30)], fill=(230, 70, 60), outline=(60, 20, 10))
    label(img, "SPIN", CREAM)
    return frame(img)


# ---------- thumbnails ----------

def thumbnail(shot, line1, line2, colour, name, zoom=1.0):
    W, H = 1920, 1080
    src = Image.open(os.path.join(SHOTS, shot)).convert("RGB")
    sw, sh = src.size
    scale = max(W / sw, H / sh) * zoom  # zoom > 1 crops from the top, so the subject sits lower, clear of the words
    src = src.resize((int(sw * scale), int(sh * scale)), Image.LANCZOS)
    x0, y0 = (src.width - W) // 2, 0 if zoom > 1 else (src.height - H) // 2
    img = src.crop((x0, y0, x0 + W, y0 + H))
    shade = Image.new("L", (W, H), 0)  # a dark band at the top for the words (the bottom is covered by player counts)
    sp = shade.load()
    for y in range(H):
        a = int(max(0, 200 * (1 - y / 520)))
        for x in range(W):
            sp[x, y] = a
    img = Image.composite(Image.new("RGB", (W, H), (6, 8, 22)), img, shade)
    d = ImageDraw.Draw(img)
    f1, f2 = font(150), font(64)
    w1 = d.textlength(line1, font=f1)
    for dx, dy in ((-7, 0), (7, 0), (0, -7), (0, 7), (6, 9)):
        d.text(((W - w1) / 2 + dx, 70 + dy), line1, font=f1, fill=(8, 10, 24))
    d.text(((W - w1) / 2, 70), line1, font=f1, fill=colour)
    w2 = d.textlength(line2, font=f2)
    d.text(((W - w2) / 2 + 4, 270 + 5), line2, font=f2, fill=(8, 10, 24))
    d.text(((W - w2) / 2, 270), line2, font=f2, fill=CREAM)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".png")
    img.save(path)
    return path


def main():
    made = [
        save(flash_pack(), "pass_flash_pack"),
        save(outline_tints(), "pass_outline_tints"),
        save(trails(), "pass_trails"),
        save(lantern_skins(), "pass_lantern_skins"),
        save(gem_pack(1, "240", 0, 21), "gems_80"),
        save(gem_pack(3, "1,300", 8, 22), "gems_400"),
        save(gem_pack(5, "2,700", 12, 23), "gems_800"),
        save(gem_pack(8, "6,000", 18, 24), "gems_1700"),
        save(gem_pack(12, "16,800", 24, 25), "gems_4500"),
        save(skip_level(), "product_skip"),
        save(hint(), "product_hint"),
        save(spin(), "product_spin"),
        thumbnail("lobby.png", "DAY OR NIGHT?", "Two worlds. One switch. Every puzzle needs both.", GOLD, "thumb_switch"),
        thumbnail("level10.png", "10 FLOATING ISLANDS", "Solo with your echo, Duo with a friend, or PvP races", CYAN, "thumb_levels"),
        thumbnail("armory.png", "COLLECT PORTAL GUNS", "20+ skins, Mythic shots, trails and lantern looks", GOLD, "thumb_skins", 1.15),
    ]
    for path in made:
        print(path)


if __name__ == "__main__":
    main()
