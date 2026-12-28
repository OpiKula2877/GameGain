"""Vyrobí bezešvé textury do assets/textury. Potřebuje numpy, stačí Python z Blenderu.

python textury.py [název ...]
Každá sada má tři soubory: _barva (RGB), _normal (OpenGL) a _orm (zastínění, drsnost, kov).
"""
import pathlib
import struct
import sys
import zlib

import numpy as np

OUT = pathlib.Path(__file__).parent.parent / "assets" / "textury"


def png(path, a):
    a = (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
    h, w, _ = a.shape
    raw = np.concatenate([np.zeros((h, 1), np.uint8), a.reshape(h, w * 3)], axis=1).tobytes()

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def norm(a):
    return (a - a.min()) / (a.max() - a.min() + 1e-9)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * t[..., None]


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def noise(n, seed, low=2, power=1.8, stretch=(1, 1), high=1e9):
    """Šum se spektrem 1/f^power. Vzniká ve Fourierově prostoru, takže navazuje."""
    r = np.random.default_rng(seed)
    fy = np.fft.fftfreq(n)[:, None] * n * stretch[1]
    fx = np.fft.rfftfreq(n)[None, :] * n * stretch[0]
    f = np.hypot(fx, fy)
    amp = np.where((f >= low) & (f <= high), np.maximum(f, 1e-6) ** -power, 0)
    s = amp * np.exp(2j * np.pi * r.random(f.shape))
    a = np.fft.irfft2(s, (n, n))
    return np.clip(a / (a.std() * 5) + 0.5, 0, 1)


def blur(a, sigma):
    n = a.shape[0]
    f = np.fft.fftfreq(n)[:, None] ** 2 + np.fft.rfftfreq(n)[None, :] ** 2
    return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * np.pi ** 2 * sigma ** 2 * f), a.shape)


def grid(n):
    return np.meshgrid(np.arange(n) / n, np.arange(n) / n)


def cells(n, k, seed, jitter=0.9, warp=0.0, squash=1.0):
    """Voronoi: nejbližší a druhá nejbližší vzdálenost a číslo buňky."""
    r = np.random.default_rng(seed)
    pts = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1) + 0.5 + (r.random((k, k, 2)) - 0.5) * jitter)
    x, y = grid(n)
    if warp:
        x = x + (noise(n, seed + 1, 3) - 0.5) * warp
        y = y + (noise(n, seed + 2, 3) - 0.5) * warp
    x, y = x * k, y * k
    cx, cy = np.floor(x).astype(int), np.floor(y).astype(int)
    d1 = np.full((n, n), 9.0)
    d2 = d1.copy()
    cid = np.zeros((n, n), int)
    for j in range(-2, 3):
        for i in range(-2, 3):
            gx, gy = cx + i, cy + j
            p = pts[gy % k, gx % k]
            d = np.hypot((gx - gx % k + p[..., 0] - x), (gy - gy % k + p[..., 1] - y) * squash)
            closer = d < d1
            d2 = np.where(closer, d1, np.minimum(d2, d))
            cid = np.where(closer, (gy % k) * k + gx % k, cid)
            d1 = np.where(closer, d, d1)
    return d1, d2, cid


