# Modelle der vierten Fassung: Geraete aus dem All, Helfer, Schatztruhen und der Titan-Roboter.
# Eigener kleiner Import, damit die ersten Modelle nicht noch einmal importiert werden muessen: NUR2=1 python3 bauen.py ...
def stern(b, r, pos, color, tief=.05, rot=0, glow=True):                 # fuenfzackiger Stern, zeigt nach +Z
    bm = bmesh.new()
    for z in (-1, 1):
        v = [bm.verts.new((math.sin(rot + i * PI / 5) * r * (1 if i % 2 == 0 else .45), math.cos(rot + i * PI / 5) * r * (1 if i % 2 == 0 else .45), z * tief * .5)) for i in range(10)]
        m = bm.verts.new((0, 0, z * tief))
        for i in range(10):
            bm.faces.new((v[i], v[(i + 1) % 10], m))
        if z < 0:
            a = v
    for i in range(10):
        bm.faces.new((a[i], a[(i + 1) % 10], v[(i + 1) % 10], v[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.transform(Matrix.Translation(pos))
    return b.add(bm, color, glow, 20)


def blatt(b, y, w, h, color, edge, d=.03):                               # Spatenblatt mit Spitze, haengt nach oben (Werkzeuge zeigen nach +Y)
    bm = bmesh.new()
    out = [(-w, 0), (-w, h * .55), (-w * .62, h * .85), (0, h), (w * .62, h * .85), (w, h * .55), (w, 0)]
    f = [bm.verts.new((x, y + q, d * (1 - abs(x) / w * .2) - abs(x) * .22)) for x, q in out]
    k = [bm.verts.new((x, y + q, -d - abs(x) * .22)) for x, q in out]
    bm.faces.new(f); bm.faces.new(list(reversed(k)))
    for i in range(7):
        j = (i + 1) % 7
        bm.faces.new((f[i], k[i], k[j], f[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    b.add(bm, color, False, 30)
    for (x0, q0), (x1, q1) in zip(out, out[1:]):
        b.rod((x0, y + q0, -abs(x0) * .22), (x1, y + q1, -abs(x1) * .22), .016, edge, glow=True, seg=6)
    return b


b = M("sternenspaten")                                                  # Spaten aus dem All
b.rod((0, -.45, 0), (0, .52, 0), .034, "white").cyl(.045, .045, .10, (0, -.12, 0), "signal", seg=16).cyl(.045, .045, .10, (0, .18, 0), "signal", seg=16)
b.ring(.10, .028, (0, -.54, 0), "gold", (PI / 2, 0, 0), 22)
lathe(b, [(.04, 0), (.085, .05), (.085, .13), (.05, .18)], "gold", (0, .48, 0), seg=20)
b.ring(.09, .016, (0, .57, 0), "cyan", seg=22, glow=True)
blatt(b, .64, .21, .50, "lilac", "cyan")
stern(b, .10, (0, .84, .02), "warm", .03)

b = M("laser")                                                          # Alien-Laser, zielt nach +Y
lathe(b, [(.07, -.2), (.13, -.14), (.15, .05), (.13, .24), (.08, .34)], "white", seg=24)
b.ring(.152, .02, (0, .05, 0), "signal", seg=26).ring(.14, .014, (0, .20, 0), "green", seg=26, glow=True)
for i in range(4):
    b.ring(.085 - i * .010, .02, (0, .42 + i * .09, 0), "green" if i % 2 == 0 else "metal", seg=20, glow=i % 2 == 0)
b.cyl(.035, .028, .42, (0, .53, 0), "metal", seg=16).ball(.06, (0, .80, 0), "green", glow=True, sub=2)
for a in range(3):
    x, z = math.cos(a * 2.094) * .07, math.sin(a * 2.094) * .07
    b.rod((x, .66, z), (x * .9, .84, z * .9), .012, "gold", .005, seg=6)
b.rod((0, -.16, 0), (0, -.36, -.10), .042, "navy")
lathe(b, [(.07, 0), (.085, .08), (.06, .17), (0, .19)], "ice", (0, .06, -.13), (-.5, 0, 0), 16, glow=GL)
b.ball(.045, (0, .14, -.17), "green", glow=True, sub=2)
for s in (-1, 1):
    b.box((.02, .20, .10), (s * .16, .02, 0), "signal", (0, 0, s * -.2), .008)

b = M("autospaten")                                                     # schwebender Spaten mit Duesen, Blatt nach unten
blatt(b, 0, .26, .62, "metal", "warm", .035)
for c, g, p, n in b.tris:
    for q in p:
        q.y = -q.y - .02
    for q in n:
        q.y = -q.y
b.tris = [(c, g, [p[0], p[2], p[1]], [n[0], n[2], n[1]]) for c, g, p, n in b.tris]
b.rod((0, -.02, 0), (0, .5, 0), .05, "white")
b.ball(.20, (0, .66, 0), "white", (1, .92, 1))
face(b, .68, .16, .155, "warm", .055)
b.ring(.205, .018, (0, .64, 0), "orange", seg=24)
for s in (-1, 1):
    b.rod((s * .18, .60, 0), (s * .34, .52, 0), .022, "metal")
    engine(b, (s * .38, .42, 0), .075, shell="orange")
b.rod((0, .84, 0), (0, .96, 0), .012, "metal").ball(.036, (0, .98, 0), "warm", glow=True, sub=2)

b = M("drohne")                                                         # Abhol-Drohne mit Geldsack
saucer(b, .46, .55, "yellow", "navy", "gold", .30, "warm", lamps=12)
b.ball(.24, (0, .72, 0), "ice", (1, .75, 1), glow=GL).ball(.11, (0, .72, 0), "gold", sub=3)
face(b, .56, .43, .12, "cyan", .045)
for x, z, a in around(4, .62, PI / 4):
    b.rod((x * .6, .58, z * .6), (x, .66, z), .026, "white")
    b.ring(.17, .018, (x, .70, z), "signal", seg=22).cyl(.02, .03, .10, (x, .70, z), "metal", seg=10)
    for k in range(3):
        t = a + k * 2.094
        b.box((.15, .010, .035), (x + math.cos(t) * .08, .74, z + math.sin(t) * .08), "steel", (0, -t, .12), 0)
for s in (-1, 1):
    b.rod((s * .16, .42, 0), (s * .14, .22, 0), .014, "metal", seg=6)
lathe(b, [(.0, -.24), (.17, -.22), (.23, -.08), (.18, .08), (.07, .16), (.09, .22)], "sack", (0, .04, 0), seg=20)
b.ring(.075, .02, (0, .20, 0), "gold", seg=16)
stern(b, .08, (0, -.03, .22), "gold", .03, 0, False)

b = M("magnet")                                                         # Hufeisen mit Blitzen
for i in range(12):
    a, c = PI * i / 12, PI * (i + 1) / 12
    b.rod((math.cos(a) * .34, .10 + math.sin(a) * .34, 0), (math.cos(c) * .34, .10 + math.sin(c) * .34, 0), .125, "red", seg=14)
    b.ball(.125, (math.cos(a) * .34, .10 + math.sin(a) * .34, 0), "red", sub=2)
for s in (-1, 1):
    b.rod((s * .34, .12, 0), (s * .34, -.16, 0), .125, "red", seg=18).rod((s * .34, -.16, 0), (s * .34, -.40, 0), .13, "metal", seg=18)
    b.cyl(.09, .09, .02, (s * .34, -.41, 0), "cyan", seg=16, bevel=0, glow=True)
    pts = [(s * .34, -.50), (s * .24, -.58), (s * .38, -.66), (s * .28, -.76)]
    for p, q in zip(pts, pts[1:]):
        b.rod((*p, 0), (*q, 0), .022, "cyan", glow=True, seg=6)

b = M("detektor")                                                       # Schatzsucher
b.rod((0, .62, -.30), (0, -.42, .30), .03, "white").rod((0, .62, -.30), (0, .74, -.40), .045, "ink")
b.box((.20, .14, .24), (0, .56, -.18), "yellow", (.5, 0, 0), .03)
screen(b, (0, .64, -.13), .15, .12, (-.9, 0, 0), "green")
b.ring(.28, .05, (0, -.46, .38), "yellow", (.0, 0, 0), 30).ring(.18, .02, (0, -.46, .38), "green", seg=26, glow=True)
b.rod((-.28, -.46, .38), (.28, -.46, .38), .02, "metal")
b.ball(.05, (0, -.42, .30), "metal", sub=2)
b.rod((0, .36, -.16), (0, .28, -.32), .03, "ink")

b = M("superboeller")                                                   # dicke Rakete mit Stern
b.cyl(.17, .17, .50, (0, 0, 0), "red", seg=24)
for y in (-.18, .18):
    b.ring(.172, .022, (0, y, 0), "gold", seg=24)
stern(b, .13, (0, 0, .175), "gold", .03)
b.cyl(.17, .01, .22, (0, .36, 0), "white", seg=24)
for s in (-1, 1):
    b.cyl(.075, .075, .38, (s * .22, -.03, 0), "orange", seg=16).cyl(.075, .01, .12, (s * .22, .22, 0), "white", seg=16)
b.rod((0, -.25, 0), (.06, -.38, .02), .014, "wood", seg=6).ball(.045, (.07, -.41, .02), "warm", glow=True, sub=2)


# ---------- Schatztruhen ----------
def kiste(b):
    b.box((1.3, .58, .86), (0, .33, 0), "wood", bevel=.05)
    for i in range(4):
        b.box((1.31, .012, .87), (0, .14 + i * .13, 0), "ink", bevel=0)
    for x in (-.56, 0, .56):
        b.box((.13, .62, .91), (x, .33, 0), "gold", bevel=.025)
    b.box((1.36, .07, .92), (0, .60, 0), "gold", bevel=.025).box((1.36, .07, .92), (0, .05, 0), "gold", bevel=.025)
    for x in (-.56, 0, .56):
        for y in (.18, .48):
            b.ball(.022, (x, y, .462), "metal", sub=1)
    for s in (-1, 1):
        b.ring(.10, .02, (s * .68, .36, 0), "metal", (0, 0, PI / 2), 18)
    return b


def deckel(b, k):                                                       # k = Oeffnung in Bogenmass, Scharnier hinten
    m = Matrix.Translation((0, .62, -.43)) @ Matrix.Rotation(-k, 4, "X") @ Matrix.Translation((0, 0, .43))
    d = B()
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=.43, radius2=.43, depth=1.3)
    bm.transform(Matrix.Rotation(PI / 2, 4, "Y") @ Matrix.Diagonal((.8, 1, 1, 1)))
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, .01, 0), plane_no=(0, -1, 0), clear_outer=True)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    d.add(bm, "wood", False, 40)
    for x in (-.56, 0, .56):
        for i in range(10):
            a, c = PI * i / 10, PI * (i + 1) / 10
            p, q = (x, math.sin(a) * .355, math.cos(a) * .445), (x, math.sin(c) * .355, math.cos(c) * .445)
            t = math.atan2(q[1] - p[1], q[2] - p[2])
            d.box((.13, .035, math.dist(p, q) * 1.15), tuple((u + v) / 2 for u, v in zip(p, q)), "gold", (-t, 0, 0), .008)
    d.box((.24, .26, .07), (0, -.04, .47), "gold", bevel=.03).cyl(.045, .045, .04, (0, -.01, .505), "ink", (PI / 2, 0, 0), 14).box((.035, .09, .03), (0, -.07, .51), "ink", bevel=0)
    d.ball(.05, (0, .39, 0), "diamond", glow=True, sub=2)
    r = m.to_3x3()
    b.tris += [(c, g, [m @ p for p in ps], [r @ n for n in ns]) for c, g, ps, ns in d.tris]
    return b


deckel(kiste(M("schatztruhe")), 0)
b = deckel(kiste(M("schatztruhe_auf")), 1.75)
b.box((1.16, .04, .72), (0, .60, 0), "warm", bevel=0, glow=True)
rnd = random.Random(4)
for i in range(34):
    x, z = rnd.uniform(-.5, .5), rnd.uniform(-.3, .3)
    b.cyl(.085, .085, .024, (x, .64 + (1 - (abs(x) / .5) ** 2) * (1 - (abs(z) / .3) ** 2) * .2 * rnd.random(), z), "gold", (rnd.uniform(-.5, .5), 0, rnd.uniform(-.5, .5)), 14, .005)
for i, c in enumerate(("diamond", "pink", "green", "diamond", "red")):
    b.crystal(.055, .15, (-.36 + i * .18, .72, .1 - (i % 2) * .2), c, (.4, i, .5), c == "diamond")

# ---------- Titan: 14 Meter hoch, Raketen unter den Fuessen, der Pilot sitzt im Kopf ----------
b = M("titan")
for s in (-1, 1):
    x = s * 1.26
    engine(b, (x, .62, .1), .62, shell="white", flame=False)
    b.box((1.55, .62, 2.5), (x, 1.62, .25), "white", bevel=.22).box((1.62, .16, 2.56), (x, 1.38, .25), "signal", bevel=.05)
    b.box((1.2, .34, .5), (x, 1.62, 1.36), "steel", (.25, 0, 0), .1)
    stripes(b, x - .6, x + .6, 1.40, 1.545, .15, .03, 6)
    for q in (-1, 1):
        engine(b, (x + q * .62, 1.30, -.85), .24, (.3, 0, 0), "gold", False)
    b.rod((x, 1.9, .05), (x * .97, 3.35, .18), .40, "navy", .34, seg=20).ball(.52, (x * .97, 3.45, .2), "signal")
    b.box((.95, 1.35, .30), (x, 2.62, .52), "white", (-.06, 0, 0), .12).cyl(.24, .24, 1.12, (x * .97, 3.45, .2), "metal", (0, 0, PI / 2), 24)
    b.box((.12, .7, .05), (x, 2.7, .68), "cyan", (-.06, 0, 0), .01, True)
    b.rod((x * .97, 3.5, .2), (s * .85, 4.85, 0), .36, "navy", .42, seg=20).box((.95, .95, .3), (s * 1.06, 4.15, .46), "white", (.1, 0, s * .15), .12)
    b.rod((x + s * .35, 1.95, -.35), (x * .97 + s * .3, 3.3, -.2), .09, "metal", seg=12)
b.box((2.3, .62, 1.35), (0, 4.95, 0), "white", bevel=.2).box((.7, .5, .3), (0, 4.90, .66), "gold", bevel=.1)
for y in (5.32, 5.50, 5.68):
    b.ring(.72, .12, (0, y, 0), "steel", seg=30)
lathe(b, [(.75, 5.55), (1.35, 5.85), (1.85, 6.35), (1.95, 6.85), (1.72, 7.2), (1.4, 7.32)], "white", seg=36, scale=(1.05, 1, .82))
b.box((3.2, .14, 2.6), (0, 6.52, 0), "signal", bevel=.06)
face(b, 6.42, 1.62, .95, "cyan", .26)
for s in (-1, 1):
    vent(b, (s * 1.28, 6.05, 1.18), .5, .36, 4, s * .35)
    b.cyl(.55, .55, 1.0, (s * 2.05, 7.0, 0), "steel", (0, 0, PI / 2), 28)
    lathe(b, [(.95, -.35), (1.02, .0), (.86, .42), (.45, .72), (0, .82)], "signal", (s * 2.62, 7.12, 0), (0, 0, -s * .35), 30)
    b.ring(.98, .07, (s * 2.60, 7.06, 0), "gold", (0, 0, -s * .35), 32).ball(.12, (s * 3.0, 7.72, 0), "warm", glow=True, sub=2)
    # Rucksack-Raketen
    lathe(b, [(.0, 1.35), (.30, 1.05), (.42, .6), (.42, -.9), (.34, -1.1)], "white", (s * .85, 6.9, -1.75), seg=26)
    b.ring(.43, .05, (s * .85, 7.3, -1.75), "signal", seg=26).ring(.43, .04, (s * .85, 6.3, -1.75), "gold", seg=26)
    engine(b, (s * .85, 5.55, -1.75), .36, shell="steel", flame=False)
    b.box((.08, 1.1, .9), (s * 1.42, 6.5, -2.0), "signal", (0, 0, s * .25), .03)
b.box((1.9, 1.3, .5), (0, 6.7, -1.45), "navy", bevel=.12)
# Kopf: Kanzel aus Glas, darin sitzt der Pilot
b.cyl(1.22, 1.34, .22, (0, 7.36, 0), "navy", seg=36).ring(1.26, .07, (0, 7.46, 0), "signal", seg=40, glow=True)
dome(b, 1.16, (0, 7.48, 0), 1.5, bars=2)
b.box((.8, .9, .2), (0, 7.95, -.55), "signal", bevel=.08)
for s in (-1, 1):
    b.cyl(.30, .30, .26, (s * 1.24, 8.0, 0), "white", (0, 0, PI / 2), 24).cyl(.2, .2, .30, (s * 1.27, 8.0, 0), "cyan", (0, 0, PI / 2), 20, 0, True)
    b.rod((s * 1.30, 8.15, -.05), (s * 1.62, 10.1, -.35), .05, "metal", .025).ball(.13, (s * 1.62, 10.15, -.35), "pink", glow=True, sub=2)
b.cyl(.16, .24, .2, (0, 9.26, 0), "gold", seg=20)
stern(b, .42, (0, 9.72, 0), "warm", .12)

b = M("titan_arm")                                                      # beide Arme, Drehachse in den Schultern, zeigen nach +Z
for s in (-1, 1):
    b.ball(.62, (s * 2.95, 0, 0), "steel").cyl(.30, .30, .5, (s * 3.30, 0, 0), "gold", (0, 0, PI / 2), 24)
    b.rod((s * 2.98, -.2, .05), (s * 3.10, -1.75, .55), .36, "navy", .32, seg=20).box((.85, 1.15, .75), (s * 3.12, -.98, .3), "white", (-.3, 0, 0), .16)
    b.ball(.48, (s * 3.10, -1.85, .6), "signal").cyl(.22, .22, 1.05, (s * 3.10, -1.85, .6), "metal", (0, 0, PI / 2), 22)
    b.rod((s * 3.10, -1.9, .65), (s * 2.95, -2.75, 2.2), .38, "white", .48, seg=22).ring(.50, .07, (s * 2.98, -2.6, 1.95), "gold", (1.07, 0, 0), 30)
    b.rod((s * 3.10, -1.45, .85), (s * 3.0, -2.2, 2.1), .08, "metal", seg=10)
    # Baggerhand mit vier Zaehnen
    m = Matrix.Translation((s * 2.95, -3.05, 2.75)) @ Matrix.Rotation(.45, 4, "X")
    d = B()
    lathe(d, [(0, -.62), (.45, -.56), (.86, -.2), (.98, .3), (.90, .3), (.78, -.12), (.4, -.42), (0, -.46)], "yellow", (0, 0, 0), (PI / 2, 0, 0), 28)
    d.ring(.94, .07, (0, 0, .3), "steel", (PI / 2, 0, 0), 32)
    for i in range(5):
        a = PI + PI * (i + .5) / 5
        d.rod((math.cos(a) * .92, math.sin(a) * .92, .25), (math.cos(a) * .95, math.sin(a) * .95, .85), .13, "metal", .03, seg=8)
    r = m.to_3x3()
    b.tris += [(c, g, [m @ p for p in ps], [r @ n for n in ns]) for c, g, ps, ns in d.tris]
