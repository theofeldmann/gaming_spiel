# Rendert Vorschaubild und Symbol fuer Roblox aus den Modellen des Spiels.
# Start: python3 bild.py Modelle-3.glb Modelle-2.glb AUSGABE.png [thumb|icon] [Proben] [Prozent]
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix, noise

A, B2, OUT, ART, SPP, PCT = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], int(sys.argv[5]), int(sys.argv[6])
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
MOD = {}
for f in (A, B2):
    bpy.ops.import_scene.gltf(filepath=f)
bpy.context.view_layer.update()
for o in list(bpy.data.objects):
    if o.type == "MESH":
        ps = [o.matrix_world @ Vector(c) for c in o.bound_box]
        m = sum(ps, Vector()) / 8
        g = Vector((round(m.x / 70) * 70, round(m.y / 70) * 70, 0))
        o.data.transform(Matrix.Translation(-g) @ o.matrix_world)
        MOD.setdefault(o.name.split("__")[0], []).append(o.data)
    bpy.data.objects.remove(o)


def lin(h):
    return [((int(h[i:i + 2], 16) / 255 + .055) / 1.055) ** 2.4 for i in (0, 2, 4)]


def mat(name, h, rough=.5, metal=0, emit=0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin(h), 1)
    b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = rough, metal
    if emit:
        b.inputs["Emission Color"].default_value = (*lin(h), 1)
        b.inputs["Emission Strength"].default_value = emit
    return m


def put(name, mw):                    # Modell aus dem Spiel hinstellen
    for me in MOD[name]:
        o = bpy.data.objects.new(name, me)
        o.matrix_world = mw
        sc.collection.objects.link(o)


def obj(me, m, mw=Matrix(), smooth=False):
    o = bpy.data.objects.new("x", me)
    o.matrix_world = mw
    if m:
        me.materials.append(m)
    if smooth:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    sc.collection.objects.link(o)
    return o


def box(size, m, mw, bevel=.06):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bm.transform(Matrix.Diagonal((*size, 1)))
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=3, affect="EDGES")
    me = bpy.data.meshes.new("b")
    bm.to_mesh(me)
    return obj(me, m, mw)


def cone(r1, r2, h, m, mw, seg=32):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=h)
    me = bpy.data.meshes.new("c")
    bm.to_mesh(me)
    return obj(me, m, mw, True)


def ball(r, m, mw):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=r)
    me = bpy.data.meshes.new("k")
    bm.to_mesh(me)
    return obj(me, m, mw, True)


T, R = Matrix.Translation, Matrix.Rotation
rx, ry, rz = (lambda a: R(a, 4, "X")), (lambda a: R(a, 4, "Y")), (lambda a: R(a, 4, "Z"))
PI = math.pi

# ---------- Planet mit ausgegrabenem Loch ----------
RAD = 105.0
C = Vector((0, 0, -RAD))
HOLE, HR, HD = Vector((7, 17, 0)), 21.0, 17.0


def depth(x, y):
    p = Vector((x, y, 0)) * .11
    d = (Vector((x, y, 0)) - HOLE).length + noise.noise(p) * 5 + noise.noise(p * 3.1) * 1.4
    if d > HR:
        return 0, d
    t = (HR - d) / HR
    s = 4.0                            # Stufen wie beim Graben im Spiel
    q = t * 1.75 * s
    st = (math.floor(q) + min(1, (q - math.floor(q)) * 2.6)) / s
    return min(1, st) * HD, d


LAY = [(.05, "3fae4c"), (3.2, "7a4a2c"), (6.4, "95603a"), (9.6, "6a4030"), (13, "77788a"), (99, "57506e")]
bm = bmesh.new()
col = bm.verts.layers.float_color.new("farbe")
N, W = 460, 95.0
grid = []
for j in range(N + 1):
    row = []
    for i in range(N + 1):
        u, v = (i / N * 2 - 1), (j / N * 2 - 1)
        x, y = u * W * (.45 + .55 * abs(u)) + 4, v * W * (.45 + .55 * abs(v)) + 10
        k = math.hypot(x, y)
        a = min(1.5, k / RAD)
        n = Vector((x / max(k, 1e-6) * math.sin(a), y / max(k, 1e-6) * math.sin(a), math.cos(a)))
        d, dist = depth(x, y)
        w = Vector((x, y, 0))
        up = noise.noise(w * .05) * .9 if d == 0 else 0
        rough = noise.noise(w * .5) * .35 + noise.noise(w * 1.3) * .14 if d > .1 else noise.noise(w * 1.1) * .06
        vv = bm.verts.new(C + n * (RAD - d + up + rough))
        c = lin(next(h for q, h in LAY if d + noise.noise(w * .3) * .5 * (d > .2) <= q))
        f = 1 + noise.noise(w * .22) * .16 + noise.noise(w * 1.7) * .16
        if d <= .05 and dist < HR + 1.6:                  # Erdkragen am Rand
            c = lin("7a4a2c")
        vv[col] = (*[min(1, q * f) for q in c], 1)
        row.append(vv)
    grid.append(row)