def strokes(n, count, length, width, seed, angle=None, spread=np.pi, bend=0.5, tip=0.1):
    """Mnoho zahnutých stébel přes sebe. Vrací výšku, místo na stéblu, náhodu stébla a kraj."""
    r = np.random.default_rng(seed)
    steps = int(length * 1.6)
    side = int(width * 2) + 1
    x0, y0 = r.random(count) * n, r.random(count) * n
    a0 = (r.random(count) * 2 * np.pi if angle is None else angle + r.normal(0, spread, count))
    turn = r.normal(0, bend, count)
    size = r.uniform(0.6, 1.15, count)
    level = np.sort(r.random(count))
    height = np.zeros((n, n))
    along = np.zeros((n, n))
    rnd = np.zeros((n, n))
    edge = np.zeros((n, n))
    t = np.linspace(0, 1, steps)
    for lo in range(0, count, 4000):
        s = slice(lo, lo + 4000)
        ang = a0[s, None] + turn[s, None] * t
        px = x0[s, None] + np.cumsum(np.cos(ang), 1) * (length * size[s, None] / steps)
        py = y0[s, None] + np.cumsum(np.sin(ang), 1) * (length * size[s, None] / steps)
        w = width * size[s, None] * (np.sin(np.pi * np.clip(t * 0.85 + 0.12, 0, 1)) * (1 - tip) + tip)
        u = np.linspace(-1, 1, side)
        qx = (px[..., None] - np.sin(ang)[..., None] * w[..., None] * u)
        qy = (py[..., None] + np.cos(ang)[..., None] * w[..., None] * u)
        ix, iy = np.floor(qx).astype(int) % n, np.floor(qy).astype(int) % n
        shape = ix.shape
        top = np.broadcast_to((level[s, None] * 0.7 + 0.3 * t)[..., None] - 0.05 * u ** 2, shape)
        height[iy, ix] = top
        along[iy, ix] = np.broadcast_to(t[None, :, None], shape)
        rnd[iy, ix] = np.broadcast_to(r.random(len(px))[:, None, None], shape)
        edge[iy, ix] = np.broadcast_to(u, shape)
    return height, along, rnd, edge


def save(name, color, height, depth, rough, metal=0.0, ao=1.0, ao_size=6):
    """depth: jak silně výška naklání normálu."""
    n = height.shape[0]
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * depth * n / 512
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * depth * n / 512
    nz = 1 / np.sqrt(dx * dx + dy * dy + 1)
    normal = np.stack([-dx * nz, dy * nz, nz], -1) * 0.5 + 0.5
    hole = blur(height, ao_size) - height + 0.6 * (blur(height, ao_size * 4) - height)
    shade = 1 - np.clip(hole * 2.2 * ao, 0, 0.85)
    orm = np.stack([shade, np.broadcast_to(rough, height.shape), np.broadcast_to(metal, height.shape)], -1)
    png(OUT / f"{name}_barva.png", color)
    png(OUT / f"{name}_normal.png", normal)
    png(OUT / f"{name}_orm.png", orm)
    print(name, flush=True)


# Terén a příroda v plných barvách ------------------------------------------------

def trava():
    n = 1024
    h, t, r, e = strokes(n, 52000, 44, 2.3, 1, bend=0.7)
    big = noise(n, 5, 2, 2.0)
    base = mix(np.broadcast_to(rgb("1d3a14"), (n, n, 3)), rgb("5f9a2c"), smooth(0.05, 0.9, t * 0.75 + h * 0.4))
    base = mix(base, rgb("a9b04a"), smooth(0.72, 1.0, r) * 0.55 * t)
    base = mix(base, rgb("2c7a3c"), smooth(0.35, 0.0, r) * 0.6)
    c = base * (0.72 + 0.5 * big)[..., None] * (1 - 0.18 * np.abs(e))[..., None]
    save("trava", c, h, 5.5, 0.78 + 0.15 * (1 - t), ao=1.1)


def cesta():
    n = 1024
    d1, d2, cid = cells(n, 26, 3, 0.95, 0.02)
    r = np.random.default_rng(4).random(26 * 26)[cid]
    r2 = np.random.default_rng(9).random(26 * 26)[cid]
    size = 0.16 + 0.3 * r ** 2.2
    dome = np.sqrt(np.clip(1 - (d1 / size) ** 2, 0, 1)) * size
    stone = smooth(0.0, 0.1, size - d1) * (r2 > 0.38)
    dirt = noise(n, 6, 3, 1.5)
    fine = noise(n, 7, 40, 0.9)
    h = 0.42 * dirt + 0.13 * fine + stone * dome * 1.05
    c = mix(np.broadcast_to(rgb("9c7850"), (n, n, 3)), rgb("c9a573"), smooth(0.25, 0.75, dirt * 0.7 + fine * 0.3))
    s = mix(np.broadcast_to(rgb("93847a"), (n, n, 3)), rgb("d9c9b2"), r2) * (0.8 + 0.4 * fine)[..., None]
    save("cesta", mix(c, s, stone), h, 7, 0.95 - 0.22 * stone, ao=1.5)


