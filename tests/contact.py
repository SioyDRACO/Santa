"""Puts screenshots side by side: python tests/contact.py out.png a b c d"""
import os, sys
from PIL import Image
ns = sys.argv[2:]
W = Image.new("RGB", (1600, 450 * ((len(ns) + 1) // 2)))
for i, n in enumerate(ns):
    p = f"shots/{n}.png"
    if os.path.exists(p):
        W.paste(Image.open(p).convert("RGB").resize((800, 450)), (i % 2 * 800, i // 2 * 450))
W.save("shots/" + sys.argv[1])
