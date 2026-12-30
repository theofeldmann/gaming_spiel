# Rendert die Welt aus fotos.json in Blender: python3 welt.py fotos.json modelle.glb ORDNER [namen]
import bpy, json, sys, math
from mathutils import Matrix, Vector, Quaternion
D = json.load(open(sys.argv[1]))["world"]
names = sys.argv[4].split(",") if len(sys.argv) > 4 else list(D)
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
def lin(h): return [((int(h[i:i+2], 16) / 255 + .055) / 1.055) ** 2.4 for i in (0, 2, 4)]
def mat(col, m, t):
    k = f"{col}_{m}_{t}"
    if k in bpy.data.materials: return bpy.data.materials[k]
    x = bpy.data.materials.new(k); x.use_nodes = True; b = x.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin(col), 1); b.inputs["Roughness"].default_value = .7
    if m == "Neon": b.inputs["Emission Color"].default_value = (*lin(col), 1); b.inputs["Emission Strength"].default_value = 3
    if m in ("Metal", "DiamondPlate"): b.inputs["Metallic"].default_value = .6; b.inputs["Roughness"].default_value = .4
    if t: b.inputs["Alpha"].default_value = 1 - t
    return x
for n in names:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=sys.argv[2])
    src = {o.name: o.data for o in bpy.data.objects if o.type == "MESH"}
    dim = {k: [max(v.co[a] for v in m.vertices) - min(v.co[a] for v in m.vertices) for a in range(3)] for k, m in src.items()}
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    bpy.ops.mesh.primitive_cube_add(size=1); cube = bpy.context.object.data
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.5); ball = bpy.context.object.data
    bpy.ops.mesh.primitive_cylinder_add(radius=.5, depth=1, rotation=(0, math.pi/2, 0)); bpy.ops.object.transform_apply(rotation=True); cyl = bpy.context.object.data
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    for i, p in enumerate(D[n]["parts"]):
        f = p["cf"]; pos = C @ Vector(f[:3]); R = Matrix((f[3:6], f[6:9], f[9:12])); r = C @ R @ C.transposed(); s = p["s"]; s = (s[0], s[2], s[1])
        if p.get("mesh") and p["mesh"] in src:
            me = src[p["mesh"]]; dd = dim[p["mesh"]]; s = [a / max(b, 1e-4) for a, b in zip(s, dd)]
            if p.get("tint") and "licht" not in p["mesh"]: me = me.copy(); me.materials.clear(); me.materials.append(mat(p["col"], p["m"], p.get("t") or 0))
        else:
            me = {"Ball": ball, "Cylinder": cyl}.get(p.get("shape"), cube).copy(); me.materials.clear(); me.materials.append(mat(p["col"], p["m"], p.get("t") or 0))
        o = bpy.data.objects.new(f"p{i}", me); o.matrix_world = Matrix.Translation(pos) @ r.to_4x4() @ Matrix.Diagonal((*s, 1)); bpy.context.collection.objects.link(o)
    h = D[n]["height"]
    if h:                             # Boden als weiches Hoehenfeld
        H = {tuple(map(int, k.split(","))): v for k, v in h.items()}
        vs, fs, ms, idx = [], [], [], {}
        def corner(x, z):
            if (x, z) not in idx:
                q = [H[c] for c in ((x, z), (x-1, z), (x, z-1), (x-1, z-1)) if c in H]
                idx[(x, z)] = len(vs); vs.append((x * 4, -z * 4, sum(q) / len(q)))
            return idx[(x, z)]
        pal = [("3f9a54", .5), ("6e4329", 8.1), ("b0633a", 16.1), ("7f8390", 32.1), ("44425e", 47), ("ff8a3c", 99)]
        me = bpy.data.meshes.new("boden")
        for (x, z), v in H.items():
            fs.append((corner(x, z), corner(x, z + 1), corner(x + 1, z + 1), corner(x + 1, z))); ms.append(next(i for i, e in enumerate(pal) if -v < e[1]))
        me.from_pydata(vs, [], fs)
        for c, _ in pal: me.materials.append(mat(c, "Neon" if c == "ff8a3c" else "x", 0))
        me.polygons.foreach_set("material_index", ms); me.polygons.foreach_set("use_smooth", [True] * len(fs))
        bpy.context.collection.objects.link(bpy.data.objects.new("boden", me))
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 20; sc.cycles.use_denoising = True; sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    f = D[n]["cam"]; cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); cam.data.sensor_fit = "VERTICAL"; cam.data.angle = math.radians(70); cam.data.clip_end = 5000
    R = Matrix((f[3:6], f[6:9], f[9:12])); cam.matrix_world = Matrix.Translation(C @ Vector(f[:3])) @ (C @ R).to_4x4(); bpy.context.collection.objects.link(cam); sc.camera = cam
    stage = n.startswith("szene")
    for e, rot, c in ((2.2, (.7, .3, .6), (1, .93, .85)), (1.0, (1.2, -.4, -2.2), (.6, .45, 1))):
        l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); l.data.energy, l.data.color, l.rotation_euler = e, c, rot; bpy.context.collection.objects.link(l)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.09, .07, .19, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.6
    sc.render.image_settings.file_format = "JPEG"; sc.render.filepath = f"{sys.argv[3]}/welt_{n}.jpg"; bpy.ops.render.render(write_still=True)