def pisek():
    n = 1024
    wave = np.sin((grid(n)[1] * 22 + noise(n, 161, 2, 2.0) * 7) * 2 * np.pi) * 0.5 + 0.5
    fine = noise(n, 162, 50, 0.5)
    big = noise(n, 163, 2, 1.8)
    d1, _, cid = cells(n, 22, 164, 1)
    r = np.random.default_rng(165).random(22 * 22)[cid]
    size = 0.05 + 0.13 * r ** 3
    stone = smooth(0, 0.05, size - d1) * (r > 0.35)
    h = 0.3 * wave * big + 0.14 * fine + 0.25 * big + stone * 0.22
    c = mix(np.broadcast_to(rgb("b27a45"), (n, n, 3)), rgb("e9bd80"), norm(0.5 * big + 0.25 * wave * big + 0.25 * fine))
    c = mix(c, mix(np.broadcast_to(rgb("8d6a50"), (n, n, 3)), rgb("d0b495"), r), stone)
    save("pisek", c, h, 6, 0.95 - 0.15 * stone, ao=1.0)


def blato():
    n = 512
    big = noise(n, 171, 2, 2.0)
    lumps = noise(n, 172, 6, 1.7)
    wet = smooth(0.52, 0.42, big * 0.4 + lumps * 0.6)
    h = 0.75 * np.maximum(lumps, 0.45) + 0.05 * noise(n, 173, 30, 0.8) * (1 - wet)
    c = mix(np.broadcast_to(rgb("5a3b22"), (n, n, 3)), rgb("2f1d11"), wet)
    save("blato", c * (0.8 + 0.4 * big)[..., None], h, 8, 0.75 - 0.68 * wet, ao=0.8)


def skala():
    n = 1024
    a1, a2, i1 = cells(n, 5, 11, 1.0, 0.16, 1.5)
    b1, b2, i2 = cells(n, 14, 12, 1.0, 0.09, 1.4)
    r1 = np.random.default_rng(1).random(25)[i1]
    r2 = np.random.default_rng(2).random(196)[i2]
    big = smooth(0.0, 0.16, a2 - a1)
    small = smooth(0.0, 0.12, b2 - b1)
    rough = 1 - np.abs(noise(n, 13, 4, 1.6) - 0.5) * 3.2
    fine = noise(n, 14, 30, 1.0)
    h = 0.42 * big * (0.75 + 0.25 * r1) + 0.2 * small * (0.6 + 0.4 * r2) + 0.24 * rough + 0.1 * fine
    c = mix(np.broadcast_to(rgb("5d5566"), (n, n, 3)), rgb("b7a9ab"), norm(blur(h, 1.2)))
    c = mix(c, rgb("c79a80"), smooth(0.55, 0.8, noise(n, 15, 2, 2.0)) * 0.4)
    c = mix(c, rgb("6d8450"), smooth(0.58, 0.72, noise(n, 16, 4, 1.7)) * small * 0.6)
    save("skala", c * (0.85 + 0.3 * fine)[..., None], h, 9, 0.86 + 0.1 * fine, ao=1.3, ao_size=8)


