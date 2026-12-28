"""Erzeugt alle Töne und die Musik des Spiels. Nichts davon stammt aus fremden Quellen.
Start: python3 tools/make_sounds.py   (braucht numpy und ffmpeg)"""
import os, subprocess, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sounds")
rng = np.random.default_rng(7)


def t(sec): return np.arange(int(sec * SR)) / SR
def env(x, a, d): return np.minimum(1, x / a) * np.exp(-np.maximum(0, x - a) / d)
def noise(n): return rng.uniform(-1, 1, n)


def low(x, hz):
    """Weicher Tiefpass über gleitende Mittel"""
    k = max(1, int(SR / hz / 2.2))
    c = np.ones(k) / k
    return np.convolve(np.convolve(x, c, "same"), c, "same")


def band(x, lo, hi): return low(x, hi) - low(x, lo)
def sweep(f0, f1, sec, curve=1.0):
    u = np.linspace(0, 1, int(sec * SR)) ** curve
    return np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * u) / SR)


def save(name, x, peak=0.8, ogg=False):
    x = np.asarray(x, dtype=float)
    x = x / (np.abs(x).max() + 1e-9) * peak
    ch = 1 if x.ndim == 1 else 2
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    if ogg:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "4", path[:-3] + "ogg"], check=True)
        os.remove(path)


def fade(x, a=0.002, b=0.02):
    n, m = int(a * SR), int(b * SR)
    x = x.copy(); x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m)
    return x


def dig(sec, hz, body, grit):
    x = t(sec)
    crunch = band(noise(len(x)), 300, hz) * env(x, .008, .05)
    grains = np.zeros(len(x))
    for _ in range(grit):
        p = rng.integers(0, int(len(x) * .7)); n = min(260, len(x) - p)
        grains[p:p + n] += noise(n) * np.exp(-np.arange(n) / 60) * rng.uniform(.2, .8)
    thump = np.sin(2 * np.pi * body * x) * env(x, .004, .05)
    return fade(crunch * 1.6 + low(grains, 5200) * .5 * np.exp(-x / .12) + thump * .7)


os.makedirs(OUT, exist_ok=True)
for i in range(3):
    save(f"dig_e{i}", dig(.28, 2600 + i * 500, 95 + i * 12, 16))
    save(f"dig_l{i}", dig(.30, 1300 + i * 200, 70 + i * 8, 5))
    save(f"step{i}", dig(.14, 1500 + i * 300, 80 + i * 9, 5), .5)

x = t(.5); save("clink", sum(np.sin(2 * np.pi * f * x) * np.exp(-x / d) * a for f, d, a in [(1870, .12, 1), (2930, .08, .6), (4410, .05, .4)]) + noise(len(x)) * np.exp(-x / .006))
x = t(.7); coin = np.zeros(len(x))
for k, (f, p) in enumerate([(1318, 0), (1760, .07), (2637, .14)]):
    m = np.maximum(0, x - p); on = x >= p
    coin += on * (np.sin(2 * np.pi * f * m) + .4 * np.sin(2 * np.pi * f * 2.76 * m)) * np.exp(-m / .12)
save("coin", fade(coin), .6)
x = t(.5); save("pour", fade(band(noise(len(x)), 400, 3200) * env(x, .05, .16) * (1 + .6 * np.sin(2 * np.pi * 17 * x))), .6)
x = t(2.4); rumble = low(noise(len(x)), 420) * 5 + band(noise(len(x)), 500, 2400)
save("launch", fade(rumble * np.minimum(1, x / .12) * np.exp(-x / .75) + .35 * sweep(90, 620, 2.4, 1.6) * env(x, .2, .7), b=.3))
x = t(1.1); save("arrive", fade(sum(np.sin(2 * np.pi * f * x) * np.exp(-x / .3) * a for f, a in [(392, 1), (587, .6), (1174, .25)]) + low(noise(len(x)), 300) * 3 * np.exp(-x / .05), b=.2), .45)


