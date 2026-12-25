extends Node
## Musica in loop ed effetti sonori.

var _music: AudioStreamPlayer
var _crowd: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _cur := ""
var _mix: AudioStreamSynchronized        # brano con la traccia calda, che si alza quando l'azione preme
var _heat := 0.0
var _want := 0.0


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
	_blend()
	for p in _pool:
		p.volume_db = linear_to_db(maxf(0.0001, Game.options["sfx"]))


func _process(d: float) -> void:
	if absf(_want - _heat) > 0.005:
		_heat = move_toward(_heat, _want, d * (0.9 if _want > _heat else 0.35))      # sale in fretta, scende piano
		_blend()


## Quanto e' caldo il momento, da 0 a 1: alza il pubblico e la seconda traccia della musica.
func heat(v: float) -> void:
	_want = clampf(v, 0.0, 1.0)


func heat_now() -> float:
	return _heat


func _blend() -> void:
	_crowd.volume_db = linear_to_db(maxf(0.0001, Game.options["sfx"] * lerpf(0.4, 1.0, _heat)))
	if _mix:
		_mix.set_sync_stream_volume(1, linear_to_db(maxf(0.0001, _heat)))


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
	_mix = null
	_want = 0.0
	_heat = 0.0
	if ResourceLoader.exists("res://assets/audio/mus_%s_hot.ogg" % n):
		_mix = AudioStreamSynchronized.new()
		_mix.stream_count = 2
		_mix.set_sync_stream(0, _stream("mus_" + n, true))
		_mix.set_sync_stream(1, _stream("mus_%s_hot" % n, true))
		_blend()
	_music.stream = _mix if _mix else _stream("mus_" + n, true)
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