def listi():
    n = 1024
    h, t, r, e = strokes(n, 15000, 46, 11, 21, bend=0.25, tip=0.0)
    vein = np.exp(-(e / 0.1) ** 2)
    ribs = 0.5 + 0.5 * np.cos((t * 9 + np.abs(e) * 1.6) * 2 * np.pi)
    c = np.broadcast_to(np.ones(3) * 0.3, (n, n, 3))
    c = mix(c, np.ones(3) * 1.0, smooth(0.0, 1.0, h * 0.75 + t * 0.2 + r * 0.12))
    c = mix(c, np.array([1.0, 0.92, 0.55]), smooth(0.8, 1.0, r) * 0.6)
    c = c * (1 + 0.16 * vein - 0.06 * ribs)[..., None]
    save("listi", c, h + 0.03 * (1 - np.abs(e)) - 0.015 * vein, 7, 0.55 + 0.25 * r, ao=1.4, ao_size=10)


def jehlici():
    n = 1024
    h, t, r, e = strokes(n, 60000, 40, 1.7, 22, angle=np.pi / 2, spread=0.5, bend=0.3)
    c = mix(np.broadcast_to(np.ones(3) * 0.28, (n, n, 3)), np.ones(3), smooth(0, 1, h * 0.6 + t * 0.45))
    c = mix(c, np.array([0.9, 1.0, 0.6]), smooth(0.75, 1, r) * 0.5)
    save("jehlici", c, h, 6, 0.75, ao=1.3)


def kura():
    n = 1024
    a = noise(n, 31, 3, 1.5, (1, 5))
    ridge = 1 - np.abs(a - 0.5) * 4
    d1, d2, _ = cells(n, 12, 32, 1, 0.14, 0.34)
    crack = smooth(0.0, 0.22, d2 - d1)
    fine = noise(n, 33, 25, 1.0, (1, 3))
    h = 0.5 * crack + 0.3 * ridge + 0.18 * fine
    c = mix(np.broadcast_to(np.array([0.32, 0.27, 0.25]), (n, n, 3)), np.array([1.0, 0.96, 0.9]), norm(h))
    save("kura", c, h, 8, 0.92, ao=1.4)


# Povrchy věcí. Barva je blízko bílé, protože se násobí barvou modelu ---------------

def drevo():
    n = 1024
    x, y = grid(n)
    rows = 5
    k = np.floor(y * rows).astype(int)
    r = np.random.default_rng(41)
    shift = r.random(rows)[k]
    tone = r.uniform(0.78, 1.0, rows)[k]
    v = y * rows - k
    warp = noise(n, 42, 2, 2.2, (3, 1))
    rings = np.sin((v * 5 + shift * 9 + warp * 9) * 2 * np.pi) * 0.5 + 0.5
    fibre = noise(n, 43, 12, 0.9, (0.06, 1))
    pores = smooth(0.62, 0.75, noise(n, 44, 30, 0.6, (0.08, 1)))
    gap = smooth(0.0, 0.03, np.minimum(v, 1 - v))
    joint = np.abs(((x + shift) % 1.0) - 0.5)
    gap = gap * smooth(0.0, 0.0035, joint)
    nail = np.zeros((n, n))
    for s in (-0.018, 0.018):
        for q in (0.22, 0.78):
            nail = np.maximum(nail, smooth(0.0065, 0.004, np.hypot(((x + shift) % 1.0) - 0.5 - s, (v - q) / rows)))
    val = tone * (0.62 + 0.2 * rings + 0.25 * fibre - 0.14 * pores)
    c = np.stack([val * 1.08, val, val * 0.9], -1) * (0.25 + 0.75 * gap)[..., None]
    c = mix(c, np.array([0.28, 0.26, 0.26]), nail)
    h = 0.7 * gap + 0.06 * rings + 0.11 * fibre - 0.07 * pores + 0.05 * nail
    save("drevo", c, h, 6, 0.62 + 0.22 * fibre - 0.2 * nail, ao=0.8)


