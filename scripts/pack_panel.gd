class_name PackPanel
extends ColorRect
## Apertura della bustina: le carte si girano una alla volta.

signal closed

var pack: Dictionary = {}
var _cards: Array = []
var _open := 0
var _t := 0.0
var _btn: Button


func _ready() -> void:
	color = Color(0.02, 0.03, 0.1, 0.88)
	UI.full(self)
	var m := UI.margin(12, 14, 12, 14)
	add_child(UI.full(m))
	var v := UI.vbox(10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_child(v)
	v.add_child(_center("Bustina di carte" if pack["cards"].size() > 1 else "Una carta", 34, UI.GOLD))
	var h := UI.hbox(14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	for c: Dictionary in pack["cards"]:
		var b := UI.vbox(4)
		var k := Cards.make(c["id"], 124)
		k.resized.connect(func() -> void: k.pivot_offset = k.size / 2)
		k.scale.x = 0.0
		b.add_child(k)
		var l := _center("NUOVA!" if c["new"] else "Doppione, +%d" % Cards.DOUBLE, 19, UI.GREEN if c["new"] else UI.GREY)
		l.modulate.a = 0.0
		b.add_child(l)
		h.add_child(b)
		_cards.append([k, l, c])
	var note := "Le trovi nell'album, dal Diario."
	if not pack["full"].is_empty():
		note = "Squadra completa: %s! +%d monete" % [DB.teams[pack["full"][0]]["name"], Cards.FULL]
	v.add_child(_center(note, 20, UI.GOLD if not pack["full"].is_empty() else UI.CREAM))
	_btn = UI.button("Avanti", back, Vector2(170, 46))
	_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_btn)


func _center(t: String, s: int, c: Color) -> Label:
	var l := UI.label(t, s, c, 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _process(d: float) -> void:
	_t += d
	while _open < _cards.size() and _t > 0.25 + _open * 0.4:
		_flip(_cards[_open])
		_open += 1


func _flip(c: Array) -> void:
	Snd.play("perfect" if c[2]["new"] and Cards.gold(c[2]["id"]) else "pass")
	var t := create_tween().set_parallel()
	t.tween_property(c[0], "scale:x", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c[1], "modulate:a", 1.0, 0.2).set_delay(0.15)


## Il primo tocco gira tutte le carte, il secondo va avanti.
func back() -> void:
	if _open < _cards.size():
		_t = 99.0
		return
	closed.emit()
	queue_free()
