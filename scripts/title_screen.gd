class_name TitleScreen
extends Control

var _ball: FxBall
var _t := 0.0
var _panel: Control


func _ready() -> void:
	Snd.music("title")
	add_child(UI.bg("bg/town_sunset"))
	_ball = FxBall.new()
	_ball.fx = "comet"
	_ball.col = Color("ff9a2e")
	_ball.power = 1.0
	_ball.scale = Vector2(1.4, 1.4)
	add_child(_ball)
	for x: Array in [["nico", 0.90, 224, "happy"], ["mira", 0.55, 224, "normal"], ["leo", 0.73, 280, "determined"]]:
		var f := UI.pic(DB.portrait(x[0], x[3]), Vector2(x[2], x[2]))
		add_child(f)
		f.anchor_left = x[1]
		f.anchor_right = x[1]
		f.anchor_top = 1.0
		f.anchor_bottom = 1.0
		f.offset_left = -x[2] / 2.0
		f.offset_right = x[2] / 2.0
		f.offset_top = -x[2] * 1.0
		f.offset_bottom = 0
	var m := UI.margin(28, 18, 0, 14)
	add_child(UI.full(m))
	var v := UI.vbox(8)
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	m.add_child(v)
	var t := UI.label("TIRO COMETA", 84, Color.WHITE, 22)
	t.add_theme_color_override("font_outline_color", Color("a8301c"))
	v.add_child(t)
	v.add_child(UI.label("Il sogno di Porto Sereno", 28, UI.GOLD, 8))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var saved := Game.any_save()
	if saved:
		if not Game.has_save():          # l'ultima usata e' stata cancellata
			Game.use_slot(range(Game.SLOTS).filter(func(i: int) -> bool: return Game.has_save(i))[0])
		v.add_child(UI.button("CONTINUA", _continue, Vector2(270, 48)))
	v.add_child(UI.button("NUOVA PARTITA", _new, Vector2(270, 48), Color("3f6fc0") if saved else UI.ORANGE))
	var low := UI.hbox(8)
	v.add_child(low)
	if saved:
		low.add_child(UI.button("Partite", _slots, Vector2(131, 38), Color("8a5bd0")))
	low.add_child(UI.button("Opzioni", func() -> void: _open(OptionsPanel.new()), Vector2(131, 38), Color("5a648c")))
	for c in v.get_children():
		if c is Button or c == low:
			c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


func _process(d: float) -> void:
	_t += d
	var k := fmod(_t / 5.0, 1.0)
	_ball.position = Vector2(lerpf(-200, size.x + 300, k), lerpf(size.y * 0.62, -30, k))
	_ball.rotation = -0.32


func _open(p: Control) -> void:
	_panel = p
	add_child(p)


func _continue() -> void:
	if Game.load_game():
		var h := Held.read()
		if h.is_empty():
			get_parent().hub()
			return
		var p := ConfirmPanel.new()
		p.text = Held.text(h)
		p.labels = ["Lascia stare", "Riprendi"]
		p.yes.connect(func() -> void: get_parent().resume(h))
		p.no.connect(func() -> void:
			Held.drop()
			get_parent().hub())
		_open(p)
	else:
		_slots()


## Una partita nuova va nel primo posto libero; se sono tutti presi si sceglie quale cancellare.
func _new() -> void:
	var i := Game.free_slot()
	if i >= 0:
		_ask_difficulty(i)
	else:
		_slots()


func _slots() -> void:
	var p := SlotsPanel.new()
	p.play.connect(func(i: int) -> void:
		Game.use_slot(i)
		_continue())
	p.fresh.connect(_ask_difficulty)
	p.tree_exited.connect(_closed)
	_open(p)


## Se nel frattempo si e' cancellata qualche partita, i pulsanti cambiano.
func _closed() -> void:
	if is_inside_tree() and not is_queued_for_deletion() and not Game.has_save():
		get_parent().title()


func _ask_difficulty(i: int) -> void:
	var p := DifficultyPanel.new()
	p.slot = i
	p.chosen.connect(_start)
	add_child(p)


func _start() -> void:
	Held.drop()
	Game.new_game()
	Game.save_game()
	get_parent().story()


func back() -> void:
	if is_instance_valid(_panel) and _panel.is_inside_tree():
		if _panel is OptionsPanel:
			Game.save_options()
		_panel.queue_free()
	else:
		get_tree().quit()
