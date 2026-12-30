# Setzt Himmel, Planetenglanz und Schrift hinter und vor das gerenderte Bild.
# Start: python3 bild_text.py gerendert.png AUSGABE.png thumb|icon SCHRIFT.ttf
import sys, random, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
import numpy as np
src, out, art, font = sys.argv[1:5]
fg = Image.open(src).convert("RGBA")
W, H = (1920, 1080) if art == "thumb" else (1024, 1024)
fg = fg.resize((W, H), Image.LANCZOS)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
t = np.clip(yy / H * 1.25, 0, 1)[..., None]
sky = np.array([38, 18, 110]) * (1 - t) + np.array([176, 82, 230]) * t
cx, cy, r = (W * .72, H * .42, W * .42) if art == "thumb" else (W * .5, H * .42, W * .6)
g = np.exp(-(((xx - cx) ** 2 + (yy - cy) ** 2) / r ** 2) * 2.2)[..., None]
sky = sky + np.array([120, 90, 60]) * g
im = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8)).convert("RGBA")
random.seed(3)
st = Image.new("RGBA", (W, H))
d = ImageDraw.Draw(st)
for _ in range(150):
    x, y, q = random.random() * W, random.random() ** 1.3 * H * .8, random.choice((1.5, 2, 2, 3, 4))
    d.ellipse((x - q, y - q, x + q, y + q), fill=(255, 250, 235, random.randint(120, 240)))
for _ in range(9):
    x, y, q = random.random() * W, random.random() * H * .5, random.randint(10, 20)
    d.polygon([(x + math.cos(i * math.pi / 4) * (q if i % 2 == 0 else q * .22), y + math.sin(i * math.pi / 4) * (q if i % 2 == 0 else q * .22)) for i in range(8)], fill=(255, 246, 210, 235))
im.alpha_composite(st)
a = fg.split()[3]                      # heller Rand um die Figuren und den Planeten
glow = Image.new("RGBA", (W, H), (214, 178, 255, 0))
glow.putalpha(a.filter(ImageFilter.GaussianBlur(W // 70)).point(lambda v: int(v * .75)))
im.alpha_composite(glow)
im.alpha_composite(fg)
rgb = ImageEnhance.Color(im.convert("RGB")).enhance(1.18)
bl = ImageEnhance.Brightness(rgb).enhance(1.0).point(lambda v: max(0, v - 205) * 4).filter(ImageFilter.GaussianBlur(W // 90))
rgb = Image.fromarray(np.clip(np.asarray(rgb).astype(int) + (np.asarray(bl) * .35).astype(int), 0, 255).astype(np.uint8))
im = ImageEnhance.Contrast(rgb).enhance(1.06).convert("RGBA")


def wort(txt, size, top, bot, x, y, rot):
    f = ImageFont.truetype(font, size)
    b = f.getbbox(txt, stroke_width=size // 9)
    p = size // 5
    w, h = b[2] - b[0] + 2 * p, b[3] - b[1] + 2 * p
    o = (p - b[0], p - b[1])
    lay = Image.new("RGBA", (w, h))
    dd = ImageDraw.Draw(lay)
    for k in range(size // 11, -1, -1):  # Dicke nach unten
        dd.text((o[0], o[1] + k), txt, font=f, fill=(27, 10, 62), stroke_width=size // 10, stroke_fill=(27, 10, 62))
    m = Image.new("L", (w, h))
    ImageDraw.Draw(m).text(o, txt, font=f, fill=255)
    gy = np.linspace(0, 1, h)[:, None, None]
    bb = m.getbbox()
    gy = np.clip((np.arange(h) - bb[1]) / (bb[3] - bb[1]), 0, 1)[:, None, None]
    c = np.array(top) * (1 - gy) + np.array(bot) * gy
    c = np.where(gy < .47, np.minimum(255, c + 22), c)
    fill = Image.fromarray(np.broadcast_to(c, (h, w, 3)).astype(np.uint8)).convert("RGBA")
    fill.putalpha(m)
    lay.alpha_composite(fill)
    lay = lay.rotate(rot, Image.BICUBIC, expand=True)
    sh = Image.new("RGBA", lay.size, (20, 5, 50, 0))
    sh.putalpha(lay.split()[3].point(lambda v: v // 2).filter(ImageFilter.GaussianBlur(14)))
    im.alpha_composite(sh, (x + 4, y + 16))
    im.alpha_composite(lay, (x, y))


if art == "thumb":
    wort("STEAL THE", 150, (255, 255, 255), (214, 190, 255), 40, 0, 4)
    wort("EARTH", 262, (255, 232, 92), (255, 146, 26), 24, 104, 4)
im.convert("RGB").save(out, quality=93)
