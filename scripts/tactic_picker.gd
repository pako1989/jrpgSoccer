class_name TacticPicker
extends VBoxContainer
## Elenco delle tattiche, con quella in uso evidenziata.

signal picked(id: String)


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var ttl := UI.label("Tattica", 28, UI.GOLD)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(ttl)
	var g := GridContainer.new()
	g.columns = 2
	add_child(g)
	for id: String in DB.tactics:
		var t: Dictionary = DB.tactics[id]
		var b := UI.button("", func() -> void: picked.emit(id), Vector2(286, 80), UI.ORANGE if id == Game.tactic else Color("3a4a8a"))
		var v := UI.vbox(0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(UI.full(v))
		v.offset_left = 10
		v.offset_right = -10
		v.offset_top = 4
		v.add_child(UI.label(t["name"], 20, Color.WHITE, 4))
		var l := UI.label(t["tip"], 15, UI.CREAM, 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
		g.add_child(b)
