class_name DailyPanel
extends ColorRect
## Finestra della sfida del giorno.

signal play


func _ready() -> void:
	color = Color(0.02, 0.03, 0.1, 0.8)
	UI.full(self)
	var c := CenterContainer.new()
	add_child(UI.full(c))
	var p := PanelContainer.new()
	c.add_child(p)
	var v := UI.vbox(8)
	v.custom_minimum_size.x = 470
	p.add_child(v)
	var r: Dictionary = Daily.RULES[Daily.rule()]
	var t: Dictionary = DB.teams[Daily.rival()]
	v.add_child(UI.label("Sfida del giorno", 30, UI.GOLD, 5))
	var h := UI.hbox(12)
	v.add_child(h)
	h.add_child(UI.pic(DB.portrait(t.get("star", t["players"][9]["id"]), "determined"), Vector2(120, 120)))
	var s := UI.vbox(3)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(s)
	s.add_child(UI.label(r["name"], 26, UI.ORANGE, 4))
	var d := UI.label(r["desc"], 20)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.add_child(d)
	s.add_child(UI.label("%s, livello %d" % [t["name"], Daily.level()], 18, Color("7ac0ff")))
	var n := Daily.streak()
	var info := "Vinta! Domani ce n'è un'altra." if Daily.done() else "Premio: %d monete e una bustina di carte" % Daily.prize()
	if n > 0:
		info += "\n%s" % (("Prima vittoria: domani il premio cresce" if Daily.done() else "Hai vinto anche ieri") if n == 1 else "%d giorni di fila" % n)
	v.add_child(UI.label(info, 20, UI.GREEN if Daily.done() else UI.CREAM))
	var b := UI.hbox(10)
	v.add_child(b)
	b.add_child(UI.button("Indietro", queue_free, Vector2(150, 46), Color("5a648c")))
	var go := UI.button("GIOCA", play.emit, Vector2(310, 46))
	go.disabled = Daily.done()
	b.add_child(go)