def bell(f, sec, d=.25):
    x = t(sec)
    return (np.sin(2 * np.pi * f * x) + .5 * np.sin(4 * np.pi * f * x) * np.exp(-x / .08) + .2 * np.sin(2 * np.pi * f * 3.01 * x) * np.exp(-x / .04)) * env(x, .004, d)


def seq(notes, total, d=.25):
    o = np.zeros(int(total * SR))
    for f, p in notes:
        b = bell(f, min(1.2, total - p), d); s = int(p * SR); o[s:s + len(b)] += b[:len(o) - s]
    return fade(o, b=.1)


save("buy", seq([(523, 0), (659, .08), (784, .16), (1047, .24)], 1.0), .6)
save("jingle", seq([(392, 0), (523, .13), (659, .26), (784, .39), (659, .55), (1047, .68), (1319, .70)], 2.2, .4), .7)
save("order", seq([(880, 0), (880, .12), (1175, .24)], .8, .12), .45)
x = t(.06); save("click", fade(np.sin(2 * np.pi * 900 * x) * np.exp(-x / .012)), .4)
x = t(.5); save("hook", fade(sum(np.sin(2 * np.pi * f * x) * np.exp(-x / .1) for f in (620, 1010, 1630)) + noise(len(x)) * np.exp(-x / .01) * 2))
x = t(.09); save("winch", fade(band(noise(len(x)), 700, 3000) * np.exp(-x / .015) * 2 + np.sin(2 * np.pi * 240 * x) * np.exp(-x / .02)), .5)
x = t(.22); save("stamp", fade(np.sin(2 * np.pi * 85 * x) * np.exp(-x / .06) + band(noise(len(x)), 400, 2500) * np.exp(-x / .02)), .6)
x = t(1.6); save("boom", fade(np.tanh((sweep(110, 32, 1.6, .5) * np.exp(-x / .35) * 2 + low(noise(len(x)), 700) * 6 * np.exp(-x / .22)) * 1.4), b=.3), .9)
x = t(1.6); save("fuse", fade(band(noise(len(x)), 2500, 9000) * (.7 + .3 * noise(len(x))), .03, .05), .22)
x = t(.3); save("full", fade(np.sin(2 * np.pi * 150 * x) * np.exp(-x / .06) + np.sin(2 * np.pi * 113 * x) * np.exp(-np.maximum(0, x - .1) / .06) * (x > .1)), .5)
x = t(.35); save("pick", fade(sweep(480, 920, .35, .6) * env(x, .01, .08)), .4)
x = t(1.8); save("whoosh", fade(band(noise(len(x)), 200, 1800) * np.sin(np.pi * x / 1.8) ** 2, b=.2), .5)