for j in range(N):
    for i in range(N):
        bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
me = bpy.data.meshes.new("erde")
bm.to_mesh(me)
m = mat("erde", "ffffff", .85)
at = m.node_tree.nodes.new("ShaderNodeVertexColor")
at.layer_name = "farbe"
m.node_tree.links.new(at.outputs[0], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
obj(me, m, smooth=True)


def ground(x, y, lift=0, turn=0):     # Stelle auf der Kugel, aufrecht zur Oberflaeche
    k = math.hypot(x, y)
    a = k / RAD
    n = Vector((x / max(k, 1e-6) * math.sin(a), y / max(k, 1e-6) * math.sin(a), math.cos(a)))
    d, _ = depth(x, y)
    p = C + n * (RAD - d + lift + (noise.noise(Vector((x, y, 0)) * .05) * .9 if d == 0 else 0))
    return T(p) @ Vector((0, 0, 1)).rotation_difference(n).to_matrix().to_4x4() @ rz(turn)


# ---------- Spielfigur: Klotzfigur als Meisterdieb ----------
def figur(mw, tool="sternenspaten"):
    skin, suit, dark, stripe = mat("haut", "ffcf8a", .5), mat("anzug", "7c3aed", .5), mat("dunkel", "20202e", .55), mat("streif", "f4f1ff", .55)
    for s in (-1, 1):                 # Beine, leichter Schritt
        a = .28 * s
        L = mw @ T((s * .5, 0, 2)) @ rx(a)
        box((.98, .98, 1.5), dark, L @ T((0, 0, -.75)))
        box((1.0, 1.02, .5), suit, L @ T((0, 0, -1.75)))
    for i in range(5):                # geringelter Pulli
        box((2.0, 1.0, .42), stripe if i % 2 else suit, mw @ T((0, 0, 2.2 + i * .4)), .03)
    for s, a, o in ((-1, -2.5, .22), (1, -.95, .15)):
        L = mw @ T((s * 1.5, 0, 3.75)) @ rx(a) @ ry(o)
        for i in range(4):
            box((.98, .98, .40), suit if i % 2 else stripe, L @ T((0, 0, -.0 - i * .38)), .03)
        box((.94, .94, .5), dark, L @ T((0, 0, -1.6)))
        if s < 0:
            put(tool, L @ T((0, 0, -1.6)) @ rx(PI / 2 + .25) @ T((0, 0, .2)))
    H = mw @ T((0, 0, 4.62))
    o = cone(.62, .62, 1.2, skin, H, 48)
    o.data.polygons.foreach_set("use_smooth", [False] * len(o.data.polygons))
    b = o.modifiers.new("b", "BEVEL")
    b.width, b.segments, b.limit_method = .16, 5, "ANGLE"
    cone(.645, .645, .30, dark, H @ T((0, 0, .16)), 48)                         # Maske
    for s in (-1, 1):
        ball(.12, mat("auge", "ffffff", .3, 0, .6), H @ T((s * .22, -.60, .16)) @ Matrix.Diagonal((.95, .5, 1.05, 1)))
        ball(.055, dark, H @ T((s * .22 + .03, -.665, .15)))
    for i in range(45):               # Grinsen
        t = (i / 44 - .5) * 1.7
        ball(.042, dark, H @ rz(t * .42) @ T((0, -.625, -.20 - math.cos(t * 1.4) * .10)))
    cone(.66, .60, .28, suit, H @ T((0, 0, .56)), 48)                          # Muetze
    ball(.60, suit, H @ T((0, 0, .66)) @ Matrix.Diagonal((1, 1, .55, 1)))
    ball(.16, stripe, H @ T((0, 0, 1.05)))
    put("rucksack", mw @ T((0, .55, 3.0)) @ rz(PI))


# ---------- Himmel ----------
w = bpy.data.worlds.new("w")
sc.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (.23, .17, .55, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = .75
sc.render.film_transparent = True      # der Himmel kommt beim Zusammensetzen dazu


def flame(mw, r, h):                   # Raketenstrahl nach unten
    for k, c, e, l in ((1, "ff6a1e", 5, 1), (.72, "ffb02e", 9, .8), (.42, "fff2b0", 16, .55)):
        cone(.02, r * k, h * l, mat("fl" + c, c, .5, 0, e), mw @ T((0, 0, -h * l / 2)), 28)


def lamp(loc, e, c, size, to):
    l = bpy.data.lights.new("l", "AREA")
    l.energy, l.color, l.size = e, lin(c), size
    o = bpy.data.objects.new("l", l)
    o.location = loc
    o.rotation_euler = (Vector(to) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(o)


def sun(e, c, d):
    l = bpy.data.lights.new("s", "SUN")
    l.energy, l.color, l.angle = e, lin(c), .05
    o = bpy.data.objects.new("s", l)
    o.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(o)


def brocken(n, mid, spread, s0, s1):   # fliegende Erdbrocken
    ms = [mat("br" + h, h, .9) for h in ("8a5532", "6f4229", "a56b3f", "77788a")]
    for _ in range(n):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=random.uniform(s0, s1))
        k = random.random() * 50
        for v in bm.verts:
            v.co *= 1 + noise.noise(v.co * 1.3 + Vector((k, 0, 0))) * .45
        me = bpy.data.meshes.new("br")
        bm.to_mesh(me)
        p = Vector(mid) + Vector([random.gauss(0, 1) * q for q in spread])
        obj(me, random.choice(ms), T(p))


def titan(mw, swing=-.5):
    put("titan", mw)
    k = 3.6
    put("titan_arm", mw @ T((0, 0, 7.05 * k)) @ rx(swing))
    for s in (-1, 1):
        flame(mw @ T((s * 1.26 * k, -.1 * k, .45 * k)), .50 * k, 13)
        flame(mw @ T((s * .85 * k, 1.75 * k, 5.2 * k)), .28 * k, 7)


cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
sc.collection.objects.link(cam)
sc.camera = cam


def look(p, to, fov):
    cam.location = p
    cam.rotation_euler = (Vector(to) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    cam.data.angle = math.radians(fov)


sun(3.4, "ffe9c8", (.55, .75, -.75))
sun(1.6, "9d7bff", (-.8, -.35, -.35))
if ART == "thumb":
    sc.render.resolution_x, sc.render.resolution_y = 1920, 1080
    look((-1, -39, 11), (.5, 11, 2.2), 62)
    titan(T((15.5, 21, -3.6)) @ rz(-.3) @ ry(-.05) @ Matrix.Scale(.60, 4), -.5)
    figur(ground(-5.6, -17.5, 0, .28) @ Matrix.Scale(1.32, 4))
    put("schatztruhe_auf", ground(3.0, -14.5, 0, -.3) @ Matrix.Scale(.95, 4))
    put("drohne", T((-1.5, 6, 3.4)) @ rz(.3) @ Matrix.Scale(1.0, 4))
    put("mini_flug", T((9.6, -10, 1.8)) @ rz(-.4) @ Matrix.Scale(.9, 4))
    for x, y, n, s in ((-34, 30, "baum1", 1), (-26, 38, "baum2", 1.1), (-42, 22, "baum3", 1), (45, 20, "baum2", 1), (-20, 44, "baum3", .9), (38, 44, "baum1", 1)):
        put(n, ground(x, y, -.3, x) @ Matrix.Scale(s, 4))
    put("gartenhaus", ground(-31, 26, 0, .5) @ Matrix.Scale(.7, 4))
    for x, y in ((-14, -13), (-19, -8), (13, -17), (17, -13), (-5, -14), (-24, -12)):
        put("blume", ground(x, y, 0, x) @ Matrix.Scale(1.2, 4))
    for x, y, n in ((2, 16, "erz_gold"), (12, 14, "erz_diamant"), (-3, 21, "erz_kupfer"), (17, 23, "erz_gold"), (6, 25, "erz_diamant")):
        put(n, ground(x, y, -.6, x * 2) @ Matrix.Scale(1.0, 4))
    brocken(46, (8, 15, -1), (7, 5, 3), .3, 1.1)
    for i in range(7):
        put(("kapsel_golderz", "kapsel_erde", "kapsel_kupfererz")[i % 3], T((random.uniform(1, 13), random.uniform(3, 16), random.uniform(1, 9))) @ rx(random.random() * 6) @ rz(random.random() * 6))
    lamp((-4, -36, 14), 2600, "fff0dc", 9, (-6, -20, 4))
    lamp((9, 15, -9), 5200, "ffb04a", 7, (9, 17, 8))
    lamp((20, -6, 34), 14000, "e6dcff", 12, (20, 26, 24))
else:
    sc.render.resolution_x = sc.render.resolution_y = 1024
    look((0, -37, 9.5), (0, 0, 5.7), 26.5)
    figur(ground(-1.9, -10, 0, .30) @ Matrix.Scale(1.5, 4))
    put("schatztruhe_auf", ground(3.6, -6, 0, -.35) @ Matrix.Scale(.72, 4))
    titan(T((8.6, 34, -1.6)) @ rz(-.25) @ Matrix.Scale(.53, 4), -.5)
    brocken(16, (5, 8, 4), (5, 3, 3), .3, .8)
    lamp((-4, -34, 12), 2600, "fff0dc", 9, (-2, -10, 6))
    lamp((9, 15, -9), 5200, "ffb04a", 7, (9, 17, 8))
    lamp((20, 10, 34), 14000, "e6dcff", 12, (15, 45, 24))
sc.render.engine = "CYCLES"
sc.cycles.samples, sc.cycles.use_denoising = SPP, True
sc.cycles.max_bounces = 5
sc.render.resolution_percentage = PCT
sc.view_settings.view_transform = "Standard"
sc.view_settings.look = "None"
sc.render.image_settings.file_format, sc.render.image_settings.color_mode = "PNG", "RGBA"
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
