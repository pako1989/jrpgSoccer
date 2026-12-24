class_name TitleScreen
extends Control

var _ball: FxBall
var _t := 0.0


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
	if Game.has_save():
		v.add_child(UI.button("CONTINUA", _continue, Vector2(220, 48)))
	v.add_child(UI.button("NUOVA PARTITA", _new, Vector2(220, 48), UI.ORANGE if not Game.has_save() else Color("3f6fc0")))
	v.add_child(UI.button("Opzioni", func() -> void: add_child(OptionsPanel.new()), Vector2(220, 38), Color("5a648c")))
	for c in v.get_children():
		if c is Button:
			c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


func _process(d: float) -> void:
	_t += d
	var k := fmod(_t / 5.0, 1.0)
	_ball.position = Vector2(lerpf(-200, size.x + 300, k), lerpf(size.y * 0.62, -30, k))
	_ball.rotation = -0.32


func _continue() -> void:
	if Game.load_game():
		get_parent().hub()
	else:
		_new()


func _new() -> void:
	if Game.has_save():
		var c := ConfirmPanel.new()
		c.text = "Vuoi ricominciare da capo? La partita salvata verrà cancellata."
		c.yes.connect(_ask_difficulty)
		add_child(c)
	else:
		_ask_difficulty()


func _ask_difficulty() -> void:
	var p := DifficultyPanel.new()
	p.chosen.connect(_start)
	add_child(p)


func _start() -> void:
	Game.new_game()
	Game.save_game()
	get_parent().story()


func back() -> void:
	get_tree().quit()
