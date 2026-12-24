extends Node
## Musica in loop ed effetti sonori.

var _music: AudioStreamPlayer
var _crowd: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _cur := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_crowd = AudioStreamPlayer.new()
	add_child(_crowd)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	apply()


func apply() -> void:
	_music.volume_db = linear_to_db(maxf(0.0001, Game.options["music"] * 0.6))
	_crowd.volume_db = linear_to_db(maxf(0.0001, Game.options["sfx"] * 0.5))
	for p in _pool:
		p.volume_db = linear_to_db(maxf(0.0001, Game.options["sfx"]))


func _stream(n: String, loop := false) -> AudioStream:
	if not _cache.has(n):
		var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n)
		s.loop = loop
		_cache[n] = s
	return _cache[n]


func music(n: String) -> void:
	if n == _cur:
		return
	_cur = n
	if n == "":
		_music.stop()
		return
	_music.stream = _stream("mus_" + n, true)
	_music.play()


func crowd(on: bool) -> void:
	if on and not _crowd.playing:
		_crowd.stream = _stream("sfx_crowd", true)
		_crowd.play()
	elif not on:
		_crowd.stop()


func play(n: String, pitch := 1.0) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _stream("sfx_" + n)
	p.pitch_scale = pitch
	p.play()
