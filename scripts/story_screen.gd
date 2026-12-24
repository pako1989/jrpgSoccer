class_name StoryScreen
extends Control
## Scene di dialogo. Righe: "@bg:nome", "@mus:nome" oppure "chi|espressione|testo".

signal done

var embedded := false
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


func setup(lines: Array, chapter := "", title := "") -> void:
	_lines = lines
	_chapter = chapter
	_title = title


func _ready() -> void:
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = UI.bg("bg/locker", 0.1)
	add_child(_bg)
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
	var skip := UI.button("Salta", _finish, Vector2(76, 34), Color("5a648c"))
	skip.name = "Skip"
	add_child(skip)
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
	_i += 1
	while _i < _lines.size() and (_lines[_i] as String).begins_with("@"):
		var a := (_lines[_i] as String).substr(1).split(":")
		if a[0] == "bg":
			_bg.texture = DB.tex("bg/" + a[1])
			_l.texture = null
			_r.texture = null
		elif a[0] == "mus" and not embedded:
			Snd.music(a[1])
		_i += 1
	if _i >= _lines.size():
		_finish()
		return
	var s := (_lines[_i] as String).split("|", true, 2)
	var who := s[0]
	_tag.visible = who != ""
	if who != "":
		_name.text = DB.people[who]["short"]
		_tag.reset_size()
		var team: String = DB.people[who]["team"]
		var right: bool = team != "cometa" and who != "mister"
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


func advance() -> void:
	if not _ready_for_input or _over:
		return
	if _typing:
		_acc = 1e6
	else:
		_next()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		advance()


func back() -> void:
	advance()


func _finish() -> void:
	if _over or not _ready_for_input:
		return
	_over = true
	done.emit()
