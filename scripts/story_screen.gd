class_name StoryScreen
extends Control
## Scene di dialogo. Righe:
##   "@bg:nome", "@mus:nome"           sfondo e musica
##   "chi|espressione|testo"           battuta (chi vuoto = narratore)
##   "!tipo:argomenti"                 effetto, vedi Game.fx_apply(); vale quando la scena finisce
##   {"ask": battuta, "opts": [{"t": testo, "then": righe}]}   scelta
##   {"drill": esercizio, "title": titolo, "who": chi, "foes": avversari, "good": righe, "ok": righe}   minigioco, vedi Drill
##   {"if": condizione, "then": righe, "else": righe}

signal done

var embedded := false
var overlay := false          # sopra la mappa, senza sfondo
var memory := false           # scena rivista dall'album: nessun effetto
var _lines: Array = []
var _i := -1
var _bg: TextureRect
var _l: TextureRect
var _r: TextureRect
var _name: Label
var _text: Label
var _tag: PanelContainer
var _chapter := ""
var _title := ""
var _typing := false
var _acc := 0.0
var _ready_for_input := false
var _over := false
var stage: DrillStage         # minigioco in corso
var _fx: Array = []
var _opts: Array = []         # scelte in attesa
var _choice: Control
var _toasts: VBoxContainer


func setup(lines: Array, chapter := "", title := "") -> void:
	_lines = lines.duplicate()
	_chapter = chapter
	_title = title


func _ready() -> void:
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = UI.bg("bg/locker", 0.1)
	_bg.visible = not overlay
	add_child(_bg)
	if overlay:
		var dim := ColorRect.new()
		dim.color = Color(0.03, 0.05, 0.16, 0.35)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(UI.full(dim))
	_l = UI.pic(null, Vector2(224, 224))
	_r = UI.pic(null, Vector2(224, 224))
	_r.flip_h = true
	add_child(_l)
	add_child(_r)
	var p := Panel.new()
	p.name = "Box"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	_text = UI.label("", 25)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(_text)
	_tag = PanelContainer.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.add_theme_stylebox_override("panel", UI.box(UI.ORANGE, UI.CREAM, 2, 4, 10))
	_name = UI.label("", 22, Color.WHITE, 4)
	_tag.add_child(_name)
	add_child(_tag)
	var skip := UI.button("Salta", skip, Vector2(76, 34), Color("5a648c"))
	skip.name = "Skip"
	add_child(skip)
	_toasts = UI.vbox(3)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)
	resized.connect(_layout)
	_layout()
	if _chapter != "":
		await _card()
	_ready_for_input = true
	_next()


func _layout() -> void:
	var sf := UI.safe(self)
	var p: Control = get_node("Box")
	p.position = Vector2(14 + sf.x, size.y - 112)
	p.size = Vector2(size.x - 28 - sf.x - sf.y, 102)
	_text.position = Vector2(16, 16)
	_text.size = p.size - Vector2(32, 22)
	_l.position = Vector2(30 + sf.x, size.y - 112 - 222)
	_r.position = Vector2(size.x - 254 - sf.y, size.y - 112 - 222)
	_tag.position = Vector2(26 + sf.x, size.y - 130)
	_toasts.position = Vector2(14 + sf.x, 10)
	(get_node("Skip") as Control).position = Vector2(size.x - 88 - sf.y, 8)


