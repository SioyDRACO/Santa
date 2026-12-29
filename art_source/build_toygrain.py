"""One picture for all the wood and paint: red is long grain, green is brush marks, blue is slow blotches. It tiles."""
import math
import os
import numpy as np
from PIL import Image
N = 1024
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "textures")
rng = np.random.default_rng(5)
fx, fy = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N))


def noise(sx, sy):
    """Soft noise, longer along x than y."""
    q = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-2 * (np.pi ** 2) * ((fx * sx) ** 2 + (fy * sy) ** 2))).real
    q = (q - q.mean()) / q.std()
    return q


y = np.arange(N)[:, None] / N
bend = noise(190, 46)
rings = np.sin(2 * np.pi * (y * 9 + bend * .42))
lines = np.clip(1 - np.abs(rings) * 3.2, 0, 1) * (.55 + .45 * np.clip(noise(120, 20) * .5 + .5, 0, 1))
fibre = noise(70, 1.1)
grain = .62 + .13 * np.sin(2 * np.pi * (y * 9 + bend * .42) * .5 * 2) + .055 * fibre + .05 * noise(200, 9) - .30 * lines
brush = .5 + .13 * noise(26, 1.6) + .1 * noise(5, 5) + .07 * noise(1.2, 1.2)
blot = .5 + .17 * noise(60, 60) + .08 * noise(18, 18)
img = np.stack([grain, brush, blot], 2)
Image.fromarray((np.clip(img, 0, 1) * 255).astype("uint8")).save(os.path.join(OUT, "toygrain.png"))


def normals(h, k, name):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.stack([-dx, dy, np.ones_like(dx)], 2)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * .5 + .5) * 255).astype("uint8")).save(os.path.join(OUT, name))


h = grain * 1.1 + brush * .8
dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 3.2
dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 3.2
n = np.stack([-dx, dy, np.ones_like(dx)], 2)
n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * .5 + .5) * 255).astype("uint8")).save(os.path.join(OUT, "toygrain_n.png"))

# Wool, woven one over and one under
T = 36
wob = 3.0
yy, xx = np.mgrid[0:N, 0:N]
px, py = (xx + noise(26, 26) * wob * .5) / N * T, (yy + noise(26, 26) * wob * .5) / N * T
i, j, u, v = np.floor(px), np.floor(py), px % 1, py % 1
over = (i + j) % 2 == 0
round_ = lambda q: np.sqrt(np.clip(1 - (2 * q - 1) ** 2 * .92, 0, 1))
weave = np.where(over, round_(v) * (.62 + .38 * np.sin(math.pi * u)), round_(u) * (.62 + .38 * np.sin(math.pi * v)))
fuzz = noise(3.2, 3.2) * .045 + noise(1.2, 1.2) * .03
cloth = np.clip(.30 + .52 * weave + fuzz, 0, 1)
Image.fromarray((np.clip(np.stack([cloth, .5 + .12 * noise(9, 9), blot], 2), 0, 1) * 255).astype("uint8")).save(os.path.join(OUT, "toycloth.png"))
normals(weave * 1.0 + fuzz * 1.2, 3.0, "toycloth_n.png")
