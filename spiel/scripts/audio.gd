class_name Audio
extends Node
## Spielt Töne ab. Mehrere Stimmen, damit sich nichts abschneidet.

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music := AudioStreamPlayer.new()
var _night := AudioStreamPlayer.new()
var _belt := AudioStreamPlayer.new()   # Summen der Förderbänder
var _last := {}
var volume := 0.8


func _ready() -> void:
	for n: String in ["dig_e0", "dig_e1", "dig_e2", "dig_l0", "dig_l1", "dig_l2", "step0", "step1", "step2", "clink", "coin", "pour", "launch", "arrive",
			"buy", "jingle", "order", "click", "hook", "winch", "stamp", "boom", "fuse", "full", "pick", "whoosh", "stone0", "stone1", "stone2", "engine", "jet"]:
		_streams[n] = load("res://sounds/%s.wav" % n)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for a: Array in [[_music, "music"], [_night, "night"], [_belt, "belt"]]:
		var s: AudioStreamOggVorbis = load("res://sounds/%s.ogg" % a[1])
		s.loop = true
		a[0].stream = s
		add_child(a[0])


func start() -> void:
	if not _music.playing:
		_music.play()
		_night.play()
		_belt.volume_db = -80.0
		_belt.play()


func set_volumes(effects: float, music: float) -> void:
	volume = effects
	_music.volume_db = linear_to_db(maxf(0.0001, music * 0.55))
	_night.volume_db = linear_to_db(maxf(0.0001, effects * 0.7))


## Je näher ein laufendes Band, desto lauter summt es
func hum(gain: float) -> void:
	_belt.volume_db = move_toward(_belt.volume_db, linear_to_db(maxf(0.0001, volume * gain * 0.5)), 2.0)


func play(id: String, gain := 1.0, pitch_var := 0.06, gap := 0.03) -> void:
	var n := id
	if id in ["dig_e", "dig_l", "step", "stone"]:
		n += str(randi() % 3)
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last.get(id, -9.0) < gap or volume <= 0.001:
		return
	_last[id] = now
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _streams[n]
	p.volume_db = linear_to_db(volume * gain)
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()
