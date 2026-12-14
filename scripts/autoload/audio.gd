extends Node
## Music (with crossfade) and pooled sound effects.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const POOL_SIZE := 14

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active: AudioStreamPlayer
var _current := ""
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _last_play := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus)
			AudioServer.set_bus_send(idx, "Master")
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	_active = _music_a
	for i in POOL_SIZE:
		_pool.append(_make_player("SFX"))


func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _db(v: float) -> float:
	return linear_to_db(clampf(v, 0.0001, 1.0))


func set_volumes(master: float, music: float, sfx_v: float) -> void:
	AudioServer.set_bus_volume_db(0, _db(master))
	AudioServer.set_bus_mute(0, master <= 0.001)
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	if mi >= 0:
		AudioServer.set_bus_volume_db(mi, _db(music))
		AudioServer.set_bus_mute(mi, music <= 0.001)
	if si >= 0:
		AudioServer.set_bus_volume_db(si, _db(sfx_v))
		AudioServer.set_bus_mute(si, sfx_v <= 0.001)


func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		push_warning("Missing audio: " + path)
		_cache[path] = null
		return null
	var s: AudioStream = load(path)
	_cache[path] = s
	return s


func play_music(track: String, fade := 0.6, loop := true) -> void:
	if track == _current and _active.playing:
		return
	var stream := _load(MUSIC_DIR + track + ".ogg")
	if stream == null:
		return
	_current = track
	if stream is AudioStreamOggVorbis:
		stream = stream.duplicate()
		stream.loop = loop
	var old := _active
	_active = _music_b if _active == _music_a else _music_a
	_active.stream = stream
	_active.volume_db = -40.0
	_active.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_active, "volume_db", 0.0, fade)
	if old.playing:
		tw.tween_property(old, "volume_db", -40.0, fade)
		tw.chain().tween_callback(old.stop)


func stop_music(fade := 0.5) -> void:
	_current = ""
	var p := _active
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -40.0, fade)
	tw.tween_callback(p.stop)


func play_jingle(track: String) -> void:
	play_music(track, 0.15, false)


func sfx(name: String, pitch_var := 0.0, volume_db := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if _last_play.get(name, -1000) > now - 35:
		return  # avoid stacking the same sound in one frame
	_last_play[name] = now
	var stream := _load(SFX_DIR + name + ".wav")
	if stream == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + (randf_range(-pitch_var, pitch_var) if pitch_var > 0.0 else 0.0)
	p.play()
