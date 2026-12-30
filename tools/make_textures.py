#!/usr/bin/env python3
"""PBR-texturer till Imponerande!, helt procedurella och sömlösa (numpy + Pillow).

Varje material får tre kartor i textures/:
  NAMN_a.png    albedo (neutral detalj, multipliceras med färgen i shadern)
  NAMN_n.png    normal (OpenGL, +Y uppåt)
  NAMN_orm.png  R = ambient occlusion, G = roughness, B = metallic 
Kör: python3 tools/make_textures.py
"""
import os
import numpy as np
from PIL import Image

N = 256
OUT = os.path.join(os.path.dirname(__file__), "..", "textures")
rng = np.random.default_rng(7)
Y, X = np.mgrid[0:N, 0:N] / N


def noise(beta, lo=1, hi=N, n=N, sx=1.0, sy=1.0):
    """Sömlöst brus med 1/f^beta-spektrum, skalat till 0..1."""
    f = np.fft.fft2(rng.standard_normal((n, n)))
    fy = np.fft.fftfreq(n)[:, None] * n * sy
    fx = np.fft.fftfreq(n)[None, :] * n * sx
    r = np.hypot(fx, fy)
    amp = np.where((r >= lo) & (r <= hi), 1.0 / np.maximum(r, 1.0) ** beta, 0.0)
    v = np.fft.ifft2(f * amp).real
    a, b = np.percentile(v, [0.5, 99.5])
    return np.clip((v - a) / (b - a), 0, 1)


def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def seam(u, cells, width):
    """1 i fogen mellan plattor, 0 inne på plattan."""
    d = np.abs((u * cells + 0.5) % 1.0 - 0.5) / cells
    return 1.0 - sstep(width * 0.5, width, d)


def save(name, albedo, height, strength, ao, rough, metal):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    if albedo.ndim == 2:
        albedo = np.dstack([albedo] * 3)
    put(name + "_a", albedo)
    put(name + "_n", n * 0.5 + 0.5)
    put(name + "_orm", np.dstack([ao, rough, metal]))


def put(name, img):
    a = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(a).save(os.path.join(OUT, name + ".png"), optimize=True)


def planks():
    """Lockpanel: stående brädor med läkt, till stugan."""
    warp = noise(1.8, 1, 8, sy=0.4) * 0.05
    ring = 0.5 + 0.5 * np.sin((X + warp) * 2 * np.pi * 24)
    fibre = noise(0.5, 4, 120, sy=0.06)
    gap = seam(X, 6, 0.018)
    batten = 1.0 - sstep(0.012, 0.02, np.abs((X * 6 + 0.5) % 1.0 - 0.5) / 6)
    r = rng.random(6)[np.floor(X * 6).astype(int) % 6]
    a = 0.78 + r * 0.12 + ring * 0.05 + fibre * 0.13 - gap * 0.1
    save("planks", a, batten * 1.6 + ring * 0.15 + fibre * 0.3, 1.6, 1 - gap * 0.25, 0.7 + fibre * 0.2, np.zeros((N, N)))


def roof():
    """Tegelpannor i rader som överlappar."""
    row = Y * 8 % 1.0
    wave = 0.5 + 0.5 * np.cos(X * 2 * np.pi * 8)
    grit = noise(0.6, 10, 120)
    r = rng.random((8, 8))[np.floor(Y * 8).astype(int) % 8, np.floor(X * 8 + 0.5).astype(int) % 8]
    a = 0.66 + r * 0.22 + grit * 0.12 + row * 0.08
    save("roof", a, wave * 2.2 + row * 1.2 + grit * 0.2, 1.4, 0.55 + 0.45 * sstep(0.0, 0.25, row), 0.45 + grit * 0.3, np.zeros((N, N)))


def grass():
    """Klippt gräs uppifrån: strån i tuvor, med ljusare och mörkare fläckar."""
    blade = noise(0.35, 20, 120, sy=0.35)
    tuft = noise(1.2, 4, 30)
    big = noise(1.8, 1, 6)
    v = blade * 0.45 + tuft * 0.55
    a = np.dstack([0.55 + v * 0.35 + big * 0.12, 0.66 + v * 0.32, 0.46 + v * 0.2 - big * 0.06])
    save("grass", a, v * 1.8, 1.6, 0.6 + v * 0.4, 0.75 - blade * 0.15, np.zeros((N, N)))


def leaf():
    """Lövverk på håll: klumpar med ljus topp och mörka hål."""
    clump = noise(0.9, 8, 60)
    fine = noise(0.3, 30, 120)
    hole = sstep(0.42, 0.2, clump)
    v = clump * 0.7 + fine * 0.3
    save("leaf", np.dstack([0.62 + v * 0.4, 0.66 + v * 0.38, 0.6 + v * 0.25]) * (1 - hole * 0.3)[..., None], v * 2.4, 1.6, 1 - hole * 0.5, 0.6 + fine * 0.2, np.zeros((N, N)))


def asphalt():
    grit = noise(0.1, 40, 128)
    crack = sstep(0.975, 1.0, 1 - np.abs(noise(1.3, 3, 50) - 0.5) * 2)
    big = noise(1.8, 1, 8)
    save("asphalt", 0.7 + grit * 0.25 - crack * 0.3 + big * 0.08, grit * 0.6 - crack, 1.2, 1 - crack * 0.5, 0.5 + big * 0.35, np.zeros((N, N)))


def water():
    """Bara normalkartan: krusningar."""
    h = noise(1.5, 3, 40)
    dx, dy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 6, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 6
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    put("water_n", n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    planks(); roof(); grass(); leaf(); asphalt(); water()
    put("noise", noise(1.4, 1, 60, 256))