func _card() -> void:
	Snd.music("story")
	var c := ColorRect.new()
	c.color = Color("0c1230")
	add_child(UI.full(c))
	var v := UI.vbox(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(UI.full(v))
	for x: Array in [[_chapter, 28, UI.GOLD], [_title, 56, Color.WHITE]]:
		var l := UI.label(x[0], x[1], x[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	v.modulate.a = 0
	var t := create_tween()
	t.tween_property(v, "modulate:a", 1.0, 0.5)
	t.tween_interval(1.3)
	t.tween_property(c, "modulate:a", 0.0, 0.5)
	await t.finished
	c.queue_free()


func _next() -> void:
	if not _advance_to_line():
		_finish()
		return
	_opts = []
	var line: Variant = _lines[_i]
	if line is Dictionary and line.has("drill"):
		_play(line)
		return
	if line is Dictionary:
		_opts = line["opts"]
		line = line["ask"]
	_say(line)


## Esegue sfondi, effetti e condizioni fino alla prossima battuta. Falso se le righe sono finite.
func _advance_to_line() -> bool:
	_i += 1
	while _i < _lines.size():
		var l: Variant = _lines[_i]
		if l is Dictionary:
			if l.has("ask") or l.has("drill"):
				return true
			_insert(l["then"] if Game.cond(l["if"]) else l["else"])
		elif l.begins_with("!"):
			if not memory:
				_fx.append(l)
				_toast(Game.fx_text(l))
		elif l.begins_with("@"):
			var a: PackedStringArray = l.substr(1).split(":")
			if a[0] == "bg":
				_bg.texture = DB.tex("bg/" + a[1])
				_l.texture = null
				_r.texture = null
			elif a[0] == "mus" and not embedded:
				Snd.music(a[1])
		else:
			return true
		_i += 1
	return false


## Un minigioco dentro la scena: con 4 punti su 6 seguono le righe "good", altrimenti "ok".
func _play(l: Dictionary) -> void:
	stage = DrillStage.new()
	stage.can_skip = true
	stage.setup(l["drill"], l["who"], l["title"], l["foes"], l.get("sky", ""))
	stage.size = size
	var back := TextureRect.new()
	back.texture = _bg.texture
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UI.full(back))
	add_child(UI.full(stage))
	var pts: int = await stage.done
	back.queue_free()
	stage.queue_free()
	stage = null
	_insert(l["good"] if pts >= 4 else l["ok"])
	_next()


func _insert(more: Array) -> void:
	_lines = _lines.slice(0, _i + 1) + more + _lines.slice(_i + 1)


func _toast(t: String) -> void:
	if t == "":
		return
	Snd.play("good")
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.add_child(UI.label(t, 21, UI.GOLD))
	_toasts.add_child(p)
	var w := create_tween()
	w.tween_interval(3.0)
	w.tween_property(p, "modulate:a", 0.0, 0.5)
	w.tween_callback(p.queue_free)


func _show_choice() -> void:
	_choice = UI.vbox(7)
	_choice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_choice)
	for k in _opts.size():
		_choice.add_child(UI.button(_opts[k]["t"], choose.bind(k), Vector2(372, 46), Color("2f5fb0")))
	_choice.reset_size()
	var sf := UI.safe(self)         # dalla parte opposta a chi parla, per non coprirgli il viso
	var on_left := _r.texture != null and _r.modulate == Color.WHITE
	_choice.position = Vector2(14 + sf.x if on_left else size.x - 14 - sf.y - _choice.size.x, maxf(46, size.y - 136 - _choice.size.y))
	_choice.modulate.a = 0.0
	create_tween().tween_property(_choice, "modulate:a", 1.0, 0.15)


func choose(k: int) -> void:
	if _choice == null or _over:
		return
	_choice.queue_free()
	_choice = null
	_insert(_opts[k]["then"])
	_next()


func choosing() -> bool:
	return _choice != null


## Salta fino alla prossima scelta, senza perdere effetti lungo la strada.
func skip() -> void:
	if _over or not _ready_for_input or _choice or stage:
		return
	while _opts.is_empty():
		if not _advance_to_line():
			_finish()
			return
		if _lines[_i] is Dictionary and _lines[_i].has("drill"):
			_insert(_lines[_i]["ok"])
		elif _lines[_i] is Dictionary:
			_opts = _lines[_i]["opts"]
			_say(_lines[_i]["ask"])
	_acc = 1e6


func _say(line: String) -> void:
	var s := line.split("|", true, 2)
	var who := s[0]
	_tag.visible = who != ""
	if who != "":
		_name.text = DB.people[who]["short"]
		_tag.reset_size()
		var team: String = DB.people[who]["team"]
		var right: bool = team != "cometa" and who != "mister" or DB.people[who].has("art") and not Game.roster.has(who)
		var f := _r if right else _l
		f.texture = DB.portrait(who, s[1])
		(_l if right else _r).modulate = Color(0.55, 0.58, 0.72)
		f.modulate = Color.WHITE
		_tag.position.x = size.x - 40 - _tag.get_combined_minimum_size().x - UI.safe(self).y if right else 26 + UI.safe(self).x
		var y := size.y - 334
		f.position.y = y - 10
		create_tween().tween_property(f, "position:y", y, 0.14)
		if s[1] == "shock" or s[1] == "shout":
			f.scale = Vector2(1.04, 1.04)
			create_tween().tween_property(f, "scale", Vector2.ONE, 0.2)
	else:
		_l.modulate = Color(0.55, 0.58, 0.72)
		_r.modulate = Color(0.55, 0.58, 0.72)
	if s[2].contains("ha imparato") or s[2].contains("hanno imparato"):
		Snd.play("learn")
		_text.add_theme_color_override("font_color", UI.GOLD)
	else:
		_text.add_theme_color_override("font_color", UI.CREAM)
	_text.text = s[2]
	_text.visible_characters = 0
	_typing = true
	_acc = 0.0


func _process(d: float) -> void:
	if not _typing:
		return
	_acc += d * 55.0
	var n := int(_acc)
	if n > _text.visible_characters:
		if n / 3 != _text.visible_characters / 3:
			Snd.play("blip", 0.9 + (n % 5) * 0.03)
		_text.visible_characters = n
	if n >= _text.text.length():
		_text.visible_characters = -1
		_typing = false
		if not _opts.is_empty() and _choice == null:
			_show_choice()


func advance() -> void:
	if not _ready_for_input or _over or stage:
		return
	if _typing:
		_acc = 1e6
	elif _opts.is_empty():
		_next()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		advance()


func back() -> void:
	if stage:
		stage.leave()
	else:
		advance()


func _finish() -> void:
	if _over or not _ready_for_input:
		return
	_over = true
	Game.fx_apply(_fx)
	done.emit()
