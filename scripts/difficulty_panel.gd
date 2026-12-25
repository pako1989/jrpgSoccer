class_name DifficultyPanel
extends ColorRect
## Scelta della difficolta' all'inizio di una nuova partita.

signal chosen
var slot := 0        # dove si comincia


func _ready() -> void:
	color = Color(0.02, 0.03, 0.1, 0.8)
	UI.full(self)
	var c := CenterContainer.new()
	add_child(UI.full(c))
	var p := PanelContainer.new()
	c.add_child(p)
	var v := UI.vbox(6)
	p.add_child(v)
	v.add_child(UI.label("Scegli la difficoltà", 30, UI.GOLD))
	for i in MatchSetup.DIFF_NAMES.size():
		v.add_child(UI.button(MatchSetup.DIFF_NAMES[i], func() -> void:
			Game.use_slot(slot)
			Game.options["difficulty"] = i
			Game.save_options()
			chosen.emit()
			queue_free(), Vector2(440, 42), [Color("35a86a"), UI.ORANGE, Color("a83a3a")][i]))
		v.add_child(UI.label(MatchSetup.DIFF_DESC[i], 18))
	v.add_child(UI.label("Puoi cambiarla quando vuoi nelle Opzioni.", 18, UI.GREY))
	v.add_child(UI.button("Indietro", queue_free, Vector2(160, 34), Color("5a648c")))
