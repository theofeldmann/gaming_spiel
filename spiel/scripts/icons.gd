class_name Icons
extends RefCounted
## Bildchen für Laden, Skilltree und Bauleiste. Sie entstehen aus den Modellen mit tools/make_icons.gd.

static var _tex := {}


static func get_icon(id: String) -> Texture2D:
	if not _tex.has(id):
		var p := "res://icons/%s.png" % id
		_tex[id] = load(p) if ResourceLoader.exists(p) else null
	return _tex[id]
