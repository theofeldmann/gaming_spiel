extends SceneTree
## Schreibt LIZENZEN-ENGINE.txt mit allen Lizenzen, die in der Engine stecken.


func _init() -> void:
	var f := FileAccess.open("res://LIZENZEN-ENGINE.txt", FileAccess.WRITE)
	f.store_line("Bausteine der Godot Engine und ihre Lizenzen\n")
	for c: Dictionary in Engine.get_copyright_info():
		f.store_line(c.name)
		for p: Dictionary in c.parts:
			for l: String in p.copyright:
				f.store_line("    (c) " + l)
			f.store_line("    Lizenz: " + p.license)
	var texts := Engine.get_license_info()
	for k: String in texts:
		f.store_line("\n--------------------------------------------------------------\n%s\n\n%s" % [k, texts[k]])
	f.close()
	quit()