def latka():
    n = 512
    x, y = grid(n)
    f = 42
    warp = np.abs(np.sin(np.pi * x * f)) ** 0.7
    weft = np.abs(np.sin(np.pi * y * f)) ** 0.7
    over = (np.floor(x * f) + np.floor(y * f)) % 2 == 0
    fuzz = noise(n, 51, 30, 0.7)
    h = np.where(over, warp * (0.65 + 0.35 * weft), weft * (0.65 + 0.35 * warp)) * 0.85 + 0.15 * fuzz
    v = 0.72 + 0.26 * h + 0.14 * (noise(n, 52, 2, 1.6) - 0.5) + 0.12 * (fuzz - 0.5)
    save("latka", np.stack([v] * 3, -1), h, 3.2, 0.92, ao=0.8, ao_size=3)


def vlna():
    n = 512
    x, y = grid(n)
    f = 14
    v = (x * f) % 1
    left = v < 0.5
    u = np.where(left, v * 2, (1 - v) * 2)
    w = (y * f * 1.25 - 0) % 1
    w = ((y * 18) + u * 0.75) % 1
    stitch = np.sqrt(np.clip(1 - ((u - 0.5) * 2.05) ** 2, 0, 1)) * np.clip(np.sin(np.pi * w), 0, 1) ** 0.5
    fibre = noise(n, 61, 20, 0.7)
    h = stitch * 0.86 + 0.14 * fibre
    val = 0.52 + 0.45 * stitch + 0.16 * (fibre - 0.5)
    save("vlna", np.stack([val] * 3, -1), h, 5, 0.97, ao=1.1, ao_size=4)


def srst():
    n = 1024
    h, t, r, e = strokes(n, 60000, 54, 1.8, 71, angle=np.pi / 2, spread=0.3, bend=0.5)
    val = 0.42 + 0.42 * t + 0.2 * h + 0.18 * (r - 0.5) + 0.12 * (noise(n, 72, 2, 1.8) - 0.5)
    save("srst", np.stack([val * 1.03, val, val * 0.94], -1), h, 4, 0.9, ao=1.0)


def kuze():
    n = 512
    d1, d2, _ = cells(n, 34, 81, 0.95, 0.03)
    a1, a2, _ = cells(n, 9, 83, 1, 0.1)
    fold = smooth(0, 0.09, a2 - a1)
    h = smooth(0, 0.4, d2 - d1) * 0.6 + 0.3 * fold + 0.1 * noise(n, 82, 20, 1)
    v = 0.76 + 0.24 * norm(h)
    save("kuze", np.stack([v] * 3, -1), h, 2.6, 0.62 - 0.18 * h, ao=0.7, ao_size=4)


def supiny():
    n = 1024
    x, y = grid(n)
    k = 14
    h = np.zeros((n, n))
    tone = np.zeros((n, n))
    edge = np.ones((n, n))
    r = np.random.default_rng(91).random((k * 2, k))
    for row in range(-2, k * 2 + 2):
        cy = (row + 0.5) / (k * 2)
        off = 0.5 * (row % 2)
        cx = np.floor(x * k - off)
        dx = x * k - off - cx - 0.5
        dy = (y - cy) * k
        d = np.hypot(dx, np.where(dy > 0, dy, dy * 0.55)) / 0.66
        hit = (d < 1) & (dy > -0.9)
        lift = 0.45 + 0.5 * np.clip(dy + 0.35, 0, 1) - 0.22 * d ** 4
        h = np.where(hit, lift, h)
        tone = np.where(hit, r[row % (k * 2), cx.astype(int) % k], tone)
        edge = np.where(hit, d, edge)
    lines = 0.5 + 0.5 * np.cos(edge * 26)
    v = 0.62 + 0.3 * smooth(1, 0.35, edge) + 0.18 * (tone - 0.5)
    c = np.stack([v * (0.95 + 0.1 * tone), v, v * (1.03 - 0.06 * tone)], -1)
    c = mix(c, np.array([1.0, 0.94, 0.7]), smooth(0.8, 0.97, edge) * 0.32)
    save("supiny", c, h + 0.012 * lines, 5, 0.24 + 0.2 * smooth(0.7, 1, edge), 0.15, ao=1.0)


