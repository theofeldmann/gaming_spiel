# Zweite, viel genauere Fassung der Maschinen, Fahrzeuge und Roboter: Ufos und Raketen.
# Wird von bauen.py geladen (gleiche Werkzeuge, Y zeigt nach oben, Meter, ein Bandfeld = 1.65).
PI = math.pi
B.fein, B.rohr = .055, 6
GL = "glas"                          # drittes Material: durchsichtiges Glas


def lathe(b, prof, color, pos=(0, 0, 0), rot=(0, 0, 0), seg=28, glow=False, smooth=38, scale=(1, 1, 1)):
    bm = bmesh.new()
    rows = [[bm.verts.new((max(r, .0015) * math.cos(2 * PI * i / seg), y, max(r, .0015) * math.sin(2 * PI * i / seg))) for i in range(seg)] for r, y in prof]
    for a, c in zip(rows, rows[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((a[i], c[i], c[j], a[j]))
    if prof[0][0] > .01:
        bm.faces.new(rows[0])
    if prof[-1][0] > .01:
        bm.faces.new(list(reversed(rows[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.transform(Matrix.Translation(pos) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*scale, 1)))
    return b.add(bm, color, glow, smooth)


def around(n, R, off=0):
    return [(math.cos(off + 2 * PI * i / n) * R, math.sin(off + 2 * PI * i / n) * R, off + 2 * PI * i / n) for i in range(n)]


def leds(b, n, R, y, color, r=.028, off=0, x=0, z=0):
    for cx, cz, _ in around(n, R, off):
        b.ball(r, (x + cx, y, z + cz), color, glow=True, sub=1)


def bolts(b, n, R, y, r=.018, x=0, z=0, off=.2):
    for cx, cz, _ in around(n, R, off):
        b.cyl(r, r * .8, .02, (x + cx, y, z + cz), "metal", seg=6, bevel=0)


def engine(b, pos, r=.14, rot=(0, 0, 0), shell="white", flame=True):   # Raketenduese, Strahl zeigt nach unten
    lathe(b, [(r * .55, r * 1.5), (r * .95, r * 1.35), (r * 1.05, r * .9), (r * 1.05, r * .25), (r * .8, 0)], shell, pos, rot, 24)
    e = Euler(rot).to_matrix()
    at = lambda y: tuple(Vector(pos) + e @ Vector((0, y, 0)))
    b.ring(r * 1.07, r * .09, at(r * .95), "signal", rot, 24)
    b.ring(r * 1.07, r * .07, at(r * .35), "steel", rot, 24)
    lathe(b, [(r * .5, 0), (r * .62, -r * .25), (r * .9, -r * .75), (r * .82, -r * .75), (r * .45, -r * .1)], "steel", pos, rot, 24)
    b.cyl(r * .55, r * .55, r * .08, at(-r * .2), "warm", rot, 18, 0, True)
    if flame:
        lathe(b, [(r * .5, -r * .3), (r * .42, -r * .9), (r * .2, -r * 1.7), (0, -r * 2.2)], "orange", pos, rot, 14, True)
    return b


def pipe(b, pts, r, color):
    for p, q in zip(pts, pts[1:]):
        b.rod(p, q, r, color, seg=12)
    for p in pts[1:-1]:
        b.ball(r * 1.25, p, "steel", sub=2)
    return b


def stripes(b, x0, x1, y, z, h=.07, d=.02, n=8):                        # Warnstreifen
    w = (x1 - x0) / n
    for i in range(n):
        b.box((w * .98, h, d), (x0 + w * (i + .5), y, z), "yellow" if i % 2 else "ink", bevel=0)


def vent(b, pos, w, h, n=4, rot=0, color="ink"):
    e = Euler((0, rot, 0)).to_matrix()
    b.box((w, h, .03), pos, "steel", (0, rot, 0), .008)
    for i in range(n):
        p = Vector(pos) + e @ Vector((0, (i + .5) / n * h * .86 - h * .43, .018))
        b.box((w * .84, h / n * .5, .02), tuple(p), color, (0, rot, 0), .004)


def screen(b, pos, w, h, rot=(0, 0, 0), color="cyan"):
    e = Euler(rot).to_matrix()
    b.box((w, h, .04), pos, "ink", rot, .015)
    for i, k in enumerate((.7, .45, .6)):
        b.box((w * k, h * .1, .01), tuple(Vector(pos) + e @ Vector((-w * (.8 - k) / 2, h * (.26 - i * .25), .023))), color, rot, 0, True)


def dome(b, r, pos, h=1, color="ice", bars=4):                          # Glaskuppel mit Streben
    lathe(b, [(r * math.cos(t * PI / 16), r * h * math.sin(t * PI / 16)) for t in range(9)], color, pos, seg=32, glow=GL, smooth=80)
    b.ring(r, r * .055, pos, "metal", seg=30)
    for i in range(bars):
        a = PI * i / bars + .39
        pts = [(math.cos(a) * r * 1.005 * math.cos(t), r * h * 1.005 * math.sin(t), math.sin(a) * r * 1.005 * math.cos(t)) for t in [PI * k / 8 for k in range(9)]]
        for p, q in zip(pts, pts[1:]):
            b.rod(tuple(Vector(p) + Vector(pos)), tuple(Vector(q) + Vector(pos)), r * .02, "metal", seg=5)


def saucer(b, R, y, top="white", low="navy", rim="signal", h=.3, glow="signal", x=0, z=0, lamps=14, lamp="warm"):
    p = (x, y, z)
    lathe(b, [(R * .35, -h * .62), (R * .62, -h * .55), (R * .9, -h * .2), (R, -h * .04)], low, p, seg=26)
    lathe(b, [(R, -h * .06), (R * 1.03, 0), (R, h * .06)], rim, p, seg=26)
    lathe(b, [(R, h * .05), (R * .86, h * .3), (R * .6, h * .56), (R * .42, h * .64)], top, p, seg=26)
    b.ring(R * .86, R * .012, (x, y + h * .31, z), "steel", seg=26)
    b.ring(R * .6, R * .014, (x, y + h * .575, z), "steel", seg=26)
    b.ring(R * .5, R * .045, (x, y - h * .6, z), glow, seg=28, glow=True)
    for cx, cz, a in around(8, R * .73, .2):                            # Blechfugen
        c, d = math.cos(a), math.sin(a)
        b.rod((x + c * R * .85, y + h * .315, z + d * R * .85), (x + c * R * .61, y + h * .57, z + d * R * .61), R * .008, "steel", seg=4)
    leds(b, lamps, R * .985, y - h * .11, lamp, R * .032, 0, x, z)


def foot(b, color="signal"):                                            # Sockel aller Maschinen: Landebeine, Leuchtrand, Klappen
    b.box((1.5, .10, 1.5), (0, .05, 0), "steel", bevel=.03)
    b.box((1.36, .06, 1.36), (0, .125, 0), "signal", bevel=0, glow=True)
    b.box((1.42, .40, 1.42), (0, .35, 0), "navy", bevel=.11)
    b.box((1.46, .07, 1.46), (0, .47, 0), color, bevel=.03)
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.box((.2, .5, .2), (sx * .66, .28, sz * .66), color, (0, PI / 4, 0), .05)
            b.cyl(.13, .16, .07, (sx * .67, .035, sz * .67), "metal", seg=16)
            b.cyl(.03, .03, .04, (sx * .66, .545, sz * .66), "warm", seg=8, bevel=0, glow=True)
    for s in (-1, 1):
        vent(b, (s * .715, .3, .22), .34, .2, 4, s * PI / 2)
        b.box((.02, .16, .3), (s * .715, .3, -.25), "dark", bevel=.006)
    stripes(b, -.45, .45, .27, -.715, .08)
    return b


def port(b, z=.70):                                                    # Ausgang vorn mit Pfeil, Eingang hinten
    b.box((1.0, .56, .22), (0, .78, z - .06), "ink", bevel=.05)
    b.box((1.14, .1, .24), (0, 1.09, z - .04), "metal", bevel=.035)
    for s in (-1, 1):
        b.box((.1, .66, .24), (s * .55, .75, z - .04), "metal", bevel=.035)
        b.box((.03, .5, .02), (s * .485, .77, z + .065), "warm", bevel=0, glow=True)
        b.box((.09, .03, .2), (s * .065, 1.15, z + .03), "warm", (0, -s * .78, 0), 0, True)
    b.box((.09, .03, .26), (0, 1.15, z - .05), "warm", bevel=0, glow=True)
    b.box((.86, .46, .16), (0, .80, -z + .04), "ink", bevel=.04)
    b.box((.96, .06, .18), (0, 1.05, -z + .03), "green", bevel=.02)
    return b


# ---------- Verarbeitung ----------
b = port(foot(M("aufteiler"), "white"))                                # Erzscanner: Ufo mit Glaskuppel, Kreisel darin
saucer(b, .74, 1.30, "white", "navy", "signal", .42, "green", lamps=16, lamp="green")
dome(b, .47, (0, 1.42, 0), 1.0)
b.cyl(.12, .2, .16, (0, 1.46, 0), "steel")
for i, c in enumerate(("copper", "iron", "gold", "coal")):              # Proben in Glasroehren
    a = PI * (.25 + .5 * i)
    x, z = math.cos(a) * .66, math.sin(a) * .66
    b.cyl(.10, .10, .05, (x, 1.24, z), "metal", seg=16).cyl(.10, .10, .05, (x, 1.66, z), "metal", seg=16)
    lathe(b, [(.085, 0), (.085, .37)], "ice", (x, 1.27, z), seg=16, glow=GL)
    b.rock(.065, (x, 1.36, z), c, seed=i, sub=1).rock(.055, (x + .01, 1.48, z), c, seed=i + 5, sub=1)
screen(b, (.0, 1.26, .80), .46, .2, (-.5, 0, 0), "green")
b.rod((-.5, 1.4, -.5), (-.62, 2.15, -.62), .02, "metal").ball(.045, (-.62, 2.17, -.62), "red", glow=True, sub=2)
lathe(b, [(.0, 0), (.1, .02), (.19, .09), (.18, .1), (.08, .035), (0, .02)], "white", (.55, 1.72, -.55), (-.7, .5, 0), 20)
b.rod((.52, 1.4, -.52), (.55, 1.74, -.55), .025, "steel")
for s in (-1, 1):
    engine(b, (s * .82, .92, -.12), .10, shell="white")
b = M("aufteiler_dreh")                                                # Kreisel mit Scanstrahl, dreht um Y
b.ring(.36, .022, (0, 0, 0), "green", (0, 0, PI / 2), 36, True).ring(.30, .03, (0, 0, 0), "metal", (PI / 2.6, 0, 0), 36).ring(.24, .02, (0, 0, 0), "gold", (.5, 0, .4), 30)
b.crystal(.075, .26, (0, -.12, 0), "diamond", (0, 0, 0), True)
for x, z, _ in around(3, .33):
    b.ball(.035, (x, 0, z), "green", glow=True, sub=2)

b = port(foot(M("ofen"), "orange"))                                    # Schmelzofen: glueht aus allen Fugen, drei Raketenschlote
lathe(b, [(.66, .55), (.72, .75), (.72, .95), (.60, 1.35), (.44, 1.62), (.30, 1.72)], "dark", seg=30)
for y, r in ((.74, .725), (1.0, .715), (1.24, .64), (1.46, .55)):
    b.ring(r, .032, (0, y, 0), "steel", seg=30)
for x, z, a in around(10, .69, .31):
    if z < .5:
        b.box((.05, .2, .12), (x, .87, z), "warm", (0, -a, 0), .01, True)
for x, z, a in around(12, .60, .26):
    b.box((.12, .30, .03), (x * 1.06, 1.30, z * 1.06), "brick", (0, -a, 0), .008)
b.cyl(.31, .31, .05, (0, 1.74, 0), "orange", seg=28, bevel=0, glow=True).ring(.31, .05, (0, 1.75, 0), "steel", seg=26)
b.box((.62, .44, .16), (0, 1.40, .54), "steel", (-.35, 0, 0), .05).box((.44, .28, .05), (0, 1.41, .625), "orange", (-.35, 0, 0), 0, True)
for i in range(4):
    b.box((.035, .32, .05), (-.15 + i * .1, 1.41, .655), "ink", (-.35, 0, 0), .008)
for x, z in ((-.42, -.42), (.42, -.42), (0, -.60)):
    pipe(b, [(x, .7, z), (x, 1.5, z), (x * .8, 1.75, z * .85), (x * .8, 2.15, z * .85)], .075, "metal")
    lathe(b, [(.08, 0), (.10, .05), (.14, .2), (.125, .2), (.07, .05)], "steel", (x * .8, 2.13, z * .85), seg=20)
    b.cyl(.10, .10, .02, (x * .8, 2.27, z * .85), "warm", seg=16, bevel=0, glow=True)
b.cyl(.09, .09, .03, (.42, 1.02, .62), "white", (PI / 2, 0, 0), 20).box((.012, .07, .01), (.42, 1.04, .64), "red", (0, 0, -.6), 0)

b = port(foot(M("walzwerk"), "yellow"))                                # Walzwerk zwischen zwei Triebwerksgondeln
for s in (-1, 1):
    b.box((.17, 1.15, .84), (s * .60, 1.15, 0), "yellow", bevel=.06)
    b.cyl(.17, .17, .10, (s * .70, 1.02, 0), "metal", (0, 0, PI / 2)).cyl(.17, .17, .10, (s * .70, 1.46, 0), "metal", (0, 0, PI / 2))
    for y in (1.02, 1.46):
        b.cyl(.07, .07, .14, (s * .70, y, 0), "signal", (0, 0, PI / 2), 6)
    lathe(b, [(.05, -.60), (.13, -.45), (.17, -.1), (.17, .25), (.12, .42)], "white", (s * .80, 1.80, -.02), (-PI / 2, 0, 0), 24)
    b.ring(.172, .016, (s * .80, 1.80, .12), "signal", (PI / 2, 0, 0), 24)
    engine(b, (s * .80, 1.80, -.42), .12, (PI / 2, 0, 0), "steel")
    b.rod((s * .3, 1.72, .0), (s * .3, 2.05, 0), .05, "metal").rod((s * .3, 1.95, 0), (s * .3, 2.12, 0), .09, "steel")
b.box((1.36, .2, .62), (0, 1.80, 0), "dark", bevel=.06).box((1.0, .05, .64), (0, 1.80, 0), "warm", bevel=0, glow=True)
stripes(b, -.52, .52, 1.71, .325, .06, .02, 10)
b.box((.9, .08, .3), (0, 1.24, -.46), "steel", (-.25, 0, 0), .02)
screen(b, (.0, 1.92, .30), .3, .14, (-.4, 0, 0), "warm")
b = M("walzwerk_dreh")
b.cyl(.21, .21, .96, (0, 0, 0), "metal", (0, 0, PI / 2), 32, .03)
for i in range(4):
    b.ring(.212, .012, (-.33 + i * .22, 0, 0), "signal", (0, 0, PI / 2), 32)
for i in range(8):
    a = i * PI / 4
    b.box((.9, .02, .035), (0, math.cos(a) * .208, math.sin(a) * .208), "steel", (a, 0, 0), .006)

b = port(foot(M("schmiede"), "gold"))                                  # Goldschmiede: Krone unter der Kuppel, drei Laserarme
saucer(b, .72, 1.24, "white", "navy", "gold", .36, "warm", lamps=18)
b.cyl(.34, .38, .10, (0, 1.40, 0), "gold", seg=26).cyl(.26, .26, .03, (0, 1.465, 0), "warm", seg=28, bevel=0, glow=True)
b.ring(.17, .03, (0, 1.56, 0), "gold", seg=30).ring(.17, .018, (0, 1.63, 0), "gold", seg=30)
for i, (x, z, a) in enumerate(around(6, .17)):
    b.rod((x, 1.58, z), (x * 1.25, 1.78, z * 1.25), .028, "gold", .01, seg=8).ball(.026, (x * 1.27, 1.79, z * 1.27), "diamond" if i % 2 else "red", glow=i % 2 == 1, sub=2)
dome(b, .50, (0, 1.42, 0), 1.05, bars=3)
for x, z, a in around(3, .74, PI / 2 + PI):
    p, q, r = (x, 1.3, z), (x * 1.12, 1.95, z * 1.12), (x * .62, 2.16, z * .62)
    b.cyl(.11, .13, .12, p, "gold", seg=20).rod(p, q, .055, "white").ball(.085, q, "gold", sub=3).rod(q, r, .042, "metal").ball(.06, r, "steel", sub=2)
    b.rod(r, (x * .52, 2.02, z * .52), .03, "ink", .012).ball(.022, (x * .50, 1.99, z * .50), "red", glow=True, sub=1)
for s in (-1, 1):
    engine(b, (s * .80, .90, -.1), .10, shell="gold")

b = port(foot(M("presse"), "signal"))                                  # Presse: Raketen druecken den Stempel nach unten
for sx in (-1, 1):
    for sz in (-1, 1):
        b.rod((sx * .56, .55, sz * .46), (sx * .56, 2.02, sz * .46), .055, "metal").cyl(.09, .09, .10, (sx * .56, .62, sz * .46), "signal", seg=16)
        b.ring(.058, .012, (sx * .56, 1.3, sz * .46), "warm", seg=16, glow=True)
b.box((1.36, .16, 1.14), (0, 2.06, 0), "white", bevel=.06).box((1.40, .05, 1.18), (0, 2.06, 0), "signal", bevel=.02)
b.cyl(.23, .23, .34, (0, 2.24, 0), "steel", seg=28).ring(.23, .03, (0, 2.30, 0), "yellow", seg=28)
b.ball(.12, (0, 2.42, 0), "warm", glow=True)
b.box((.95, .12, .80), (0, .66, -.02), "steel", bevel=.03)
for i in range(3):
    b.box((.22, .10, .36), (-.28 + i * .28, .76, -.02), "brick", bevel=.02)
pipe(b, [(.62, 1.0, -.55), (.62, 1.6, -.62), (.3, 2.1, -.5), (.12, 2.25, -.15)], .035, "red")
screen(b, (-.36, 2.16, .59), .3, .15, (-.2, 0, 0), "cyan")
b = M("presse_dreh")                                                  # Stempel, Ursprung in seiner Mitte
b.box((.98, .16, .78), (0, -.12, 0), "steel", bevel=.04).box((1.02, .06, .82), (0, -.02, 0), "yellow", bevel=.02)
b.cyl(.15, .15, .5, (0, .24, 0), "metal", seg=24)
for s in (-1, 1):
    engine(b, (s * .44, .30, 0), .11, (PI, 0, 0), "white", False)

b = port(foot(M("brecher"), "red"))                                    # Brecher: Trichter, zwei Zahnwalzen, Schulterraketen
for s in (-1, 1):
    b.box((.09, .62, 1.16), (s * .60, 1.72, 0), "red", (0, 0, -s * .42), .03).box((1.16, .62, .09), (0, 1.72, s * .58), "red", (s * .42, 0, 0), .03)
    b.box((.12, .75, 1.0), (s * .56, 1.15, 0), "dark", bevel=.04)
    b.cyl(.2, .2, .08, (s * .66, 1.22, 0), "metal", (0, 0, PI / 2), 28).cyl(.09, .09, .12, (s * .68, 1.22, 0), "yellow", (0, 0, PI / 2), 6)
    engine(b, (s * .84, 1.30, -.40), .11, (.35, 0, 0), "white")
b.ring(.80, .03, (0, 1.99, 0), "metal", seg=4)
b.box((1.0, .55, .08), (0, 1.35, -.50), "dark", bevel=.03)
stripes(b, -.5, .5, 1.30, .50, .10, .03, 8)
for i in range(5):
    b.rock(.10 + i % 2 * .04, (-.36 + i * .18, 1.62 + i % 3 * .07, -.12 + i % 2 * .22), "stone", seed=i, sub=1)
b = M("brecher_dreh")
b.cyl(.17, .17, .96, (0, 0, 0), "steel", (0, 0, PI / 2), 24)
for i in range(6):
    for j in range(6):
        a = j * PI / 3 + i * .35
        b.cyl(.055, .005, .13, (-.40 + i * .16, math.cos(a) * .215, math.sin(a) * .215), "metal", (a, 0, 0), 4, 0)

b = port(foot(M("mischer"), "blue"))                                   # Betonmischer: Kugeltrommel auf Gabeln
for s in (-1, 1):
    b.box((.14, .95, .34), (s * .62, 1.02, 0), "blue", (0, 0, s * .10), .05)
    b.cyl(.15, .15, .16, (s * .60, 1.45, .02), "metal", (0, 0, PI / 2), 24)
    b.box((.04, .5, .06), (s * .705, 1.0, .10), "cyan", (0, 0, s * .10), 0, True)
b.box((1.2, .16, .3), (0, .66, -.42), "white", bevel=.05)
engine(b, (0, 1.30, -.66), .16, (PI / 2, 0, 0), "white")
pipe(b, [(.4, .6, -.6), (.4, 1.0, -.72), (.12, 1.28, -.70)], .035, "yellow")
screen(b, (0, 1.24, .74), .34, .14, (-.4, 0, 0), "cyan")
b = M("mischer_dreh")                                                 # dreht um Z
lathe(b, [(.12, -.50), (.36, -.42), (.52, -.15), (.54, .08), (.44, .34), (.27, .52), (.24, .56), (.20, .52)], "white", (0, 0, 0), (PI / 2, 0, 0), 36)
b.ring(.545, .035, (0, 0, .0), "metal", (PI / 2, 0, 0), 40)
b.cyl(.21, .21, .03, (0, 0, .52), "concrete", (PI / 2, 0, 0), 24, 0)
for i in range(6):
    a = i * PI / 3
    b.box((.09, .05, .42), (math.cos(a) * .50, math.sin(a) * .50, .17), "blue", (0, 0, a + PI / 2), .015)
    b.ball(.03, (math.cos(a) * .40, math.sin(a) * .40, -.37), "cyan", glow=True, sub=1)

# ---------- Logistik ----------
def belt(m, path, side):                                               # Band entlang einer Linie: Gurt, Rollen, Seitenwangen mit Leuchtstreifen
    n = len(path)
    for i in range(n - 1):
        (x0, z0), (x1, z1) = path[i], path[i + 1]
        mx, mz, a, l = (x0 + x1) / 2, (z0 + z1) / 2, math.atan2(x1 - x0, z1 - z0), math.hypot(x1 - x0, z1 - z0)
        wide = l * 1.02
        o, u = side(i)                                                 # Laenge innen und aussen
        for s, k in ((-1, o), (1, u)):
            c = lambda d, y: (mx + math.cos(a) * d * s, y, mz - math.sin(a) * d * s)
            m.box((.09, .20, wide * k), c(.545, .53), "white", (0, a, 0), .02)
            m.box((.02, .05, wide * k), c(.595, .55), "signal", (0, a, 0), 0, True)
            m.box((.10, .05, wide * k), c(.545, .42), "steel", (0, a, 0), 0)
        bm = bmesh.new()
        ca, sa = [], []
        def pt(q, w, y):
            j = min(max(q, 0), n - 1)
            d = Vector((path[min(j + 1, n - 1)][0] - path[max(j - 1, 0)][0], 0, path[min(j + 1, n - 1)][1] - path[max(j - 1, 0)][1])).normalized()
            return (path[j][0] + d.z * w, y, path[j][1] - d.x * w)
        v = [bm.verts.new(p) for p in (pt(i, -.5, .555), pt(i, .5, .555), pt(i + 1, .5, .555), pt(i + 1, -.5, .555))]
        bm.faces.new(v)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bm.faces[:][0].normal.y < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        m.add(bm, "ink" if i % 2 else "black")
        m.box((.98, .012, .03), (mx, .56, mz), "dark", (0, a, 0), 0)
        m.rod((mx - math.cos(a) * .5, .47, mz + math.sin(a) * .5), (mx + math.cos(a) * .5, .47, mz - math.sin(a) * .5), .05, "steel", seg=8)
    return m


b = belt(M("band"), [(0, -.825 + i * 1.65 / 8) for i in range(9)], lambda i: (1, 1))
for s in (-1, 1):
    for z in (-.55, .55):
        b.box((.10, .44, .14), (s * .52, .20, z), "navy", bevel=.03).cyl(.09, .11, .05, (s * .52, .02, z), "metal", seg=12)
b.box((1.0, .05, .10), (0, .24, 0), "steel", bevel=.02)
for name, s in (("kurve_l", 1), ("kurve_r", -1)):
    pts = [(s * (.825 - .825 * math.sin(t * PI / 16)), .825 - .825 * math.cos(t * PI / 16)) for t in range(9)]
    k = (.34, 1.66)
    b = belt(M(name), pts, lambda i: ((k[1], k[0]) if s > 0 else k))
    for x, z in ((s * .62, -.40), (-.40 * s, .62), (s * .40, .40)):
        b.box((.12, .44, .12), (x, .20, z), "navy", bevel=.03).cyl(.09, .11, .05, (x, .02, z), "metal", seg=12)


def gate(name, color, arrows):                                         # kleines Ufo schwebt ueber dem Feld, Kisten fahren darunter durch
    b = M(name)
    b.box((1.5, .10, 1.5), (0, .05, 0), "steel", bevel=.03).box((1.40, .30, 1.40), (0, .28, 0), "navy", bevel=.08).box((1.30, .10, 1.30), (0, .50, 0), "ink", bevel=.03)
    b.box((1.44, .05, 1.44), (0, .40, 0), color, bevel=0, glow=True)
    b.ring(.34, .02, (0, .56, 0), color, seg=28, glow=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.rod((sx * .66, .10, sz * .66), (sx * .62, 1.10, sz * .62), .055, "white").rod((sx * .62, 1.10, sz * .62), (sx * .42, 1.42, sz * .42), .045, "metal").ball(.07, (sx * .62, 1.10, sz * .62), color, sub=2)
            b.cyl(.10, .12, .05, (sx * .66, .12, sz * .66), "metal", seg=14)
    saucer(b, .56, 1.45, "white", "navy", color, .30, color, lamps=12, lamp=color)
    b.cyl(.22, .25, .05, (0, 1.65, 0), "ink", seg=28)
    for a in arrows:
        c, s = math.sin(a), math.cos(a)
        at = lambda x, z: (c * z + s * x, 1.70, s * z - c * x)
        b.box((.05, .03, .16), at(0, .22), color, (0, a, 0), 0, True)
        for q in (-1, 1):
            b.box((.05, .03, .13), at(q * .035, .31), color, (0, a - q * .78, 0), 0, True)
    return b


gate("verteiler", "cyan", (0, PI / 2, -PI / 2))
gate("zusammen", "green", (0,)).cyl(.07, .07, .10, (0, 1.72, -.05), "green", seg=16, glow=True)
b = gate("sortierer", "pink", (0, PI / 2))
b.ball(.13, (0, 1.74, -.02), "white", (1, .8, 1)).ball(.07, (0, 1.77, .07), "cyan", glow=True)

b = foot(M("einwurf"), "green")                                        # Einwurf: Kapselpacker mit grossem Schlund
port(b)
lathe(b, [(.42, .55), (.50, .9), (.72, 1.36), (.76, 1.44), (.70, 1.44), (.44, 1.0), (.30, .9)], "white", seg=30)
b.ring(.73, .035, (0, 1.45, 0), "green", seg=32, glow=True).ring(.56, .03, (0, 1.05, 0), "signal", seg=30).cyl(.40, .40, .03, (0, 1.02, 0), "ink", seg=32, bevel=0)
for x, z, a in around(6, .52, .26):
    b.rod((x * .86, .62, z * .86), (x * 1.42, 1.36, z * 1.42), .035, "steel", seg=6)
for i in range(3):
    b.ring(.38 - i * .09, .012, (0, 1.05 + i * .0, 0), "signal", seg=28, glow=True)
for s in (-1, 1):
    b.cyl(.13, .13, .5, (s * .62, .98, -.52), "glass", seg=20).ball(.13, (s * .62, 1.23, -.52), "metal").cyl(.14, .14, .06, (s * .62, .74, -.52), "metal", seg=20)
    b.ring(.135, .015, (s * .62, 1.0, -.52), "green", seg=20, glow=True)

b = M("rampe")                                                         # Verladerampe: Startplatz mit Turm, Kapseln fliegen zur Station
b.box((1.55, .12, 1.55), (0, .06, 0), "steel", bevel=.03).cyl(.74, .78, .40, (0, .30, 0), "navy", seg=8, bevel=.05)
b.ring(.72, .03, (0, .48, 0), "warm", seg=30, glow=True).cyl(.62, .66, .10, (0, .53, 0), "metal", seg=30)
b.cyl(.40, .46, .06, (0, .60, 0), "ink", seg=26).cyl(.30, .30, .03, (0, .64, 0), "orange", seg=28, bevel=0, glow=True)
for x, z, a in around(8, .56):
    b.box((.10, .03, .05), (x, .595, z), "yellow" if int(a * 4 / PI + .5) % 2 else "ink", (0, -a, 0), 0)
for s in (-1, 1):
    b.box((.12, 2.0, .12), (s * .60, 1.45, .56), "white", bevel=.03)
    for i in range(5):
        b.rod((s * .60, .70 + i * .36, .60), (s * .42, .88 + i * .36, .50), .018, "steel", seg=6)
    b.rod((s * .42, .55, .50), (s * .42, 2.4, .50), .022, "metal", seg=8)
    b.box((.30, .07, .08), (s * .46, 1.75, .40), "red", (0, s * .5, 0), .02).ball(.05, (s * .60, 2.5, .56), "red", glow=True, sub=2)
b.box((1.32, .12, .14), (0, 2.42, .56), "white", bevel=.03)
stripes(b, -.55, .55, 2.42, .64, .08, .02, 10)
screen(b, (0, 2.18, .60), .5, .22, (0, 0, 0), "green")

for name, col, lamp in (("dock", "signal", "cyan"), ("dock2", "gold", "warm")):   # Landeplatz der Roboter
    b = port(foot(M(name), col))
    lathe(b, [(.62, .55), (.68, .62), (.68, .74), (.56, .84), (.50, .84), (.46, .78)], "white", seg=30)
    b.ring(.60, .028, (0, .83, 0), lamp, seg=30, glow=True).cyl(.46, .46, .03, (0, .79, 0), "ink", seg=32, bevel=0).ring(.24, .02, (0, .81, 0), lamp, seg=28, glow=True)
    for s in (-1, 1):
        pipe(b, [(s * .60, .6, -.60), (s * .66, 1.4, -.60), (s * .52, 1.85, -.45)], .05, "metal")
        b.box((.20, .10, .16), (s * .46, 1.90, -.38), col, (.4, 0, 0), .03).ball(.045, (s * .42, 1.86, -.28), lamp, glow=True, sub=2)
    b.cyl(.05, .07, .5, (0, 1.2, -.64), "steel", seg=14)
    lathe(b, [(0, 0), (.12, .02), (.24, .11), (.23, .13), (.10, .04), (0, .03)], "white", (0, 1.42, -.64), (-.8, 0, 0), 24)
    b.ball(.03, (0, 1.56, -.76), "red", glow=True, sub=1)

# ---------- Roboter ----------
def face(b, y, z, w, color="cyan", r=.075):                            # Gesicht: dunkle Scheibe, zwei grosse Augen, Laecheln
    b.ball(w, (0, y, z - w * .55), "ink", (1, .68, .75))
    for s in (-1, 1):
        b.ball(r, (s * w * .42, y + w * .06, z + w * .06), color, (.85, 1.15, .45), True, 2)
    for i in range(5):
        t = (i - 2) * .28
        b.ball(r * .22, (math.sin(t) * w * .30, y - w * .22 - math.cos(t) * w * .10 + w * .06, z + w * .12), color, glow=True, sub=1)


b = M("roboter")                                                       # Grabroboter: rundes Ufo mit Schaufelhaenden
saucer(b, .50, .30, "white", "navy", "signal", .34, "cyan", lamps=12, lamp="cyan")
b.ball(.34, (0, .56, 0), "white", (1, .92, 1))
face(b, .58, .27, .26)
b.ring(.345, .018, (0, .56, 0), "signal", (PI / 2, 0, 0), 32)
b.rod((0, .85, 0), (0, 1.05, 0), .015, "metal").ball(.05, (0, 1.08, 0), "pink", glow=True, sub=2)
for s in (-1, 1):
    b.ball(.085, (s * .36, .58, 0), "signal").rod((s * .40, .50, .05), (s * .52, .24, .30), .04, "metal").ball(.055, (s * .52, .24, .30), "signal", sub=2)
    lathe(b, [(0, -.02), (.10, .0), (.16, .10), (.145, .10), (.09, .02), (0, 0)], "steel", (s * .50, .08, .40), (.9, 0, 0), 16)
    engine(b, (s * .36, .12, -.32), .08, (.25, 0, 0), "white")
b = M("roboter2")                                                      # Erzroboter: Bohrer unten, Suchscheinwerfer, goldene Baender
saucer(b, .54, .40, "yellow", "navy", "gold", .38, "warm", lamps=14)
b.ball(.32, (0, .66, 0), "yellow", (1, .9, 1)).ring(.325, .03, (0, .60, 0), "ink", seg=26)
face(b, .70, .25, .25, "warm")
for i in range(7):
    b.ring(.20 - i * .026, .028, (0, .14 - i * .07, 0), "metal", (.28, 0, 0), 20)
b.cyl(.004, .19, .56, (0, -.09, 0), "steel", seg=18, bevel=0)
for s in (-1, 1):
    engine(b, (s * .60, .42, -.10), .11, (0, 0, 0), "white")
    b.rod((s * .20, .92, -.05), (s * .30, 1.14, -.05), .014, "metal").ball(.04, (s * .30, 1.16, -.05), "warm", glow=True, sub=2)
b.cyl(.07, .09, .10, (0, .98, .10), "steel", (PI / 2, 0, 0), 16).cyl(.075, .075, .02, (0, .98, .16), "warm", (PI / 2, 0, 0), 16, 0, True)
b = M("mini_flug")                                                     # Flitzer: winziges Ufo mit Kulleraugen und Saugruessel
saucer(b, .30, .20, "pink", "navy", "white", .22, "pink", lamps=9, lamp="cyan")
b.ball(.215, (0, .36, 0), "white", (1, .95, 1))
face(b, .38, .175, .165, "cyan", .056)
for s in (-1, 1):
    b.rod((s * .10, .54, 0), (s * .17, .68, 0), .010, "metal").ball(.034, (s * .17, .69, 0), "pink", glow=True, sub=2)
    b.ball(.05, (s * .225, .36, 0), "pink", sub=2)
    engine(b, (s * .25, .12, -.12), .048, (.2, 0, 0), "white")
lathe(b, [(.05, 0), (.06, -.10), (.11, -.17), (.09, -.17), (.04, -.08)], "steel", (0, .10, 0), seg=16)
b = M("mini_fahr")                                                     # Kehrli: kleiner Rover mit Buerste vorn und Raketenrucksack
for s in (-1, 1):
    b.box((.12, .20, .52), (s * .24, .11, 0), "black", bevel=.09)
    for z in (-.15, 0, .15):
        b.cyl(.06, .06, .03, (s * .305, .11, z), "cyan", (0, 0, PI / 2), 14)
b.box((.40, .16, .46), (0, .21, 0), "blue", bevel=.05).ball(.215, (0, .44, 0), "white", (1, .92, 1))
face(b, .46, .175, .165, "warm", .056)
b.ring(.22, .014, (0, .42, 0), "blue", seg=24)
b.cyl(.08, .08, .52, (0, .09, .34), "yellow", (0, 0, PI / 2), 20)
for i in range(7):
    for j in range(7):
        a = j * 2 * PI / 7 + i * .4
        b.rod((-.22 + i * .073, .09, .34), (-.22 + i * .073, .09 + math.cos(a) * .115, .34 + math.sin(a) * .115), .012, "orange", .006, seg=3)
for s in (-1, 1):
    b.rod((s * .20, .20, .16), (s * .27, .10, .34), .022, "metal")
    engine(b, (s * .09, .32, -.23), .052, (PI / 2.6, 0, 0), "white")
b.rod((.08, .62, 0), (.12, .78, 0), .010, "metal").ball(.034, (.12, .79, 0), "warm", glow=True, sub=2)

# ---------- Strom ----------
b = M("windrad")
foot(b, "cyan")
lathe(b, [(.34, .55), (.22, .8), (.13, 1.6), (.09, 3.0), (.08, 4.35)], "white", seg=28)
for y in (1.0, 1.9, 2.8, 3.6):
    b.ring(.205 - y * .032, .018, (0, y, 0), "cyan", seg=24, glow=True)
lathe(b, [(.03, -.42), (.14, -.30), (.17, 0), (.15, .24), (.10, .30)], "white", (0, 4.62, 0), (PI / 2, 0, 0), 24)
b.box((.03, .34, .30), (0, 4.82, -.32), "signal", (-.3, 0, 0), .01).ball(.04, (0, 4.82, 0), "red", glow=True, sub=2)
for x, z in ((-.5, 0), (.5, 0)):
    b.box((.26, .34, .5), (x, .72, z), "dark", bevel=.05).box((.20, .05, .4), (x, .90, z), "cyan", bevel=0, glow=True)
b = M("windrad_dreh")
lathe(b, [(.12, -.05), (.13, .02), (.08, .14), (0, .2)], "signal", (0, 0, 0), (PI / 2, 0, 0), 24)
for i in range(3):
    a = i * 2 * PI / 3
    bm = bmesh.new()
    rows = []
    for y, w, d in ((.08, .07, .03), (.30, .17, .035), (.8, .13, .025), (1.45, .06, .012), (1.62, .015, .006)):
        rows.append([bm.verts.new((x * w, y, z * d + y * .03)) for x, z in ((-1, 0), (0, 1), (1.3, 0), (0, -1))])
    for r0, r1 in zip(rows, rows[1:]):
        for j in range(4):
            bm.faces.new((r0[j], r0[(j + 1) % 4], r1[(j + 1) % 4], r1[j]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.transform(Matrix.Rotation(a, 4, "Z"))
    b.add(bm, "white", False, 60)
    b.ball(.03, (-math.sin(a) * 1.60, math.cos(a) * 1.60, .05), "cyan", glow=True, sub=1)

# ---------- Fahrzeuge ----------
b = M("minibagger")                                                    # Ufo-Bagger: Untertasse, Glaskuppel, drei Duesen
saucer(b, 1.32, .95, "white", "navy", "signal", .56, "signal", lamps=22)
for x, z, a in around(3, .92, PI / 2 + PI):
    engine(b, (x, .55, z), .20, shell="white")
for x, z, a in around(4, 1.02, PI / 4):
    b.rod((x * .8, .85, z * .8), (x * 1.12, .16, z * 1.12), .055, "metal").cyl(.15, .19, .08, (x * 1.14, .10, z * 1.14), "steel", seg=18).ball(.08, (x * .8, .82, z * .8), "signal", sub=2)
b.cyl(.60, .66, .14, (0, 1.20, 0), "dark", seg=28).cyl(.52, .52, .03, (0, 1.27, 0), "ink", seg=32, bevel=0)
dome(b, .86, (0, 1.26, -.05), 1.72, bars=2)
b.box((.44, .40, .10), (0, 1.52, -.42), "signal", (-.12, 0, 0), .04).box((.44, .10, .36), (0, 1.34, -.24), "signal", bevel=.04)
b.box((.5, .18, .14), (0, 1.42, .56), "dark", (-.5, 0, 0), .03)
for i in range(4):
    b.ball(.022, (-.15 + i * .1, 1.53, .55), ("green", "warm", "red", "cyan")[i], glow=True, sub=1)
stripes(b, -.42, .42, .93, 1.375, .11, .03, 8)
b.box((.44, .34, .36), (.349, .98, 1.04), "yellow", bevel=.06).cyl(.13, .13, .52, (.349, 1.0, .98), "metal", (0, 0, PI / 2), 20)
for s in (-1, 1):
    b.cyl(.09, .11, .08, (s * .80, 1.20, .80), "steel", (PI / 2 - .5, 0, 0), 18).cyl(.085, .085, .02, (s * .80, 1.22, .845), "warm", (PI / 2 - .5, 0, 0), 18, 0, True)
    b.box((.05, .30, .60), (s * .95, 1.22, -.72), "signal", (.25, s * .4, 0), .02)


def bucket(b, w, y, z, k, teeth, col="steel"):                         # Schaufel mit gewoelbtem Ruecken und Zaehnen
    n = 8
    for i in range(n):
        a = -.5 + i * 2.6 / n
        b.box((w, .05 * k, .30 * k), (0, y + math.cos(a + 1.9) * .42 * k, z + math.sin(a + 1.9) * .42 * k), col, (a + 1.9 + PI / 2 - PI / 2, 0, 0), .01)
    for s in (-1, 1):
        b.cyl(.44 * k, .44 * k, .05 * k, (s * w / 2, y, z), col, (0, 0, PI / 2), 28, .012)
        b.ring(.44 * k, .022 * k, (s * w / 2, y, z), "yellow", (0, 0, PI / 2), 28)
    for i in range(teeth):
        b.cyl(.055 * k, .012, .26 * k, (-w / 2 + w * (i + .5) / teeth, y - .40 * k, z + .26 * k), "metal", (PI / 2 + .5, 0, 0), 4, 0)


def boom(b, pts, w, col):                                              # Ausleger aus Kastenteilen mit Gelenken und Hydraulik
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        p, q = Vector((0, *p)), Vector((0, *q))
        d = q - p
        a = math.atan2(-d.y, d.z)
        b.box((w * (1 - i * .15), w * 1.25 * (1 - i * .12), d.length), tuple((p + q) / 2), col, (a, 0, 0), w * .16)
        b.box((w * 1.02 * (1 - i * .15), w * .22, d.length * .8), tuple((p + q) / 2), "white", (a, 0, 0), .01)
    for p in pts:
        b.cyl(w * .72, w * .72, w * 1.25, (0, *p), "dark", (0, 0, PI / 2), 22).cyl(w * .32, w * .32, w * 1.4, (0, *p), "metal", (0, 0, PI / 2), 6)


b = M("minibagger_arm")
boom(b, [(0, 0), (.72, .62), (.40, 1.42), (-.18, 1.62)], .20, "yellow")
for s in (-1, 1):
    b.rod((s * .10, .15, .30), (s * .10, .78, .52), .035, "metal").rod((s * .10, .05, .20), (s * .10, .45, .40), .055, "steel")
b.rod((0, .92, .70), (0, .62, 1.36), .045, "metal")
b.ring(.16, .02, (0, .72, .62), "warm", (0, 0, PI / 2), 22, True)
bucket(b, .62, -.42, 1.70, .72, 4)

b = M("bagger")                                                        # Raketenbagger: Ketten, Glaskanzel, zwei grosse Booster
for s in (-1, 1):
    b.box((.62, .80, 3.4), (s * 1.18, .42, 0), "black", bevel=.36)
    for i in range(17):
        b.box((.70, .05, .11), (s * 1.18, .845, -1.36 + i * .17), "steel", bevel=0).box((.70, .05, .11), (s * 1.18, .01, -1.36 + i * .17), "steel", bevel=0)
    for i in range(5):
        b.cyl(.27, .27, .09, (s * 1.50, .42, -1.2 + i * .6), "metal", (0, 0, PI / 2), 24).cyl(.12, .12, .13, (s * 1.51, .42, -1.2 + i * .6), "signal", (0, 0, PI / 2), 6)
    b.box((.10, .10, 2.7), (s * 1.47, .80, 0), "yellow", bevel=.03)
b.box((1.9, .36, 2.3), (0, .80, 0), "navy", bevel=.06).cyl(.86, .86, .20, (0, 1.04, 0), "metal", seg=30).ring(.88, .035, (0, 1.10, 0), "warm", seg=30, glow=True)
b.box((2.6, .62, 3.0), (0, 1.46, -.45), "yellow", bevel=.18).box((2.66, .10, 3.06), (0, 1.40, -.45), "ink", bevel=.03)
b.box((1.25, .75, 1.7), (.62, 2.02, -.95), "yellow", bevel=.16)
for i in range(5):
    b.box((.9, .035, .12), (.62, 2.41, -1.5 + i * .24), "ink", bevel=.008)
vent(b, (1.26, 2.0, -.95), 1.1, .4, 5, PI / 2)
b.box((2.4, .60, .55), (0, 1.62, -2.05), "dark", bevel=.2)
stripes(b, -1.0, 1.0, 1.62, -2.335, .16, .03, 12)
b.cyl(.88, .92, .14, (-.715, 1.80, .02), "dark", seg=30)
dome(b, .92, (-.715, 1.86, 0), 1.72, bars=2)
b.box((.46, .5, .12), (-.715, 2.15, -.45), "signal", (-.1, 0, 0), .05).box((.46, .12, .4), (-.715, 1.95, -.26), "signal", bevel=.04)
b.box((.62, .22, .16), (-.715, 2.02, .62), "ink", (-.5, 0, 0), .03).box((.5, .03, .10), (-.715, 2.12, .60), "cyan", (-.5, 0, 0), 0, True)
for s in (-1, 1):                                                      # Booster
    x = s * 1.42
    lathe(b, [(0, 1.15), (.10, 1.05), (.22, .75), (.27, .4), (.27, -.55), (.22, -.70)], "white", (x, 2.10, -1.30), (-PI / 2 - .25, 0, 0) if False else (PI / 2 - .25, 0, 0), 30)
    b.box((.30, .16, .8), (s * 1.28, 1.92, -1.2), "steel", (.25, 0, 0), .04)
    e = Euler((PI / 2 - .25, 0, 0)).to_matrix()
    c = lambda y: tuple(Vector((x, 2.10, -1.30)) + e @ Vector((0, y, 0)))
    for y in (.55, .1, -.4):
        b.ring(.275, .025, c(y), "signal" if y != .1 else "warm", (PI / 2 - .25, 0, 0), 30, y == .1)
    engine(b, c(-.66), .26, (PI / 2 - .25, 0, 0), "steel")
    for q in (0, 1, 2):
        a = q * 2 * PI / 3 + PI / 6
        b.box((.03, .5, .22), tuple(Vector(c(-.35)) + e @ Vector((math.cos(a) * .36, 0, math.sin(a) * .36))), "red", (PI / 2 - .25, 0, 0), .01)
b.box((.62, .60, .60), (.55, 1.56, .66), "dark", bevel=.08).cyl(.20, .20, .80, (.55, 1.54, .66), "metal", (0, 0, PI / 2), 24)
for x in (-1.12, 1.12):
    b.cyl(.13, .13, .10, (x, 1.52, 1.06), "steel", (PI / 2, 0, 0), 20).cyl(.12, .12, .02, (x, 1.52, 1.12), "warm", (PI / 2, 0, 0), 20, 0, True)
b.cyl(.09, .09, .12, (.62, 2.46, -.35), "steel", seg=18).ball(.09, (.62, 2.55, -.35), "orange", (1, 1.2, 1), True)
b = M("bagger_arm")
boom(b, [(0, 0), (1.55, 1.15), (1.80, 2.15), (.35, 3.15)], .36, "yellow")
for s in (-1, 1):
    b.rod((s * .20, .15, .55), (s * .20, 1.35, 1.25), .06, "metal").rod((s * .20, .05, .45), (s * .20, .75, .90), .095, "dark")
b.rod((0, 2.12, 1.55), (0, 1.60, 2.70), .07, "metal").rod((0, 2.15, 1.45), (0, 1.92, 2.05), .10, "dark")
pipe(b, [(.21, .3, .2), (.22, 1.5, 1.0), (.22, 1.9, 1.9), (.2, .9, 2.85)], .03, "red")
b.ring(.29, .03, (0, 1.55, 1.15), "warm", (0, 0, PI / 2), 26, True).ring(.27, .03, (0, 1.80, 2.15), "warm", (0, 0, PI / 2), 26, True)
bucket(b, 1.45, -.10, 3.30, 1.25, 6)

b = M("schaufelrad")                                                   # Mutterschiff mit Schaufelrad: vier Triebwerke, Bruecke aus Glas
for s in (-1, 1):
    b.box((.95, 1.05, 5.2), (s * 1.85, .56, 0), "black", bevel=.48)
    for i in range(23):
        b.box((1.04, .06, .13), (s * 1.85, 1.11, -2.2 + i * .2), "steel", bevel=0).box((1.04, .06, .13), (s * 1.85, .02, -2.2 + i * .2), "steel", bevel=0)
    for i in range(6):
        b.cyl(.36, .36, .10, (s * 2.36, .55, -2 + i * .8), "metal", (0, 0, PI / 2), 28).cyl(.15, .15, .14, (s * 2.37, .55, -2 + i * .8), "signal", (0, 0, PI / 2), 6)
b.box((3.0, .5, 3.6), (0, 1.25, 0), "navy", bevel=.08).cyl(1.3, 1.3, .24, (0, 1.6, 0), "metal", seg=36).ring(1.32, .05, (0, 1.66, 0), "warm", seg=36, glow=True)
lathe(b, [(1.3, -.55), (2.0, -.35), (2.35, 0), (2.38, .10), (2.0, .55), (1.5, .85), (1.2, .92)], "white", (0, 2.25, -.8), seg=40, scale=(1, 1, 1.12))
b.ring(2.38, .07, (0, 2.32, -.8), "signal", seg=40)
for x, z, a in around(26, 2.30):
    b.ball(.055, (x, 2.18, -.8 + z * 1.12), "warm", glow=True, sub=1)
for x, z, a in around(12, 1.75, .13):
    b.box((.62, .012, .03), (x, 2.99 - .06, -.8 + z * 1.12), "steel", (0, -a, -.62), 0)
b.cyl(1.05, 1.12, .16, (-.99, 3.0, .0), "dark", seg=26)
dome(b, 1.08, (-.99, 3.06, 0), 1.45, bars=3)
b.box((.5, .55, .14), (-.99, 3.36, -.5), "signal", (-.1, 0, 0), .05).box((.8, .26, .18), (-.99, 3.24, .72), "ink", (-.5, 0, 0), .03).box((.66, .03, .12), (-.99, 3.36, .70), "cyan", (-.5, 0, 0), 0, True)
b.box((1.1, .8, 1.6), (.95, 3.15, -.6), "yellow", bevel=.18)
vent(b, (1.51, 3.15, -.6), 1.2, .5, 6, PI / 2)
for x in (-1.5, -.55, .55, 1.5):
    lathe(b, [(.10, .9), (.30, .6), (.36, .1), (.34, -.45)], "white", (x, 2.35, -3.15), (PI / 2, 0, 0), 28)
    b.ring(.365, .035, (x, 2.35, -3.05), "signal", (PI / 2, 0, 0), 28)
    engine(b, (x, 2.35, -3.62), .32, (PI / 2, 0, 0), "steel")
for s in (-1, 1):
    b.rod((s * .7, 2.9, -1.5), (s * .25, 6.2, -.5), .12, "white").rod((s * .25, 6.2, -.5), (s * .55, 2.6, 4.9), .045, "metal").rod((s * .25, 6.2, -.5), (s * .8, 3.1, -3.0), .045, "metal")
    b.box((.22, .44, 5.0), (s * .62, 2.5, 3.0), "yellow", bevel=.06).box((.03, .08, 4.6), (s * .745, 2.5, 3.0), "warm", bevel=0, glow=True)
    for i in range(8):
        b.rod((s * .62, 2.72, .8 + i * .6), (s * .62, 3.05, 1.1 + i * .6), .03, "steel", seg=6).rod((s * .62, 3.05, 1.1 + i * .6), (s * .62, 2.72, 1.4 + i * .6), .03, "steel", seg=6)
    b.rod((s * .62, 3.05, 1.0), (s * .62, 3.05, 5.4), .04, "steel", seg=8)
b.box((.9, .06, 4.4), (0, 2.60, 2.9), "black", bevel=0)
for i in range(6):
    b.box((1.2, .12, .12), (0, 2.42, 1.2 + i * .75), "steel", bevel=.02)
b.ball(.22, (0, 6.25, -.5), "signal").ball(.12, (0, 6.55, -.5), "red", glow=True).cyl(.14, .14, 1.4, (0, 2.5, 5.6), "metal", (0, 0, PI / 2), 20)
b = M("schaufelrad_dreh")                                              # Rad, Achse X
for s in (-1, 1):
    b.ring(1.36, .10, (s * .30, 0, 0), "yellow", (0, 0, PI / 2), 36).ring(.72, .05, (s * .30, 0, 0), "white", (0, 0, PI / 2), 36)
b.cyl(.38, .38, .84, (0, 0, 0), "dark", (0, 0, PI / 2), 32).cyl(.20, .20, .96, (0, 0, 0), "signal", (0, 0, PI / 2), 6).ring(.39, .03, (.36, 0, 0), "warm", (0, 0, PI / 2), 32, True).ring(.39, .03, (-.36, 0, 0), "warm", (0, 0, PI / 2), 32, True)
for i in range(10):
    a = i * PI / 5
    y, z = math.cos(a), math.sin(a)
    for s in (-1, 1):
        b.rod((s * .30, y * .34, z * .34), (s * .30, y * 1.32, z * 1.32), .05, "steel", seg=10)
    b.box((.90, .50, .10), (0, y * 1.62, z * 1.62), "steel", (a, 0, 0), .03).box((.90, .10, .46), (0, y * 1.45 + z * .2, z * 1.45 - y * .2), "steel", (a, 0, 0), .03)
    for s in (-1, 1):
        b.box((.06, .42, .42), (s * .43, y * 1.60 + z * .18, z * 1.60 - y * .18), "yellow", (a, 0, 0), .02)
    for q in range(4):
        b.cyl(.05, .012, .22, (-.33 + q * .22, y * 1.95, z * 1.95), "metal", (a, 0, 0), 4, 0)

# ---------- Ausruestung ----------
b = M("rucksack")                                                      # Jetpack: zwei Tanks, Duesen, Fluegel
b.box((.34, .52, .16), (0, .02, .02), "navy", bevel=.05).box((.24, .10, .03), (0, .16, .11), "cyan", bevel=0, glow=True)
for s in (-1, 1):
    lathe(b, [(.05, -.30), (.13, -.26), (.145, -.1), (.145, .2), (.11, .32), (.04, .40), (0, .42)], "white", (s * .22, .02, 0), seg=24)
    b.ring(.148, .016, (s * .22, .16, 0), "signal", seg=24).ring(.148, .012, (s * .22, -.06, 0), "warm", seg=24, glow=True)
    engine(b, (s * .22, -.30, 0), .10, shell="steel")
    b.box((.30, .22, .025), (s * .44, .02, .03), "signal", (0, 0, s * .5), .01).box((.06, .24, .03), (s * .58, .10, .03), "yellow", (0, 0, s * .5), .01)
b.rod((0, .3, 0), (0, .44, 0), .018, "metal").ball(.035, (0, .46, 0), "red", glow=True, sub=2)
b = M("besen")                                                        # Kapselbesen
b.rod((0, -.45, 0), (0, .72, 0), .026, "signal").cyl(.034, .034, .22, (0, -.30, 0), "ink", seg=14).ball(.035, (0, -.46, 0), "warm", glow=True, sub=2)
b.box((.62, .10, .13), (0, .76, 0), "white", bevel=.03).box((.56, .03, .02), (0, .77, .07), "cyan", bevel=0, glow=True)
for i in range(13):
    for z in (-.035, .035):
        b.rod((-.27 + i * .045, .80, z), (-.30 + i * .05, 1.02, z * 1.8), .016, "yellow" if i % 2 else "orange", .010, seg=5)


# ---------- Kapseln und Bloecke ----------
for n, c in (("erde", "soil"), ("lehm", "clay"), ("stein", "stone"), ("tief", "deep"), ("kohle", "coal"), ("kupfererz", "copper"), ("eisenerz", "iron"), ("golderz", "gold"), ("sand", "sand"), ("kies", "gravel")):
    b = M("kapsel_" + n)                                               # liegende Kapsel: Material hinter Rippen, helle Kappen
    q = (0, .20, 0)
    lathe(b, [(.165, -.17), (.165, .17)], c, q, (PI / 2, 0, 0), 20)
    for s in (-1, 1):
        lathe(b, [(.18, 0), (.18, .05), (.15, .13), (.08, .185), (0, .20)], "white", (0, .20, s * .13), (s * PI / 2, 0, 0), 20)
        b.ring(.185, .016, (0, .20, s * .135), "signal", (PI / 2, 0, 0), 20)
    for i in range(4):
        a = i * PI / 2 + PI / 4
        b.box((.03, .02, .26), (math.cos(a) * .172, .20 + math.sin(a) * .172, 0), "metal", (0, 0, a + PI / 2), 0)
    b.rock(.10, (.05, .30, .02), c, seed=2, sub=1).rock(.08, (-.09, .27, -.05), c, seed=3, sub=1)
for n, c in (("ziegel", "brick"), ("beton", "concrete"), ("glas", "ice"), ("kupfer", "copper"), ("eisen", "metal"), ("gold", "gold"), ("stahl", "steel"), ("kupferblech", "copper2"), ("eisenblech", "blech"), ("traeger", "beam"), ("ring", "gold")):
    b = M("block_" + n)
    if n in ("kupferblech", "eisenblech"):
        for i in range(4):
            b.box((.46, .055, .46), (0, .06 + i * .085, 0), c, bevel=.012)
        b.box((.06, .36, .49), (0, .19, 0), "signal", bevel=.01)
    elif n == "traeger":
        for x in (-.12, .12):
            b.box((.20, .05, .52), (x, .05, 0), c, bevel=.01).box((.20, .05, .52), (x, .31, 0), c, bevel=.01).box((.05, .26, .52), (x, .18, 0), c, bevel=.01)
        b.box((.50, .30, .05), (0, .18, 0), "yellow", bevel=.01)
    else:
        b.box((.44, .38, .44), (0, .20, 0), c, bevel=.05)
        for s in (-1, 1):
            b.box((.26, .22, .03), (0, .20, s * .215), c, bevel=.012).box((.03, .22, .26), (s * .215, .20, 0), c, bevel=.012)
        b.box((.26, .03, .26), (0, .39, 0), c, bevel=.012)
        if n == "ring":
            b.ring(.11, .035, (0, .47, 0), "gold", (PI / 2, 0, 0), 24).crystal(.045, .09, (0, .57, 0), "diamond", (0, 0, 0))

# ---------- Rakete, Zentrale, Luken, Laeden, Startplatz der Lobby ----------
b = M("rakete")
lathe(b, [(.18, 0), (.24, .12), (.27, .5), (.27, 1.05), (.22, 1.4), (.12, 1.7), (0, 1.86)], "white", seg=26)
b.ring(.275, .02, (0, .55, 0), "signal", seg=26).ring(.275, .02, (0, 1.02, 0), "signal", seg=26)
lathe(b, [(.225, 1.38), (.12, 1.71), (0, 1.88)], "signal", (0, .005, 0), seg=26)
b.cyl(.10, .10, .06, (0, .80, .25), "metal", (PI / 2, 0, 0), 24).cyl(.075, .075, .02, (0, .80, .29), "cyan", (PI / 2, 0, 0), 24, 0, True)
for x, z, a in around(3, .33, PI / 2 + PI):
    b.box((.30, .46, .035), (x, .20, z), "signal", (0, -a, .35), .012)
engine(b, (0, .02, 0), .17, shell="steel")

b = M("zentrale")                                                      # gelandetes Ufo als Versteck, Eingang nach +X
for x, z, a in around(4, 1.75, PI / 4):
    b.rod((x * .75, 1.3, z * .75), (x * 1.05, .10, z * 1.05), .10, "metal").cyl(.26, .32, .12, (x * 1.06, .06, z * 1.06), "steel", seg=20).ball(.15, (x * .75, 1.3, z * .75), "signal")
saucer(b, 2.25, 1.65, "white", "navy", "signal", 1.10, "signal", lamps=30)
b.cyl(.95, 1.05, .40, (0, 2.42, 0), "dark", seg=36).ring(1.0, .05, (0, 2.60, 0), "warm", seg=36, glow=True)
for x, z, a in around(14, 1.0, .1):
    b.box((.05, .18, .26), (x, 2.40, z), "warm", (0, -a, 0), .01, True)
dome(b, .92, (0, 2.62, 0), .95, bars=4)
b.ball(.30, (0, 2.85, 0), "signal").ring(.45, .02, (0, 2.85, 0), "cyan", (.4, 0, .2), 36, True)
b.box((1.5, .08, 1.1), (1.75, .52, 0), "steel", (0, 0, -.62), .02)       # Rampe
for i in range(6):
    b.box((.05, .05, 1.0), (1.22 + i * .20, .92 - i * .142, 0), "yellow" if i % 2 else "ink", (0, 0, -.62), 0)
b.box((.3, .9, 1.2), (1.22, 1.35, 0), "ink", bevel=.08).box((.05, .8, .9), (1.38, 1.32, 0), "warm", bevel=.02, glow=True)
for z in (-.62, .62):
    b.box((.34, 1.0, .10), (1.25, 1.36, z), "signal", bevel=.03)
b.rod((-.9, 2.2, -.7), (-1.0, 3.7, -.8), .035, "metal").ball(.09, (-1.0, 3.75, -.8), "red", glow=True)
lathe(b, [(0, 0), (.25, .04), (.55, .24), (.53, .27), (.22, .08), (0, .05)], "white", (-.9, 2.75, .9), (-.7, .8, 0), 30)
b.rod((-.9, 2.1, .9), (-.9, 2.8, .9), .05, "steel")
for z in (-1.2, 1.2):
    engine(b, (-1.2, 1.15, z), .26, (0, 0, .25), "white")

for name, col in (("luke_verkauf", "gold"), ("luke_station", "signal")):   # Kapselrohre zum Einwerfen
    b = M(name)
    b.cyl(.72, .78, .16, (0, -.22, 0), "steel", seg=28).ring(.72, .035, (0, -.12, 0), "warm" if col == "gold" else "signal", seg=28, glow=True)
    lathe(b, [(.60, -.15), (.62, .3), (.52, .6), (.52, .95)], "navy", seg=28)
    lathe(b, [(.52, .9), (.66, 1.02), (.72, 1.18), (.68, 1.22), (.52, 1.10), (.40, 1.0)], "white", seg=28)
    b.ring(.70, .035, (0, 1.20, 0), col, seg=28).cyl(.42, .42, .03, (0, 1.02, 0), "warm" if col == "gold" else "lilac", seg=30, bevel=0, glow=True)
    for x, z, a in around(4, .60, PI / 4):
        b.box((.12, .70, .12), (x, .45, z), col, (0, -a, 0), .03)
    pipe(b, [(-.45, .2, 0), (-.95, .2, 0), (-.95, 1.6, 0), (-.95, 2.1, 0)], .13, "metal")
    lathe(b, [(.13, 0), (.20, .1), (.24, .3), (.21, .3), (.14, .05)], col, (-.95, 2.05, 0), seg=22)
    screen(b, (0, .55, .60), .44, .26, (-.1, 0, 0), "warm" if col == "gold" else "cyan")


def kiosk(name, col, lamp):                                            # Laden: Theke unter einem kleinen Ufodach, Front nach +Z
    b = M(name)
    b.cyl(1.25, 1.30, .10, (0, .05, 0), "steel", seg=26).ring(1.24, .03, (0, .11, 0), lamp, seg=32, glow=True)
    b.box((1.9, .82, .5), (0, .50, .52), "white", bevel=.08).box((2.02, .08, .62), (0, .94, .54), col, bevel=.03)
    b.box((1.7, .06, .02), (0, .30, .775), lamp, bevel=0, glow=True)
    for i in range(6):
        b.box((.22, .34, .02), (-.70 + i * .28, .58, .775), "navy" if i % 2 else col, bevel=.006)
    b.box((1.9, 1.7, .10), (0, .95, -.72), "navy", bevel=.04)
    for y in (.75, 1.25, 1.70):
        b.box((1.7, .05, .28), (0, y, -.56), "metal", bevel=.012)
    for s in (-1, 1):
        b.rod((s * .98, .1, -.6), (s * .98, 2.25, -.6), .055, "metal").rod((s * .98, .1, .55), (s * .98, 2.25, .55), .04, "metal")
    saucer(b, 1.42, 2.38, "white", "navy", col, .52, lamp, lamps=24, lamp=lamp)
    b.cyl(.44, .52, .10, (0, 2.74, 0), "dark", seg=26)
    return b


b = kiosk("laden_dinge", "gold", "warm")                               # oben ein Riesenspaten und Kapseln
b.rod((0, 2.75, 0), (.55, 3.9, 0), .06, "wood").box((.42, .56, .07), (-.16, 2.98 + .02, 0), "metal", (0, 0, -.45), .03).rod((.42, 3.97, 0), (.70, 3.84, 0), .05, "signal")
for i in range(5):
    b.cyl(.09, .09, .26, (-.65 + i * .32, .90, -.55), ("gold", "red", "signal", "copper", "metal")[i], seg=18).ball(.10, (-.65 + i * .32, 1.42, -.55), ("green", "blue", "warm", "pink", "cyan")[i], sub=2).box((.18, .22, .16), (-.65 + i * .32, 1.84, -.55), ("signal", "yellow", "red", "white", "gold")[i], bevel=.03)
b = kiosk("laden_maschinen", "signal", "cyan")                         # oben ein Zahnrad mit Roboterkopf
for i in range(10):
    a = i * PI / 5
    b.box((.18, .22, .20), (math.cos(a) * .60, 3.42 + math.sin(a) * .60, 0), "yellow", (0, 0, a), .03)
b.cyl(.56, .56, .18, (0, 3.42, 0), "yellow", (PI / 2, 0, 0), 36).ball(.40, (0, 3.42, .06), "white")
face(b, 3.44, .40, .30, "cyan", .09)
for i in range(5):
    b.ball(.13, (-.65 + i * .32, .92, -.55), ("white", "yellow", "pink", "blue", "white")[i], sub=2).ball(.035, (-.65 + i * .32, .95, -.43), "cyan", glow=True, sub=1).cyl(.12, .12, .05, (-.65 + i * .32, 1.42, -.50), "steel", (PI / 2, 0, 0), 8).box((.2, .2, .16), (-.65 + i * .32, 1.84, -.55), ("navy", "red", "signal", "yellow", "blue")[i], bevel=.03)
b = kiosk("laden_figur", "pink", "pink")                               # oben ein Diebeszylinder mit Maske und Jetpack im Regal
b.cyl(.62, .62, .06, (0, 2.98, 0), "ink", (0, 0, .15), 40).cyl(.40, .44, .62, (.05, 3.30, 0), "ink", (0, 0, .15), 40).ring(.43, .05, (.01, 3.06, 0), "pink", (0, 0, .15), 40)
for i in range(3):
    lathe(b, [(.05, -.18), (.09, -.12), (.09, .12), (.04, .2), (0, .22)], "white", (-.55 + i * .55, .98, -.55), seg=16)
    b.ring(.092, .014, (-.55 + i * .55, 1.0, -.55), "pink", seg=16).box((.24, .12, .20), (-.55 + i * .55, 1.35, -.55), ("red", "signal", "gold")[i], bevel=.04).ball(.12, (-.55 + i * .55, 1.86, -.55), ("skin", "ink", "metal")[i], sub=3)

b = M("startplatz")                                                    # Lobby: Beamplattform mit Torbogen, r = 2.2
b.cyl(2.2, 2.35, .18, (0, .09, 0), "navy", seg=40).ring(2.2, .05, (0, .19, 0), "signal", seg=40, glow=True).cyl(1.9, 1.95, .06, (0, .20, 0), "metal", seg=52)
b.cyl(1.5, 1.5, .03, (0, .24, 0), "ink", seg=36, bevel=0).ring(1.5, .03, (0, .245, 0), "cyan", seg=36, glow=True).ring(.9, .025, (0, .25, 0), "signal", seg=30, glow=True)
for x, z, a in around(12, 1.70, .13):
    b.box((.22, .03, .08), (x, .235, z), "yellow" if int(a * 6 / PI) % 2 else "ink", (0, -a, 0), 0)
for s in (-1, 1):
    pts = [(s * 2.05 * math.cos(t), .15 + 3.4 * math.sin(t), -1.0) for t in (0, .25, .5, .75, 1.0, 1.25, PI / 2)]
    pipe(b, pts, .13, "white")
    for p in pts[1:-1:2]:
        b.ring(.15, .03, p, "signal", (0, 0, s * 1.0), 20)
    b.box((.5, .5, .5), (s * 2.05, .3, -1.0), "signal", bevel=.12)
    engine(b, (s * 2.05, 1.05, -1.32), .15, shell="steel")
saucer(b, .72, 3.62, "white", "navy", "signal", .34, "cyan", z=-1.0, lamps=14, lamp="cyan")
b = M("truhe")                                                         # taegliche Belohnung
b.box((1.5, .7, 1.0), (0, .42, 0), "signal", bevel=.08)
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=.5, radius2=.5, depth=1.5)
bm.transform(Matrix.Translation((0, .80, 0)) @ Matrix.Rotation(PI / 2, 4, "Y") @ Matrix.Diagonal((.95, 1, 1, 1)))
b.add(bm, "signal", False, 40)
for x in (-.62, 0, .62):
    b.box((.14, .74, 1.05), (x, .43, 0), "gold", bevel=.03).ring(.50, .045, (x, .80, 0), "gold", (0, 0, PI / 2), 32)
b.box((1.54, .08, 1.04), (0, .80, 0), "gold", bevel=.03).box((.30, .34, .08), (0, .76, .53), "gold", bevel=.04).cyl(.06, .06, .05, (0, .80, .58), "ink", (PI / 2, 0, 0), 16).box((.05, .12, .04), (0, .72, .585), "ink", bevel=0)
for i in range(9):
    b.cyl(.09, .09, .025, (-.9 + i * .22, .02 + (i % 3) * .02, .72 + (i % 2) * .16), "gold", (.1 * (i % 3), 0, .1), 18, .006)
b.ring(.95, .03, (0, .05, 0), "warm", seg=30, glow=True)
