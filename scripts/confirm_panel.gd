class_name ConfirmPanel
extends ColorRect

signal yes
signal no
var text := ""
var labels := ["Annulla", "Sì"]


func _ready() -> void:
	color = Color(0.02, 0.03, 0.1, 0.7)
	UI.full(self)
	var c := CenterContainer.new()
	add_child(UI.full(c))
	var p := PanelContainer.new()
	c.add_child(p)
	var v := UI.vbox(12)
	p.add_child(v)
	var l := UI.label(text, 24)
	l.custom_minimum_size.x = 360
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var h := UI.hbox(12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	h.add_child(UI.button(labels[0], func() -> void:
		no.emit()
		queue_free(), Vector2(130, 44), Color("5a648c")))
	h.add_child(UI.button(labels[1], func() -> void:
		yes.emit()
		queue_free(), Vector2(130, 44)))
