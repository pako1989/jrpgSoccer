class_name OptionsPanel
extends ColorRect


func _ready() -> void:
	color = Color(0.02, 0.03, 0.1, 0.75)
	UI.full(self)
	var c := CenterContainer.new()
	add_child(UI.full(c))
	var p := PanelContainer.new()
	c.add_child(p)
	var v := UI.vbox(5)
	p.add_child(v)
	var close := UI.button("Chiudi", func() -> void:
		Game.save_options()
		queue_free(), Vector2(180, 38))
	var top := _row("Opzioni", UI.button("Guida", func() -> void: get_parent().add_child(GuidePanel.new()), Vector2(120, 38), Color("8a5bd0")))
	top.add_child(close)
	v.add_child(top)
	var vol := UI.hbox(10)
	for k: Array in [["music", "Musica"], ["sfx", "Effetti"]]:
		vol.add_child(_row(k[1], _volume(k[0])))
		vol.get_child(-1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(vol)
	v.add_child(_row("Difficoltà (dalla prossima partita)", _cycle("difficulty", MatchSetup.DIFF_NAMES)))
	v.add_child(_row("Durata partita", _cycle("half", ["Breve", "Normale", "Lunga"])))
	v.add_child(_row("Duelli lontani dalle porte", _toggle("run_duels", "Di corsa", "Con i comandi")))
	v.add_child(_row("Tiri e parate con il tocco a tempo", _toggle("timing", "Sì", "No")))
	v.add_child(_row("Scene d'azione", _toggle("fast", "Rapide", "Complete")))
	var h := UI.hbox(8)
	for k: Array in [["vibrate", "Vibrazione"], ["flash", "Lampi"], ["shake", "Scosse"], ["radio", "Radio"], ["talk", "Battute"]]:
		h.add_child(_toggle(k[0], k[1] + ": sì", k[1] + ": no", 104))
	v.add_child(h)


func _row(t: String, c: Control) -> Control:
	var h := UI.hbox(10)
	var l := UI.label(t, 22)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(c)
	return h


func _volume(k: String) -> Control:
	var h := UI.hbox(8)
	var bar := UI.bar(Game.options[k], 1.0, UI.GOLD, Vector2(76, 12))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ch := func(d: float) -> void:
		Game.options[k] = clampf(snappedf(Game.options[k] + d, 0.1), 0.0, 1.0)
		bar.value = Game.options[k]
		Snd.apply()
	h.add_child(UI.button("-", ch.bind(-0.1), Vector2(44, 38)))
	h.add_child(bar)
	h.add_child(UI.button("+", ch.bind(0.1), Vector2(44, 38)))
	return h


func _cycle(k: String, names: Array) -> Button:
	var b := UI.button(names[Game.options[k]], func() -> void: pass, Vector2(180, 38), Color("3f6fc0"))
	b.pressed.connect(func() -> void:
		Game.options[k] = (int(Game.options[k]) + 1) % names.size()
		b.text = names[Game.options[k]])
	return b


func _toggle(k: String, on: String, off: String, w := 180) -> Button:
	var b := UI.button(on if Game.options[k] else off, func() -> void: pass, Vector2(w, 38), Color("3f6fc0"))
	b.pressed.connect(func() -> void:
		Game.options[k] = not Game.options[k]
		b.text = on if Game.options[k] else off)
	return b
