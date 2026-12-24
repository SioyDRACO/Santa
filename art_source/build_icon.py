"""Frames Santa's portrait (shots/_face.png, from tests/icon.tscn) as the app icon.

Run: python art_source/build_icon.py
"""
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
N = 1024
face = Image.open(os.path.join(ROOT, "shots", "_face.png")).convert("RGBA").resize((N, N), Image.LANCZOS)

y, x = np.mgrid[0:N, 0:N] / N
glow = np.exp(-(((x - .5) / .46) ** 2 + ((y - .42) / .46) ** 2))[..., None]
wall = np.array([14, 40, 34]) * (1 - glow) + np.array([66, 122, 88]) * glow
stripes = (np.abs(((x * 7) % 1) - .5) < .012)[..., None]
wall = wall * (1 - .22 * stripes)
im = Image.fromarray(wall.astype(np.uint8)).convert("RGBA")

shade = Image.new("L", (N, N), 0)
shade.paste(face.getchannel("A"), (18, 26))
im.paste((4, 14, 12), (0, 0), shade.filter(ImageFilter.GaussianBlur(30)).point(lambda v: int(v * .6)))
im.alpha_composite(face)

inside = Image.new("L", (N, N), 0)
ImageDraw.Draw(inside).rounded_rectangle([24, 24, N - 25, N - 25], 214, fill=255)
rim = ImageChops.subtract(inside, Image.new("L", (N, N), 0))
ring = Image.new("L", (N, N), 0)
ImageDraw.Draw(ring).rounded_rectangle([24, 24, N - 25, N - 25], 214, outline=255, width=20)
im.paste((235, 205, 150), (0, 0), ring)
im.putalpha(rim)
out = os.path.join(ROOT, "assets", "icons")
im.resize((256, 256), Image.LANCZOS).save(os.path.join(out, "app.png"))
im.resize((256, 256), Image.LANCZOS).save(os.path.join(out, "app.ico"), sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
print("icon framed")
