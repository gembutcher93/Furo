# 0.16.1: fondo provvisorio del pannello sulla scuola Deledda (1408 x 896 = 11 x 7 m): fasce astratte, disegno nostro. python tools/murale_scuola.py
import math, random
from PIL import Image, ImageDraw, ImageFilter
W, H = 1408, 896; random.seed(7)
C = ["#d9542b", "#e8832f", "#f2b04a", "#f6d98a", "#8fb9c9", "#3f86ad", "#24587f", "#17395a", "#b93c34"]
im = Image.new("RGB", (W * 2, H * 2), C[3]); d = ImageDraw.Draw(im); y = -140
for k in range(15):
    a = 40 + random.random() * 70; f = random.random() * 6; p = 1.2 + random.random(); h = 90 + random.random() * 90
    su = [(x, y + a * math.sin(x / W / 2 * math.pi * p + f) + x * .09) for x in range(0, W * 2 + 20, 20)]
    d.polygon(su + [(W * 2, H * 2 + 400), (0, H * 2 + 400)], fill=C[(k * 5 + k // 4) % len(C)]); y += h
im = im.resize((W, H), Image.LANCZOS); n = Image.effect_noise((W, H), 22).filter(ImageFilter.GaussianBlur(1.2)).convert("RGB")
Image.blend(im, n, .07).save("assets/murali/scuola-deledda.png")