def omitka():
    n = 512
    a = noise(n, 101, 6, 1.2)
    h = 0.6 * a + 0.4 * noise(n, 102, 40, 0.6)
    v = 0.86 + 0.18 * (a - 0.5) + 0.2 * (noise(n, 103, 2, 1.9) - 0.5)
    save("omitka", np.stack([v] * 3, -1), h, 3, 0.9, ao=0.6)


def beton():
    n = 1024
    stain = noise(n, 111, 2, 1.7)
    drip = noise(n, 112, 4, 1.5, (0.9, 6))
    fine = noise(n, 113, 40, 0.7)
    holes = smooth(0.17, 0.1, cells(n, 34, 114, 1)[0]) * (noise(n, 115, 6, 1.2) > 0.5)
    c1, c2, _ = cells(n, 4, 116, 1, 0.24)
    crack = smooth(0.012, 0.0, c2 - c1) * smooth(0.5, 0.62, noise(n, 117, 3, 1.8))
    v = 0.86 + 0.32 * (stain - 0.5) - 0.3 * smooth(0.55, 0.85, drip) + 0.14 * (fine - 0.5) - 0.3 * holes - 0.45 * crack
    h = 0.6 + 0.2 * fine + 0.1 * stain - 0.35 * holes - 0.4 * crack
    save("beton", np.stack([v, v * 0.985, v * 0.96], -1), h, 3.5, 0.9, ao=0.9)


def tasky():
    n = 1024
    x, y = grid(n)
    k = 9
    row = np.floor(y * k)
    v = y * k - row
    off = 0.5 * (row % 2)
    col = np.floor(x * k - off)
    u = x * k - off - col - 0.5
    r = np.random.default_rng(121).random((k, k))[row.astype(int) % k, col.astype(int) % k]
    bottom = 0.72 + 0.26 * np.sqrt(np.clip(1 - (u * 2) ** 2, 0, 1))
    tile = smooth(0.02, -0.02, v - bottom) * smooth(0.5, 0.465, np.abs(u))
    fine = noise(n, 122, 14, 1.0)
    h = tile * (0.35 + 0.5 * v) + 0.12 * (1 - tile) + 0.07 * fine
    val = (0.74 + 0.26 * r) * (0.3 + 0.7 * tile) * (0.84 + 0.3 * fine)
    c = np.stack([val, val * (0.94 + 0.08 * r), val * 0.95], -1)
    c = mix(c, np.array([0.5, 0.62, 0.34]), smooth(0.64, 0.8, noise(n, 123, 4, 1.6)) * 0.55 * tile)
    save("tasky", c, h, 9, 0.8, ao=1.3, ao_size=9)


def cihly():
    n = 512
    x, y = grid(n)
    row = np.floor(y * 12)
    xx = x * 5 + 0.5 * (row % 2)
    col = np.floor(xx)
    u, v = xx - col, y * 12 - row
    r = np.random.default_rng(131).random((12, 5))[row.astype(int) % 12, col.astype(int) % 5]
    b = smooth(0.0, 0.06, np.minimum(u, 1 - u)) * smooth(0.02, 0.16, np.minimum(v, 1 - v))
    fine = noise(n, 132, 14, 1.0)
    val = (0.68 + 0.36 * r) * (0.8 + 0.4 * fine)
    save("cihly", mix(np.broadcast_to(np.array([1.0, 1.15, 1.2]) * 0.72, (n, n, 3)), np.stack([val] * 3, -1), b),
         b * 0.8 + 0.2 * fine, 5, 0.9, ao=1.0)


def papir():
    n = 512
    h, t, r, e = strokes(n, 5000, 40, 0.8, 141, bend=1.2)
    fine = noise(n, 142, 20, 0.9)
    wrinkle = 1 - np.abs(noise(n, 143, 3, 1.6, (0.5, 1.4)) - 0.5) * 3
    v = 0.92 + 0.05 * (r - 0.5) + 0.07 * (fine - 0.5) + 0.04 * (wrinkle - 0.6)
    save("papir", np.stack([v, v * 0.985, v * 0.95], -1), wrinkle * 0.7 + 0.12 * h + 0.1 * fine, 3, 0.92, ao=0.5)


