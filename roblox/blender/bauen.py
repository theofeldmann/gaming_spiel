# Baut alle 3D-Modelle in Blender und schreibt eine einzige Datei fuer den Import in Roblox Studio.
# Start: python3 bauen.py modelle.json AUSGABEORDNER [bild]
# Farben, Glanz und weiche Schatten in den Ecken stecken in einer kleinen Farbtafel (Textur).
import bpy, bmesh, json, math, sys, random
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

SRC, OUT = sys.argv[1], sys.argv[2]
data = json.load(open(SRC))
S = 6.0 / data["_w"]                 # ein Bandfeld = 6 Studs
HAND = 2.7                           # Werkzeuge in der Hand
HEX = {"signal": "8a48dc", "ink": "1a1c28", "white": "dcdde2", "black": "1b1c22", "dark": "343848", "cream": "ddd2c4", "wood": "8f5c39", "leaf": "1f6b45", "leaf2": "3b8f4a",
       "metal": "c6cad2", "steel": "777d8a", "stone": "8b8e98", "gravel": "a5a6ac", "concrete": "c0c1c6", "brick": "bf4f3a", "clay": "c8733f", "soil": "75452c", "land": "3ecf6a", "ice": "bfe8ff",
       "glass": "3f8fa8", "warm": "ffb84d", "skin": "e3b48c", "sack": "a87f4f", "red": "d83c3c", "yellow": "e9a52b", "green": "46d07f", "gold": "ffc83c", "copper": "d97a45", "iron": "a08a86",
       "coal": "26262c", "diamond": "8fe6ff", "roof": "a5442f", "deep": "4a4a5c", "leaf3": "57a54e"}
OLD = list(HEX)                      # nur diese Farben kommen in den alten Modellen vor
HEX.update({"sand": "e3c98f", "blue": "3a86e8", "cyan": "5ef2ff", "pink": "ff7ad9", "orange": "ff7a2e", "navy": "2b2f55", "copper2": "e08a55", "beam": "8a92a3", "lilac": "c9a6ff", "blech": "d6dae2"})
NAMES = list(HEX)
SHINY = {"metal": (.9, .28), "steel": (.85, .38), "gold": (1, .2), "copper": (1, .28), "iron": (.7, .45), "signal": (.15, .35), "yellow": (.15, .38), "white": (.1, .4), "dark": (.4, .42),
         "diamond": (.1, .05), "ice": (.1, .1), "glass": (.2, .08), "black": (0, .8), "ink": (.2, .45), "red": (.1, .35),
         "blue": (.15, .35), "pink": (.1, .35), "orange": (.1, .4), "navy": (.35, .4), "copper2": (1, .3), "beam": (.85, .4), "blech": (.9, .3)}
COLS, ROWS, PX = 8, 6, 64            # Farbtafel: 48 Felder, in jedem laeuft es von hell nach dunkel


def lin(h):
    return [((int(h[i:i + 2], 16) / 255 + .055) / 1.055) ** 2.4 if int(h[i:i + 2], 16) > 10 else int(h[i:i + 2], 16) / 255 / 12.92 for i in (0, 2, 4)]


def rgb(h):
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def nearest(h):
    a = rgb(h)
    return min(OLD, key=lambda k: sum((x - y) ** 2 for x, y in zip(a, rgb(HEX[k]))))


def palette():
    import numpy as np
    W, H = COLS * PX, ROWS * PX
    col = np.ones((H, W, 4), np.float32)
    mr = np.ones((H, W, 4), np.float32)
    for i, k in enumerate(NAMES):
        x, y = (i % COLS) * PX, (i // COLS) * PX
        t = np.linspace(0, 1, PX)[:, None, None]          # unten hell, oben dunkel
        base = np.array(rgb(HEX[k]))[None, None, :]
        shade = np.array([.20, .16, .34])[None, None, :]  # Schatten kippt ins Violette
        col[y:y + PX, x:x + PX, :3] = base * (1 - t * .72) + base * shade * t * .72
        m, r = SHINY.get(k, (0, .72))
        mr[y:y + PX, x:x + PX, :3] = [1, r, m]
    out = []
    for n, a, cs in (("farben", col, "sRGB"), ("glanz", mr, "Non-Color")):
        im = bpy.data.images.new(n, W, H)
        im.colorspace_settings.name = cs
        im.pixels = a.ravel().tolist()
        im.filepath_raw = f"{OUT}/{n}.png"
        im.file_format = "PNG"
        im.save()
        im.pack()
        out.append(im)
    return out


def main_material():
    c, m = palette()
    mat = bpy.data.materials.new("Tafel")
    mat.use_nodes = True
    nt = mat.node_tree
    b = nt.nodes["Principled BSDF"]
    a, g, sep = nt.nodes.new("ShaderNodeTexImage"), nt.nodes.new("ShaderNodeTexImage"), nt.nodes.new("ShaderNodeSeparateColor")
    a.image, g.image = c, m
    nt.links.new(a.outputs[0], b.inputs["Base Color"])
    nt.links.new(g.outputs[0], sep.inputs[0])
    nt.links.new(sep.outputs[1], b.inputs["Roughness"])
    nt.links.new(sep.outputs[2], b.inputs["Metallic"])
    return mat


def glow_material(k):
    n = "licht_" + k
    if n in bpy.data.materials:
        return bpy.data.materials[n]
    mat = bpy.data.materials.new(n)
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin(HEX[k]), 1)
    b.inputs["Emission Color"].default_value = (*lin(HEX[k]), 1)
    b.inputs["Emission Strength"].default_value = 3
    return mat


