class_name DrillStage
extends Control
## Un minigioco con titolo, istruzioni e pulsante di partenza. Lo usano l'allenamento e le scene della storia.

signal done(points: int)       # -1 = saltato

var game: Drill
var can_skip := false
var _msg: Label
var _title := ""
var _started := false


func setup(kind: String, who: String, title: String, foes: Array = [], place := "") -> void:
	game = Drill.make(kind)
	game.who = who
	game.foes = foes
	if place != "":
		game.sky = place
	game.rng.randomize()
	_title = title


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.size = size
	add_child(UI.full(game))
	_msg = UI.label(_title, 32, UI.GOLD, 9)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.position = Vector2(0, 6)
	_msg.size.x = size.x
	add_child(_msg)
	game.said.connect(func(t: String, good: int) -> void:
		_msg.text = t
		_msg.add_theme_color_override("font_color", [Color("ff9a8a"), Color.WHITE, UI.GOLD][good]))
	game.done.connect(func(p: int) -> void:
		await get_tree().create_timer(0.7).timeout
		if is_inside_tree():
			done.emit(p))
	# prima le istruzioni, poi si parte
	var card := CenterContainer.new()
	card.name = "Card"
	card.z_index = 10              # sopra il pallone
	add_child(UI.full(card))
	var pc := PanelContainer.new()
	card.add_child(pc)
	var v := UI.vbox(10)
	pc.add_child(v)
	var l := UI.label(game.rules(), 22)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 380
	v.add_child(l)
	var h := UI.hbox(10)
	v.add_child(h)
	var go := UI.button("VIA!", func() -> void:
		_started = true
		card.queue_free()
		game.start(), Vector2(200, 48))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(go)
	if can_skip:
		h.add_child(UI.button("Salta", leave, Vector2(110, 48), Color("5a648c")))


## Lascia perdere, solo prima di cominciare.
func leave() -> void:
	if can_skip and not _started:
		_started = true
		done.emit(-1)
