class_name SaveGame
extends RefCounted
## Speichert in den Benutzerordner. Neben dem aktuellen Stand bleiben die letzten drei liegen.

const PATH := "user://spielstand.json"
const REPORT := "user://testbericht.txt"
const BACKUPS := 3
static var suffix := ""                # Testläufe schreiben nie in den echten Spielstand


static func path(i: int = 0) -> String:
	return PATH.replace(".json", suffix + ("" if i == 0 else "_sicherung%d" % i) + ".json")


static func exists() -> bool:
	return not read().is_empty()


static func write(state: GameState, extra := {}) -> bool:
	var tmp := path() + ".neu"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state.to_dict().merged(extra)))
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	for i in range(BACKUPS, 0, -1):
		if FileAccess.file_exists(path(i - 1)):
			if FileAccess.file_exists(path(i)):
				DirAccess.remove_absolute(path(i))
			DirAccess.rename_absolute(path(i - 1), path(i))
	return DirAccess.rename_absolute(tmp, path()) == OK


## Nimmt den neuesten Stand, der sich lesen lässt.
static func read() -> Dictionary:
	for i in BACKUPS + 1:
		if not FileAccess.file_exists(path(i)):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path(i))) == OK and json.data is Dictionary and json.data.has("version"):
			return json.data
	return {}


static func clear() -> void:
	for i in BACKUPS + 1:
		if FileAccess.file_exists(path(i)):
			DirAccess.remove_absolute(path(i))