def glass_material():
    if "glas" in bpy.data.materials:
        return bpy.data.materials["glas"]
    mat = bpy.data.materials.new("glas")
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin(HEX["ice"]), 1)
    b.inputs["Roughness"].default_value = .05
    b.inputs["Alpha"].default_value = .28
    return mat


# ---------- Werkzeuge zum Bauen (Y zeigt nach oben, wie im Spiel, in Metern) ----------
class B:
    fein = 0                         # darunter bekommen Kanten nur eine Stufe (spart Dreiecke)
    rohr = 8                         # Ecken eines Rings

    def __init__(self):
        self.tris = []               # (Farbe, leuchtet, [3 Punkte], [3 Normalen])

    def add(self, bm, color, glow=False, smooth=40):
        bm.normal_update()
        cos = math.cos(math.radians(smooth))
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bm.normal_update()
        for f in bm.faces:
            ns = []
            for v in f.verts:
                n = Vector()
                for g in v.link_faces:
                    if g.normal.dot(f.normal) > cos:
                        n += g.normal * g.calc_area()
                ns.append(n.normalized() if n.length > 0 else f.normal.copy())
            self.tris.append((color, glow, [v.co.copy() for v in f.verts], ns))
        bm.free()
        return self

    def box(self, size, pos, color, rot=(0, 0, 0), bevel=.05, glow=False):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        w = min(bevel, min(size) * .45)
        if w > .004:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=w, segments=2 if w > self.fein else 1, profile=.6, affect="EDGES")
        bm.transform(Matrix.Translation(pos) @ Euler(rot).to_matrix().to_4x4())
        return self.add(bm, color, glow, 50)

    def cyl(self, r0, r1, h, pos, color, rot=(0, 0, 0), seg=24, bevel=.03, glow=False):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r0, radius2=r1, depth=h)
        bm.transform(Matrix.Rotation(-math.pi / 2, 4, "X"))
        if bevel:
            e = [x for x in bm.edges if len(x.link_faces) == 2 and x.calc_face_angle() > .9]
            bmesh.ops.bevel(bm, geom=e, offset=min(bevel, h * .4), segments=2 if self.fein == 0 else 1, profile=.6, affect="EDGES")
        bm.transform(Matrix.Translation(pos) @ Euler(rot).to_matrix().to_4x4())
        return self.add(bm, color, glow, 45)

    def ball(self, r, pos, color, scale=(1, 1, 1), glow=False, sub=3):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
        bm.transform(Matrix.Translation(pos) @ Matrix.Diagonal((*scale, 1)))
        return self.add(bm, color, glow, 80)

    def ring(self, R, r, pos, color, rot=(0, 0, 0), seg=32, glow=False):
        bm = bmesh.new()
        n = self.rohr if r > .06 or self.rohr == 8 else 5
        g = [[bm.verts.new(((R + r * math.cos(2 * math.pi * j / n)) * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * j / n), (R + r * math.cos(2 * math.pi * j / n)) * math.sin(2 * math.pi * i / seg))) for j in range(n)] for i in range(seg)]
        for i in range(seg):
            for j in range(n):
                bm.faces.new((g[i][j], g[i][(j + 1) % n], g[(i + 1) % seg][(j + 1) % n], g[(i + 1) % seg][j]))
        bm.transform(Matrix.Translation(pos) @ Euler(rot).to_matrix().to_4x4())
        return self.add(bm, color, glow, 80)

    def rod(self, a, b, r, color, r2=None, glow=False, seg=14):
        a, b = Vector(a), Vector(b)
        d = b - a
        q = Vector((0, 1, 0)).rotation_difference(d)
        return self.cyl(r, r if r2 is None else r2, d.length, (a + b) / 2, color, q.to_euler(), seg, .01, glow)

    def rock(self, r, pos, color, scale=(1, 1, 1), seed=1, rough=.28, sub=2):
        rnd = random.Random(seed)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
        for v in bm.verts:
            v.co *= 1 + (rnd.random() - .5) * rough
        bm.transform(Matrix.Translation(pos) @ Matrix.Diagonal((*scale, 1)))
        return self.add(bm, color, False, 25)

    def crystal(self, r, h, pos, color, rot, glow=False):
        bm = bmesh.new()
        ring = lambda y, k: [bm.verts.new((math.cos(i * math.pi / 3) * r * k, y, math.sin(i * math.pi / 3) * r * k)) for i in range(6)]
        a, b = ring(0, .8), ring(h * .72, 1)
        top = bm.verts.new((r * .1, h, 0))
        bm.faces.new(a)
        for i in range(6):
            bm.faces.new((a[i], b[i], b[(i + 1) % 6], a[(i + 1) % 6]))
            bm.faces.new((b[i], top, b[(i + 1) % 6]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.transform(Matrix.Translation(pos) @ Euler(rot).to_matrix().to_4x4())
        return self.add(bm, color, glow, 10)

    def base(self, color="dark", w=1.46):
        self.box((w, .14, w), (0, .07, 0), "steel", bevel=.03)
        self.box((w - .14, .5, w - .14), (0, .36, 0), color, bevel=.08)
        return self

    def mouth(self, z=.68):
        self.box((.98, .52, .18), (0, .68, z), "ink", bevel=.04)
        self.box((1.08, .09, .2), (0, .97, z), "signal", bevel=.03)
        for s in (-1, 1):
            self.box((.08, .6, .2), (s * .52, .66, z), "signal", bevel=.03)
        self.box((.09, .03, .26), (0, 1.03, z + .02), "warm", glow=True, bevel=0)
        for s in (-1, 1):
            self.box((.09, .03, .2), (s * .065, 1.03, z + .1), "warm", (0, -s * .78, 0), glow=True, bevel=0)
        return self


new = {}


def M(name):
    new[name] = B()
    return new[name]


# Spitzhacke und Handbohrer
b = M("spitzhacke")
b.rod((0, -.4, 0), (0, .95, 0), .032, "wood", .036)
b.cyl(.06, .06, .16, (0, .88, 0), "steel")
for s in (-1, 1):
    pts = [(0, .90, 0), (s * .2, .90, 0), (s * .38, .83, 0), (s * .53, .70, 0)]
    for i in range(3):
        b.rod(pts[i], pts[i + 1], .055 - i * .014, "metal", .043 - i * .016)
b.cyl(.038, .038, .14, (0, -.30, 0), "signal")
b = M("bohrer")
b.cyl(.15, .15, .42, (0, .1, 0), "signal")
b.cyl(.11, .11, .12, (0, .36, 0), "steel")
for i in range(7):
    b.ring(.085 - i * .010, .024, (0, .44 + i * .06, 0), "metal", (.35, 0, 0), 14)
b.cyl(.06, .005, .5, (0, .66, 0), "steel")
b.rod((-.2, .0, 0), (.2, .0, 0), .03, "black")
b.ring(.152, .016, (0, .22, 0), "warm", glow=True)
b = M("rucksack")
for s in (-1, 1):
    b.cyl(.15, .15, .5, (s * .19, 0, 0), "signal", bevel=.05)
    b.ball(.15, (s * .19, .25, 0), "white", (1, .8, 1))
    b.cyl(.07, .13, .14, (s * .19, -.32, 0), "steel")
b.box((.3, .34, .16), (0, .02, 0), "dark")
b.ring(.152, .012, (.19, .08, 0), "warm", glow=True)
b.ring(.152, .012, (-.19, .08, 0), "warm", glow=True)

# Erzadern: Fels mit Kristallen
for k, (col, glow) in {"kohle": ("coal", False), "kupfer": ("copper", False), "eisen": ("iron", False), "gold": ("gold", False), "diamant": ("diamond", True)}.items():
    b = M("erz_" + k)
    rnd = random.Random(k)
    b.rock(.62, (0, .30, 0), "deep" if k != "kohle" else "stone", (1.1, .8, 1), 3)
    b.rock(.34, (.52, .16, .30), "stone", seed=5)
    b.rock(.30, (-.5, .12, -.28), "deep", seed=6)
    for i in range(9):
        a = i * 2.4
        t = rnd.uniform(.15, .95)
        p = (math.cos(a) * t * .55, .42 + (1 - t) * .3, math.sin(a) * t * .5)
        if k in ("kohle", "eisen", "kupfer", "gold"):
            b.rock(rnd.uniform(.13, .22), p, col, seed=i + 20, rough=.5, sub=1)
        if k in ("diamant", "gold", "kupfer"):
            b.crystal(rnd.uniform(.05, .10), rnd.uniform(.25, .55), p, col, (math.sin(a) * t * .9, a, -math.cos(a) * t * .9), glow and i % 2 == 0)

# Aufteiler: Trichter, Ruettelsieb, drei Farbroehren
b = M("aufteiler").base("signal")
for s in (-1, 1):
    b.box((.09, .62, 1.3), (s * .60, 1.55, 0), "yellow", (0, 0, -s * .45))
    b.box((1.3, .62, .09), (0, 1.55, s * .60), "yellow", (s * .45, 0, 0))
b.box((1.1, .55, 1.1), (0, .95, 0), "dark", bevel=.1)
for i, c in enumerate(("copper", "iron", "gold")):
    b.cyl(.11, .11, .5, (-.36 + i * .36, .98, .56), "glass")
    b.ball(.085, (-.36 + i * .36, 1.0, .58), c)
    b.ring(.115, .02, (-.36 + i * .36, 1.24, .56), c)
b.mouth(.70)
b.ball(.06, (.5, 1.28, -.5), "green", glow=True)
b = M("aufteiler_dreh")               # Siebtrommel
b.cyl(.34, .34, .95, (0, 0, 0), "steel", (0, 0, math.pi / 2))
for i in range(5):
    b.ring(.36, .03, (-.4 + i * .2, 0, 0), "metal", (0, 0, math.pi / 2))
for i in range(6):
    a = i * math.pi / 3
    b.box((.95, .05, .1), (0, math.cos(a) * .36, math.sin(a) * .36), "signal", (a, 0, 0), .015)

# Schmelzofen
b = M("ofen").base("dark")
b.cyl(.66, .52, 1.0, (0, 1.05, -.05), "brick", bevel=.08)
for y in (.72, 1.12, 1.45):
    b.ring(.66 - (y - .55) * .14, .035, (0, y, -.05), "steel")
b.cyl(.20, .17, .95, (.18, 1.95, -.25), "steel")
b.ring(.2, .035, (.18, 2.38, -.25), "dark")
b.box((.52, .42, .2), (0, 1.0, .52), "dark")
b.box((.38, .28, .05), (0, 1.0, .62), "warm", glow=True)
for i in range(3):
    b.box((.03, .3, .06), (-.1 + i * .1, 1.0, .64), "ink", bevel=.008)
b.mouth(.70)

# Walzwerk: Barren zu Platten
b = M("walzwerk").base("yellow")
for s in (-1, 1):
    b.box((.22, 1.2, .9), (s * .58, 1.05, 0), "signal", bevel=.07)
b.box((1.3, .2, .5), (0, 1.72, 0), "dark")
b.cyl(.1, .1, .3, (0, 1.95, 0), "steel")
b.ring(.22, .03, (0, 2.12, 0), "red")
b.mouth(.70)
b.ball(.06, (.5, 1.72, .28), "green", glow=True)
b = M("walzwerk_dreh")
b.cyl(.21, .21, .92, (0, 0, 0), "metal", (0, 0, math.pi / 2), bevel=.04)
for i in range(4):
    a = i * math.pi / 2
    b.box((.9, .04, .06), (0, math.cos(a) * .2, math.sin(a) * .2), "steel", (a, 0, 0), .01)

# Goldschmiede: Kuppel mit Greifarmen
b = M("schmiede").base("signal")
b.cyl(.62, .62, .12, (0, .74, 0), "white")
b.cyl(.60, .60, .08, (0, .84, 0), "gold")
for i in range(3):
    a = i * 2.09 + .5
    p, q, r = (math.cos(a) * .58, .8, math.sin(a) * .58), (math.cos(a) * .50, 1.55, math.sin(a) * .50), (math.cos(a) * .12, 1.36, math.sin(a) * .12)
    b.rod(p, q, .05, "white").ball(.075, q, "signal").rod(q, r, .035, "metal", .015)
b.crystal(.13, .32, (0, .9, 0), "diamond", (0, 0, 0), True)
b.ring(.62, .03, (0, .80, 0), "warm", glow=True)
b.mouth(.70)

# Zusammenfuehrer: drei Eingaenge, ein Ausgang
b = M("zusammen").base("dark")
b.box((1.12, .42, 1.12), (0, 1.08, 0), "green", bevel=.12)
for sx in (-1, 1):
    for sz in (-1, 1):
        b.box((.2, .7, .2), (sx * .55, .62, sz * .55), "steel", bevel=.04)
b.box((.12, .04, .5), (0, 1.31, .15), "white", glow=True, bevel=0)
for s in (-1, 1):
    b.box((.12, .04, .4), (s * .13, 1.31, .32), "white", (0, -s * .78, 0), glow=True, bevel=0)
    b.box((.10, .04, .34), (s * .26, 1.31, -.16), "white", (0, s * 1.1, 0), glow=True, bevel=0)

# Grosser Bagger
b = M("bagger")
for s in (-1, 1):
    b.box((.62, .78, 3.4), (s * 1.15, .42, 0), "black", bevel=.34)
    for i in range(5):
        b.cyl(.27, .27, .08, (s * 1.48, .40, -1.2 + i * .6), "steel", (0, 0, math.pi / 2))
b.box((1.9, .34, 2.2), (0, .78, 0), "steel")
b.cyl(.8, .8, .2, (0, 1.02, 0), "dark")
b.box((2.6, 1.0, 2.7), (0, 1.62, -.55), "yellow", bevel=.16)
b.box((2.5, .7, .6), (0, 1.5, -1.95), "dark", bevel=.2)
b.box((1.1, 1.35, 1.35), (-.72, 2.45, .35), "dark", bevel=.12)
b.box((.9, .75, .05), (-.72, 2.62, 1.03), "glass")
b.box((.05, .75, 1.0), (-1.28, 2.62, .38), "glass")
b.box((.05, .75, 1.0), (-.16, 2.62, .38), "glass")
b.box((1.25, .1, 1.5), (-.72, 3.17, .35), "signal", bevel=.04)
b.cyl(.09, .09, .7, (.7, 2.4, -1.3), "steel")
for x in (-1.1, -.35):
    b.ball(.1, (x, 3.26, 1.0), "warm", glow=True)
b.box((2.62, .12, 1.4), (0, 1.35, -.4), "signal", bevel=.03)
b = M("bagger_arm")                   # Drehpunkt im Ursprung, zeigt nach +Z
b.box((.42, .5, 2.6), (0, .95, .95), "yellow", (-.75, 0, 0), .08)
b.ball(.3, (0, 1.85, 1.9), "dark")
b.box((.34, .4, 2.0), (0, 1.15, 2.6), "yellow", (.78, 0, 0), .07)
b.rod((0, .5, .6), (0, 1.75, 1.35), .09, "metal").rod((0, 2.15, 1.7), (0, 1.35, 2.75), .08, "metal")
b.box((1.5, .12, 1.0), (0, -.02, 3.35), "steel", (.35, 0, 0), .03)
b.box((1.5, .9, .12), (0, .45, 3.62), "steel", (.25, 0, 0), .03)
for s in (-1, 1):
    b.box((.1, .75, .9), (s * .71, .36, 3.3), "steel", (.35, 0, 0), .03)
for i in range(6):
    b.box((.13, .1, .34), (-.6 + i * .24, -.2, 2.85), "metal", (.4, 0, 0), .02)

# Schaufelradbagger
b = M("schaufelrad")
for s in (-1, 1):
    b.box((.9, 1.0, 5.2), (s * 1.8, .55, 0), "black", bevel=.45)
    for i in range(6):
        b.cyl(.36, .36, .1, (s * 2.28, .52, -2 + i * .8), "steel", (0, 0, math.pi / 2))
b.box((3.0, .5, 3.6), (0, 1.2, 0), "steel")
b.cyl(1.2, 1.2, .3, (0, 1.6, 0), "dark")
b.box((3.2, 1.3, 4.0), (0, 2.4, -.8), "signal", bevel=.2)
b.box((3.3, .2, 3.0), (0, 2.1, -.7), "yellow", bevel=.04)
b.box((1.5, 1.5, 1.7), (-1.0, 3.7, .8), "dark", bevel=.14)
b.box((1.2, .8, .06), (-1.0, 3.85, 1.67), "glass")
b.box((1.7, .12, 1.9), (-1.0, 4.5, .8), "yellow", bevel=.04)
b.box((2.6, 1.0, 1.4), (0, 2.6, -3.0), "concrete", bevel=.2)
for s in (-1, 1):
    b.rod((s * .7, 2.9, -1.5), (s * .25, 6.2, -.5), .12, "yellow")
    b.rod((s * .25, 6.2, -.5), (s * .55, 2.6, 4.9), .05, "steel")
    b.rod((s * .25, 6.2, -.5), (s * .8, 3.1, -3.2), .05, "steel")
    b.ball(.13, (-1.0 + s * .6, 4.62, 1.6), "warm", glow=True)
    b.box((.2, .36, 4.6), (s * .62, 2.5, 3.0), "yellow", bevel=.05)
for i in range(6):
    b.box((1.2, .12, .12), (0, 2.5, 1.2 + i * .75), "steel", bevel=.02)
b = M("schaufelrad_dreh")             # Rad, Achse X
b.ring(1.35, .13, (0, 0, 0), "yellow", (0, 0, math.pi / 2))
b.cyl(.35, .35, .75, (0, 0, 0), "dark", (0, 0, math.pi / 2))
for i in range(8):
    a = i * math.pi / 4
    y, z = math.cos(a), math.sin(a)
    b.rod((0, y * .3, z * .3), (0, y * 1.3, z * 1.3), .07, "steel")
    b.box((.85, .55, .12), (0, y * 1.62, z * 1.62), "steel", (a, 0, 0), .03)
    b.box((.85, .1, .45), (0, y * 1.45 + z * .2, z * 1.45 - y * .2), "steel", (a, 0, 0), .03)
    b.box((.7, .16, .08), (0, y * 1.93, z * 1.93), "metal", (a, 0, 0), .02)

# Kisteninhalt
b = M("barren")
for i, (x, y) in enumerate(((-.12, .08), (.12, .08), (0, .20))):
    b.box((.18, .11, .42), (x, y, 0), "white", bevel=.03)
b = M("platten")
for i in range(5):
    b.box((.46, .035, .46), ((i % 2) * .02, .05 + i * .05, 0), "white", (0, i * .05, 0), .01)
b = M("edelstein")
b.crystal(.17, .3, (0, .06, 0), "white", (0, 0, 0))
b.crystal(.09, .2, (.17, .05, .1), "white", (.3, 0, -.4)).crystal(.08, .18, (-.16, .05, -.1), "white", (-.3, 0, .4))
b = M("krone")
b.ring(.2, .035, (0, .1, 0), "gold").ring(.2, .02, (0, .16, 0), "gold")
for i in range(6):
    a = i * math.pi / 3
    b.rod((math.cos(a) * .2, .12, math.sin(a) * .2), (math.cos(a) * .24, .34, math.sin(a) * .24), .035, "gold", .012).ball(.035, (math.cos(a) * .24, .36, math.sin(a) * .24), "diamond" if i % 2 else "red", glow=i % 2 == 1)

# Raumstation: runder Banktresor, waechst in sechs Stufen
b = M("station1")
for k in range(3):
    b.ring(3, .06, (0, 0, 0), "signal", (0, k * math.pi / 3, math.pi / 2), 48)
b.ring(3, .08, (0, 0, 0), "metal", seg=48).ball(.7, (0, 0, 0), "steel").ball(.25, (0, .72, 0), "warm", glow=True)


def shell(m, t0, t1, col, n=16, r=3.05):
    for i in range(n):
        for j in range(3):
            a0, a1 = 2 * math.pi * (i + .03) / n, 2 * math.pi * (i + .97) / n
            u0, u1 = t0 + (t1 - t0) * (j + .04) / 3, t0 + (t1 - t0) * (j + .96) / 3
            bm = bmesh.new()
            q = lambda a, t, R: (R * math.sin(t) * math.cos(a), R * math.cos(t), R * math.sin(t) * math.sin(a))
            vs = [[bm.verts.new(q(a0 + (a1 - a0) * x / 3, u0 + (u1 - u0) * y / 3, R)) for x in range(4) for y in range(4)] for R in (r - .16, r)]
            for x in range(3):
                for y in range(3):
                    c = [x * 4 + y, x * 4 + y + 1, x * 4 + y + 5, x * 4 + y + 4]
                    bm.faces.new([vs[1][k] for k in c])
                    bm.faces.new([vs[0][k] for k in reversed(c)])
            edge = [0, 1, 2, 3, 7, 11, 15, 14, 13, 12, 8, 4]
            for k in range(12):
                e, f = edge[k], edge[(k + 1) % 12]
                bm.faces.new((vs[1][e], vs[0][e], vs[0][f], vs[1][f]))
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            m.add(bm, col[(i + j) % len(col)], False, 30)


shell(M("station2"), 1.75, 3.0, ["soil", "clay", "stone"])
shell(M("station3"), .15, 1.0, ["stone", "concrete", "steel"])
b = M("station4")                     # Tresortuer mit Drehrad
b.cyl(1.35, 1.35, .35, (0, 0, 2.85), "steel", (math.pi / 2, 0, 0), 40, .08)
b.cyl(1.1, 1.1, .2, (0, 0, 3.08), "metal", (math.pi / 2, 0, 0), 40, .06)
b.ring(.55, .07, (0, 0, 3.4), "signal", (math.pi / 2, 0, 0))
for i in range(5):
    a = i * 2 * math.pi / 5
    b.rod((0, 0, 3.35), (math.cos(a) * .72, math.sin(a) * .72, 3.4), .05, "signal").ball(.1, (math.cos(a) * .75, math.sin(a) * .75, 3.4), "white")
for i in range(12):
    a = i * math.pi / 6
    b.ball(.08, (math.cos(a) * 1.22, math.sin(a) * 1.22, 3.04), "dark")
shell(M("station5"), 1.03, 1.72, ["copper", "iron", "steel"])
b = M("station6")
b.ring(4.1, .16, (0, 0, 0), "gold", (.35, 0, .2), 64).ring(4.45, .06, (0, 0, 0), "warm", (.35, 0, .2), 64, True)
b.cyl(.06, .03, 1.8, (0, 3.8, 0), "metal").ball(.16, (0, 4.75, 0), "signal", glow=True)

# Unterseite der schwebenden Erdscholle
b = M("scholle")
rnd = random.Random(4)
bm = bmesh.new()
R, L = 28, 9
g = []
for j in range(L):
    k = j / (L - 1)
    row = []
    for i in range(R):
        a = 2 * math.pi * i / R
        c, s_ = math.cos(a), math.sin(a)
        sq = 1 / max(abs(c), abs(s_)) * .88 + .12
        w = (1 - k ** 1.7) * sq * (1 + (rnd.random() - .5) * (.03 if j < 2 else .22))
        row.append(bm.verts.new((c * w * .5, -k * (1 if j < 2 else 1 + (rnd.random() - .5) * .25), s_ * w * .5)))
    g.append(row)
for j in range(L - 1):
    for i in range(R):
        if j == L - 2 and False:
            continue
        bm.faces.new((g[j][i], g[j][(i + 1) % R], g[j + 1][(i + 1) % R], g[j + 1][i]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
b.add(bm, "deep", False, 20)

# Teetasse, Pokal und Mond fuer die Geschichte
b = M("pokal")
b.cyl(.14, .11, .08, (0, .04, 0), "ink").cyl(.04, .04, .2, (0, .16, 0), "gold").cyl(.10, .22, .3, (0, .4, 0), "gold")
for s in (-1, 1):
    b.ring(.09, .02, (s * .23, .42, 0), "gold", (math.pi / 2, 0, 0), 20)

exec(compile(open(__file__.rsplit("/", 1)[0] + "/neu.py" if "/" in __file__ else "neu.py").read(), "neu.py", "exec"))

import os
if os.environ.get("NUR2"):          # nur die Modelle der vierten Fassung, als eigener kleiner Import
    new.clear()
    data = {k: v for k, v in data.items() if k[0] == "_"}
    exec(compile(open((__file__.rsplit("/", 1)[0] + "/" if "/" in __file__ else "") + "neu2.py").read(), "neu2.py", "exec"))
# ---------- Alles einsammeln ----------
WEG = {"haufen", "barren", "stapel", "platten"}   # frueher auf den Baendern, jetzt Kapseln und Bloecke
models = {}
fix = {v: k for k, v in data["_farben"].items()}
back = data["_farben"]
for k, tris in data.items():
    if k[0] == "_":
        continue
    out = []
    for t in tris:
        c = back.get(t[0]) or nearest(t[0])
        r_, g_, b_ = rgb(t[0])
        if k.startswith(("baum", "busch")) and g_ >= r_ and g_ >= b_:   # Laub hell genug fuer die Nacht
            c = ("leaf2", "leaf", "leaf3")[int((r_ + g_ * 3 + b_) * 997) % 3]
        out.append((c, t[1] == 7, [Vector(t[2 + i * 6:5 + i * 6]) for i in range(3)], [Vector(t[5 + i * 6:8 + i * 6]) for i in range(3)]))
    models[k] = out
for k, b in new.items():
    models[k] = b.tris

HANDS = {"loeffel", "spaten", "hammer", "spitzhacke", "bohrer", "boeller", "rucksack", "besen", "sternenspaten", "laser", "superboeller"}
SIZE = {"scholle": 1.0, "station1": 6, "station2": 6, "station3": 6, "station4": 6, "station5": 6, "station6": 6}
bpy.ops.wm.read_factory_settings(use_empty=True)
MAIN = main_material()
info, objs = {}, []
dirs = []
for i in range(20):                   # Richtungen fuer die weichen Schatten
    y = 1 - (i + .5) / 20
    r = math.sqrt(1 - y * y)
    dirs.append(Vector((r * math.cos(i * 2.4), y, r * math.sin(i * 2.4))))


def occl(tree, p, n, reach):
    q = Vector((0, 1, 0)).rotation_difference(n)
    hit = 0
    for d in dirs:
        h = tree.ray_cast(p + n * .012, q @ d, reach)
        if h[0] is not None:
            hit += 1 - h[3] / reach
    return hit / len(dirs)


names = sorted(k for k in models if k not in WEG)
sizes = {}
for at, name in enumerate(names):
    tris = models[name]
    k = HAND if name in HANDS else SIZE.get(name, S)
    pts, faces = [], []
    for c, g, p, n in tris:
        faces.append((len(pts), len(pts) + 1, len(pts) + 2))
        pts += p
    tree = BVHTree.FromPolygons(pts, faces)
    ext = max(max(p[a] for p in pts) - min(p[a] for p in pts) for a in range(3))
    groups = {}
    for t in tris:
        groups.setdefault("glas" if t[1] == "glas" else ("licht_" + t[0]) if t[1] else "haupt", []).append(t)
    grid = Vector(((at % 10) * 70.0, 0, (at // 10) * 70.0))
    for part, ts in groups.items():
        idx, verts, polys, norms, uvs, cache = {}, [], [], [], [], {}
        for c, g, p, n in ts:
            f = []
            for v, m in zip(p, n):
                key = (round(v.x, 3), round(v.y, 3), round(v.z, 3), round(m.x, 1), round(m.y, 1), round(m.z, 1), c)
                if key not in idx:
                    idx[key] = len(verts)
                    verts.append(v * k)
                    o = min(1, occl(tree, v, m, min(.8, ext * .4)) * (.5 if "leaf" in c or c == "land" else 1.35)) if part == "haupt" else 0
                    i = NAMES.index(c)
                    cache[idx[key]] = (((i % COLS) + .5) / COLS, ((i // COLS) + .06 + .88 * o) / ROWS, m)
                f.append(idx[key])
            if len(set(f)) == 3:
                polys.append(f)
        lo = Vector([min(v[a] for v in verts) for a in range(3)])
        hi = Vector([max(v[a] for v in verts) for a in range(3)])
        mid = (lo + hi) / 2
        # Blender: Z oben. Spiel (x, y, z) -> Blender (x, -z, y)
        me = bpy.data.meshes.new(f"{name}__{part}")
        me.from_pydata([((v - mid).x, -(v - mid).z, (v - mid).y) for v in verts], [], polys)
        uv = me.uv_layers.new(name="uv")
        nn = []
        for l in me.loops:
            u = cache[l.vertex_index]
            uv.data[l.index].uv = u[:2]
            nn.append((u[2].x, -u[2].z, u[2].y))
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        me.normals_split_custom_set(nn)
        me.materials.append(MAIN if part == "haupt" else glass_material() if part == "glas" else glow_material(part[6:]))
        if len(polys) > 1000 and name in new:
            sizes[name] = sizes.get(name, 0) + len(polys)
        if len(polys) > 19000:
            print("ZU VIEL", name, len(polys))
        ob = bpy.data.objects.new(f"{name}__{part}", me)
        w = grid + mid
        ob.location = (w.x, -w.z, w.y)
        bpy.context.collection.objects.link(ob)
        objs.append(ob)
        info.setdefault(name, []).append((part, [round(x, 3) for x in mid], [round(x, 3) for x in hi - lo], [round(x, 3) for x in w], "glas" if part == "glas" else HEX.get(part[6:], "")))

bpy.ops.export_scene.gltf(filepath=f"{OUT}/StealTheEarth-Modelle.glb", export_format="GLB", export_yup=True, export_apply=False, export_materials="EXPORT", export_image_format="AUTO", export_animations=False)
with open(f"{OUT}/ModelData.luau", "w") as f:
    f.write("-- Von blender/bauen.py geschrieben: Teile, Mitte und Groesse jedes Modells in Studs\nreturn {\n")
    for n in names:
        f.write(f"\t{n} = {{\n")
        for part, mid, size, w, hexa in info[n]:
            f.write('\t\t{part = "%s", mid = {%g, %g, %g}, size = {%g, %g, %g}, at = {%g, %g, %g}%s},\n' % (part, *mid, *size, *w, ', glas = true' if hexa == "glas" else f', licht = "{hexa}"' if hexa else ""))
        f.write("\t},\n")
    f.write("}\n")
tot = sum(len(o.data.polygons) for o in objs)
print(sizes)
print(len(names), "Modelle,", len(objs), "Teile,", tot, "Dreiecke")

if len(sys.argv) > 3:                 # Kontrollbild
    show = sys.argv[4].split(",") if len(sys.argv) > 4 else names
    n = math.ceil(math.sqrt(len(show) * 1.7))
    for o in objs:
        k = o.name.split("__")[0]
        if k not in show:
            o.hide_render = True
            continue
        i = show.index(k)
        lo = Vector([min(p[1][a] - p[2][a] / 2 for p in info[k]) for a in range(3)])
        hi = Vector([max(p[1][a] + p[2][a] / 2 for p in info[k]) for a in range(3)])
        s = 8.4 / max(hi - lo)
        mid = Vector(next(p[1] for p in info[k] if o.name.endswith("__" + p[0])))
        w = (mid - (lo + hi) / 2) * s
        o.scale = (s, s, s)
        o.rotation_euler = (0, 0, 0)
        o.location = (w.x + (i % n) * 10.5, -w.z, w.y - (i // n) * 10.5)
    for o in objs:                    # leicht drehen, damit man die Form sieht
        if not o.hide_render:
            i = show.index(o.name.split("__")[0])
            piv = Matrix.Translation(((i % n) * 10.5, 0, -(i // n) * 10.5))
            bpy.context.view_layer.update()
            o.matrix_world = piv @ Matrix.Rotation(.45, 4, "X") @ Matrix.Rotation(-.6, 4, "Z") @ piv.inverted() @ o.matrix_world
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 12
    sc.cycles.use_denoising = True
    rows = math.ceil(len(show) / n)
    sc.render.resolution_x, sc.render.resolution_y = 1500, int(1500 * rows / n)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = n * 10.5
    cam.location = ((n - 1) * 5.25, -100, -(rows - 1) * 5.25)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    bpy.context.collection.objects.link(cam)
    sc.camera = cam
    for e, r, c in ((3.2, (.9, .2, .5), (1, .95, .88)), (1.6, (1.3, -.3, -2.2), (.6, .45, 1))):
        l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN"))
        l.data.energy, l.data.color, l.rotation_euler = e, c, r
        bpy.context.collection.objects.link(l)
    wd = bpy.data.worlds.new("w")
    sc.world = wd
    wd.use_nodes = True
    wd.node_tree.nodes["Background"].inputs[0].default_value = (.10, .09, .2, 1)
    sc.render.filepath = sys.argv[3]
    sc.render.image_settings.file_format = "JPEG"
    bpy.ops.render.render(write_still=True)
