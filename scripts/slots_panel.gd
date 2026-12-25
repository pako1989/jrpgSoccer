class_name SlotsPanel
extends ColorRect
## Le tre partite salvate: si riprendono, si cancellano, se ne comincia una nuova.

signal play(slot: int)
signal fresh(slot: int)       # il posto era vuoto: si comincia da capo

var _row: HBoxContainer


func _ready() -> void:
	color = Color(0.02, 0.03, 0.1, 0.85)
	UI.full(self)
	var sf := UI.safe(self)
	var m := UI.margin(14 + int(sf.x), 10, 14 + int(sf.y), 12)
	add_child(UI.full(m))
	var v := UI.vbox(8)
	m.add_child(v)
	var top := UI.hbox(8)
	v.add_child(top)
	var l := UI.label("Partite salvate", 30, UI.GOLD, 6)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	top.add_child(UI.button("Chiudi", back, Vector2(130, 38), Color("5a648c")))
	_row = UI.hbox(8)
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_row)
	_fill()


func _fill() -> void:
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	for i in Game.SLOTS:
		_row.add_child(_card(i, Game.summary(i)))


func _card(i: int, d: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = 1.0
	var v := UI.vbox(4)
	p.add_child(v)
	v.add_child(UI.label("Partita %d" % (i + 1), 24, UI.GOLD))
	if d.is_empty():
		v.add_child(_text("Posto libero", 20, UI.GREY))
		v.add_child(_gap())
		v.add_child(UI.button("Comincia", func() -> void: fresh.emit(i), Vector2(120, 46)))
		return p
	if d.has("broken"):
		v.add_child(_text("Non riesco a leggere questo salvataggio.", 20, UI.GREY))
		v.add_child(_gap())
	else:
		v.add_child(_text(d["title"], 22))
		v.add_child(UI.label(d["where"], 18, Color("7fc4ff")))
		v.add_child(UI.label("Livello medio %.1f" % d["level"], 18))
		v.add_child(UI.label("Vittorie %d" % d["wins"], 18))
		v.add_child(UI.label(d["when"], 18, UI.GREY))
		v.add_child(_gap())
		v.add_child(UI.button("Gioca", func() -> void: play.emit(i), Vector2(120, 46)))
	v.add_child(UI.button("Cancella", _delete.bind(i), Vector2(120, 36), Color("a83a3a")))
	return p


func _text(t: String, size: int, col := UI.CREAM) -> Label:
	var l := UI.label(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _gap() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


func _delete(i: int) -> void:
	var c := ConfirmPanel.new()
	c.text = "Cancellare la partita %d? Non si può recuperare." % (i + 1)
	c.yes.connect(func() -> void:
		Game.erase(i)
		_fill())
	add_child(c)


func back() -> void:
	queue_free()
