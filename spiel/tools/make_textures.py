"""Erzeugt die nahtlosen Oberflächen-Texturen des Spiels. Alles berechnet, keine fremden Bilder.
Start: python3 tools/make_textures.py   (braucht numpy und ffmpeg)
Kanäle: R und G = Richtung der Oberfläche, B = Höhe, A = Farbschwankung"""
import os
import subprocess
import numpy as np

N = 512
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")


def spec(beta, lo=1, hi=256, seed=0):
    r = np.random.default_rng(seed)
    f = np.fft.fftfreq(N) * N
    kx, ky = np.meshgrid(f, f)
    k = np.hypot(kx, ky)
    k[0, 0] = 1
    a = np.where((k >= lo) & (k <= hi), k ** (-beta / 2), 0)
    x = np.fft.ifft2(np.fft.fft2(r.normal(size=(N, N))) * a).real
    return (x - x.mean()) / x.std()


def norm(x):
    return (x - x.min()) / (x.max() - x.min())


def grains(count, rmin, rmax, seed):
    r = np.random.default_rng(seed)
    h = np.zeros((N, N))
    for _ in range(count):
        cx, cy = r.uniform(0, N, 2)
        size = rmin + (rmax - rmin) * r.random() ** 3
        q = int(size * 1.6) + 2
        x, y = np.meshgrid(np.arange(-q, q + 1), np.arange(-q, q + 1))
        th = r.uniform(0, 3.14)
        u = x * np.cos(th) + y * np.sin(th)
        v = (-x * np.sin(th) + y * np.cos(th)) / r.uniform(.65, 1)
        d = np.maximum(np.abs(u) * .9 + np.abs(v) * .35, np.hypot(u, v) * .95) / size
        b = np.clip(1 - d ** 2.6, 0, 1) ** .55 * size / rmax * r.uniform(.7, 1)
        ix, iy = (int(cx) + x) % N, (int(cy) + y) % N
        h[iy, ix] = np.maximum(h[iy, ix], b)
    return h


def out(name, h, strength, tone):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.dstack([-gx, -gy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    img = np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, norm(h), norm(tone)])
    img = (np.clip(img, 0, 1) * 255).astype(np.uint8)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{N}x{N}", "-i", "-",
                    os.path.join(OUT, name + ".png")], input=img.tobytes(), check=True)


os.makedirs(OUT, exist_ok=True)
crumbs = grains(5200, 3, 20, 1)
out("soil", crumbs * 1.1 + spec(1.2, 8, 256, 2) * .05, 6.5, spec(1.6, 2, 200, 3) + crumbs * 1.2)
crack = np.abs(spec(2.6, 3, 60, 5))
out("clay", np.clip(crack * 1.6, 0, .6) + spec(1.6, 6, 256, 6) * .035, 6.0, spec(2.2, 2, 90, 7))
lumps = grains(420, 16, 64, 8)
out("stone", lumps * .8 + spec(2.0, 4, 256, 9) * .09, 7.5, spec(1.9, 2, 200, 10) + lumps * .8)
out("ground", spec(1.7, 4, 256, 11) * .12 + grains(2600, 2, 9, 12) * .5, 5.0, spec(1.7, 2, 256, 13))
out("wear", spec(1.5, 6, 256, 14) * .10, 3.0, spec(2.2, 3, 256, 15))