# Nacht: leiser Wind und Grillen, 12 Sekunden, nahtlos
L = 12; x = t(L); w = np.tile(noise(len(x) // 2), 2)
wind = low(w, 260) * (1 + .5 * np.sin(2 * np.pi * x / L * 2)) * 2.2
cr = np.zeros(len(x))
for c in range(14):
    p = int((c * L / 14 + rng.uniform(0, .3)) * SR)
    for q in range(4):
        s = p + int(q * .055 * SR); n = int(.032 * SR)
        if s + n < len(cr): cr[s:s + n] += np.sin(2 * np.pi * 4150 * np.arange(n) / SR) * np.hanning(n) * rng.uniform(.03, .09)
save("night", wind + cr, .35, True)

# Musik: schleichendes Pizzicato, selbst geschrieben, d-Moll, 16 Takte
BPM = 104; B = 60 / BPM; TOTAL = 16 * 4 * B
mus = np.zeros((int(TOTAL * SR), 2))


def pluck(f, sec=.9, bright=.5):
    n = int(sec * SR); p = max(2, int(SR / f)); buf = low(noise(p), 2500 + 5000 * bright); buf = buf / (np.abs(buf).max() + 1e-9)
    o = np.zeros(n); b = buf - buf.mean()
    for k in range(0, n, p):
        m = min(p, n - k); o[k:k + m] = b[:m]; b = .4955 * (b + np.roll(b, 1))
    return fade(o * np.exp(-np.arange(n) / SR / (.28 + 60 / f * .2)), b=.05)


def put(sig, beat, pan=0.0, gain=1.0):
    s = int(beat * B * SR) % len(mus)
    ix = (s + np.arange(len(sig))) % len(mus)
    mus[ix, 0] += sig * gain * (1 - pan) / 1.4; mus[ix, 1] += sig * gain * (1 + pan) / 1.4


def hz(m): return 440 * 2 ** ((m - 69) / 12)


CH = [(38, [62, 65, 69]), (38, [62, 65, 69]), (43, [62, 67, 70]), (45, [61, 64, 69]), (38, [62, 65, 69]), (46, [62, 65, 70]), (43, [62, 67, 70]), (45, [61, 64, 67])] * 2
MEL = {0: [(0, 74), (1.5, 77), (2, 76), (3, 74)], 1: [(0, 69), (2.5, 68), (3, 69)], 2: [(0, 70), (1.5, 74), (2, 72), (3, 70)], 3: [(0, 69), (1, 73), (2.5, 76)],
       4: [(0, 74), (.5, 76), (1, 77), (2.5, 81)], 5: [(0, 82), (1.5, 81), (2, 77), (3, 74)], 6: [(0, 79), (1.5, 77), (2, 76), (3, 74)], 7: [(0, 73), (1.5, 76), (2.5, 69)]}
for bar, (bass, ch) in enumerate(CH):
    b0 = bar * 4
    for q, m in [(0, bass), (1.5, bass + 7), (2, bass), (3, bass + 12 if bar % 2 else bass + 7)]:
        put(pluck(hz(m), 1.0, .15), b0 + q, -.1, 1.0)
    for q in (.5, 1, 2.5, 3.5):
        for i, m in enumerate(ch): put(pluck(hz(m), .4, .4), b0 + q + i * .012, .3, .26)
    if bar >= 4 and bar % 8 in MEL and not 8 <= bar < 10:
        for q, m in MEL[bar % 8]:
            put(pluck(hz(m), 1.1, .8), b0 + q, -.25, .62)
            f = bell(hz(m + 12), .8, .2); put(f, b0 + q, -.35, .05)
    for q in np.arange(0, 4, .5):
        n = int(.05 * SR); h = band(noise(n), 3500, 11000) * np.exp(-np.arange(n) / SR / .012)
        put(h, b0 + q, .45, .30 if q % 1 else .14)
save("music", mus, .6, True)
print(sorted(os.listdir(OUT)))

# ---- Testversion 2: Stein, Motor, Rakete, Bänder ----
for i in range(3):
    x = t(.22)
    ring = sum(np.sin(2 * np.pi * f * (1 + .03 * i) * x) * np.exp(-x / d) for f, d in [(910, .02), (1480, .014), (2350, .009)])
    chips = band(noise(len(x)), 900, 5200) * env(x, .002, .035)
    save("stone%d" % i, fade(ring * .35 + chips * 1.5 + np.sin(2 * np.pi * 95 * x) * env(x, .003, .05) * .8), .75)
x = t(1.1)
rev = 38 + 30 * np.minimum(1, x / .35)
ph = 2 * np.pi * np.cumsum(rev) / SR
save("engine", fade((np.sign(np.sin(ph)) * .3 + np.sin(ph * 2) * .5 + low(noise(len(x)), 900) * 2.0) * env(x, .05, .6), .01, .2), .7)
x = t(.34)
save("jet", fade(band(noise(len(x)), 250, 2600) * (1 + .3 * np.sin(2 * np.pi * 31 * x)), .05, .14), .55)
n = SR * 4                            # vier Sekunden, nahtlos
u = np.arange(n) / SR
hum = sum(a * np.sin(2 * np.pi * f * u) for f, a in [(55, 1), (110, .55), (165, .2), (220, .16)])
roll = np.zeros(n)
for k in range(48):                   # Rollen klackern leise
    p = int(k * n / 48)
    m = 900
    roll[p:p + m] += np.sin(2 * np.pi * 420 * np.arange(m) / SR) * np.exp(-np.arange(m) / 160) * (.5 + .3 * (k % 3))
save("belt", hum * .5 + roll * .5, .5, ogg=True)
