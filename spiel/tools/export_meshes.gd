extends SceneTree
## Schreibt alle Modelle als JSON, damit Blender sie weiterbearbeitet (roblox/blender/bauen.py).
## Start: godot --headless --path spiel -s tools/export_meshes.gd -- /tmp/rbx/modelle.json

func _init() -> void:
	var M := {
		"baum1": Models.tree(true, 1), "baum2": Models.tree(true, 5), "baum3": Models.tree(false, 3), "busch": Models.bush(), "blume": Models.flower("signal"), "fels": Models.boulder(),
		"gartenhaus": Models.garden_house(), "krause": Models.krause(), "zaun": Models.fence(), "laterne": Models.lantern(), "zentrale": Models.hq(),
		"luke_verkauf": Models.hatch(true), "luke_station": Models.hatch(false), "hebel": Models.lever(), "ziegelpresse": Models.press(), "karre": Models.barrow(), "rakete": Models.capsule(),
		"boeller": Models.cracker(), "loeffel": Models.spoon(), "spaten": Models.spade(), "hammer": Models.jackhammer(), "dieb": Models.thief(), "roboter": Models.robot(false), "roboter2": Models.robot(true), "roboterarm": Models.robot_arm(),
		"band": FactoryModels.belt(), "kurve_l": FactoryModels.curve(1.0), "kurve_r": FactoryModels.curve(-1.0), "verteiler": FactoryModels.splitter(), "sortierer": FactoryModels.sorter(), "einwurf": FactoryModels.packer(), "rampe": FactoryModels.ramp(),
		"presse": FactoryModels.autopress(), "brecher": FactoryModels.crusher(), "mischer": FactoryModels.mixer(), "dock": FactoryModels.dock(false), "dock2": FactoryModels.dock(true), "windrad": FactoryModels.wind(),
		"kiste": FactoryModels.crate(), "haufen": FactoryModels.heap(), "stapel": FactoryModels.stack(), "minibagger": FactoryModels.digger_body(), "minibagger_arm": FactoryModels.digger_arm(),
	}
	var out := {}
	for k: String in M:
		var list: Array = M[k] if M[k] is Array else [M[k]]
		for i in list.size():
			var m: Variant = list[i]
			var node: MeshInstance3D = m if m is MeshInstance3D else null
			var tris: Array = []
			_add(m.mesh if node != null else m, Transform3D.IDENTITY, tris)
			if node != null:
				for c in node.find_children("*", "MeshInstance3D", true, false):
					_add(c.mesh, c.transform, tris)
			out[k + ("" if i == 0 else "_dreh")] = tris
	out["_move"] = {}
	for k: String in FactoryModels.MOVING:
		var p: Vector3 = FactoryModels.MOVING[k]
		out["_move"][k] = [p.x, p.y, p.z]
	var names := {}
	for k: String in MeshBuilder.C:
		names[MeshBuilder.C[k].to_html(false)] = k
	out["_farben"] = names
	out["_w"] = FactoryModels.W
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()


func _add(mesh: Mesh, xf: Transform3D, tris: Array) -> void:
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in range(0, v.size(), 3):
			var t: Array = [c[i].to_html(false), int(u[i].x)]
			for k: int in [i, i + 2, i + 1]:       # Blender zählt gegen den Uhrzeigersinn
				var p := xf * v[k]
				var q := (xf.basis * n[k]).normalized()
				t.append_array([snappedf(p.x, 0.0001), snappedf(p.y, 0.0001), snappedf(p.z, 0.0001), snappedf(q.x, 0.01), snappedf(q.y, 0.01), snappedf(q.z, 0.01)])
			tris.append(t)
