class_name GuidePanel
extends ColorRect
## Guida del gioco, da aprire sopra qualunque schermata. Testi in data/guide.json.

signal closed

static var _at := 0            # si riapre dove la si era lasciata
var _list: VBoxContainer
var _text: VBoxContainer
var _sc: ScrollContainer


func _ready() -> void:
	color = Color(0.02, 0.03, 0.1, 0.85)
	z_index = 20
	UI.full(self)
	var sf := UI.safe(self)
	var m := UI.margin(14 + int(sf.x), 10, 14 + int(sf.y), 10)
	add_child(UI.full(m))
	var v := UI.vbox(6)
	m.add_child(v)
	var top := UI.hbox(8)
	v.add_child(top)
	var l := UI.label("Guida", 30, UI.GOLD, 6)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	top.add_child(UI.button("Chiudi", back, Vector2(130, 38), Color("5a648c")))
	var h := UI.hbox(8)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var ls := UI.scroll()
	ls.custom_minimum_size.x = 158
	h.add_child(ls)
	_list = UI.vbox(4)
	ls.add_child(_list)
	for i in DB.guide.size():
		var b := UI.button(DB.guide[i]["t"], open.bind(i), Vector2(142, 38))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		_list.add_child(b)
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(pc)
	_sc = UI.scroll()
	pc.add_child(_sc)
	_text = UI.vbox(9)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_text)
	open(_at)


func open(i: int) -> void:
	_at = i
	for k in _list.get_child_count():
		UI.tint(_list.get_child(k), UI.ORANGE if k == i else Color("3a4a8a"))
	for c in _text.get_children():
		_text.remove_child(c)
		c.queue_free()
	_text.add_child(UI.label(DB.guide[i]["t"], 26, UI.GOLD))
	for x: String in DB.guide[i]["x"]:
		var l := UI.label(x, 21)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_text.add_child(l)
	_sc.scroll_vertical = 0


func back() -> void:
	closed.emit()
	queue_free()