def kov():
    n = 512
    brush = noise(n, 151, 8, 0.6, (0.05, 1))
    scratch = strokes(n, 260, 120, 0.6, 152, bend=0.2)[0]
    v = 0.9 + 0.14 * (brush - 0.5)
    save("kov", np.stack([v] * 3, -1), 0.4 * brush + 0.12 * (scratch > 0), 0.8,
         0.26 + 0.24 * brush + 0.12 * (scratch > 0), 1.0, ao=0.2)


def asfalt():
    n = 1024
    d1, d2, cid = cells(n, 60, 181, 1, 0.01)
    r = np.random.default_rng(182).random(3600)[cid]
    grit = smooth(0.5, 0.1, d1) * (r > 0.3)
    fine = noise(n, 183, 40, 0.6)
    stain = noise(n, 184, 2, 1.8)
    c1, c2, _ = cells(n, 3, 185, 1, 0.22)
    crack = smooth(0.014, 0.0, c2 - c1) * smooth(0.45, 0.6, noise(n, 186, 3, 1.8))
    a1, a2, patch = cells(n, 2, 187, 0.6, 0.02, 1.3)
    tone = np.random.default_rng(188).uniform(0.86, 1.08, 4)[patch]
    v = (0.66 + 0.17 * grit * r + 0.16 * (fine - 0.5) + 0.34 * (stain - 0.5)) * tone - 0.34 * crack
    h = 0.5 + 0.3 * grit * (0.5 + 0.5 * r) + 0.12 * fine - 0.45 * crack
    save("asfalt", np.stack([v * 0.98, v * 0.98, v * 1.04], -1), h, 3.2, 0.86 - 0.1 * grit, ao=0.9, ao_size=4)


def dlazba():
    n = 1024
    x, y = grid(n)
    k = 5
    row, col = np.floor(y * k).astype(int), np.floor(x * k).astype(int)
    u, v = x * k - col, y * k - row
    rnd = np.random.default_rng(191)
    tone = rnd.uniform(0.8, 1.05, (k, k))[row, col]
    tilt = ((u - 0.5) * rnd.uniform(-0.1, 0.1, (k, k))[row, col] + (v - 0.5) * rnd.uniform(-0.1, 0.1, (k, k))[row, col])
    wobble = (noise(n, 192, 12, 1.0) - 0.5) * 0.03
    e = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)) + wobble
    slab = smooth(0.018, 0.05, e)
    fine = noise(n, 193, 40, 0.7)
    stain = noise(n, 194, 2, 1.8)
    chip = smooth(0.62, 0.72, noise(n, 195, 9, 1.0)) * smooth(0.16, 0.04, e)
    val = (tone * (0.86 + 0.14 * fine) + 0.26 * (stain - 0.5)) * (0.34 + 0.66 * slab) - 0.16 * chip
    c = np.stack([val, val * 0.985, val * 0.97], -1)
    c = mix(c, np.array([0.30, 0.40, 0.24]), (1 - slab) * smooth(0.45, 0.65, noise(n, 196, 5, 1.6)) * 0.8)
    save("dlazba", c, 0.7 * slab + tilt + 0.1 * fine - 0.3 * chip * slab, 5, 0.82, ao=1.1)


ALL = [asfalt, dlazba, trava, cesta, pisek, blato, skala, listi, jehlici, kura, drevo, latka, vlna, srst, kuze, supiny, omitka, beton, tasky,
       cihly, papir, kov]
OUT.mkdir(parents=True, exist_ok=True)
wanted = sys.argv[1:]
for f in ALL:
    if not wanted or f.__name__ in wanted:
        f()
