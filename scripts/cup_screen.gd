class_name CupScreen
extends Control
## Coppa della Cometa: tabellone, scelta dell'aiuto e premio.

var news := ""                # esito dell'ultima partita: "", "avanti", "coppa", "fuori"
var won_star := 0
var won_coins := 0
var _star := 0                # stella scelta per una coppa nuova
var _body: Control
var _sure := false


func _ready() -> void:
	Snd.music("hub")
	add_child(UI.bg("bg/stadium_night", 0.35))
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full(_body))
	_star = Game.stars + 1
	_refresh()


func _refresh() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var sf := UI.safe(self)
	var m := UI.margin(12 + int(sf.x), 8, 12 + int(sf.y), 8)
	_body.add_child(UI.full(m))
	var v := UI.vbox(8)
	m.add_child(v)
	var top := UI.hbox(10)
	v.add_child(top)
	top.add_child(UI.button("Indietro", back, Vector2(100, 38), Color("5a648c")))
	var t := UI.label("Coppa della Cometa", 28, UI.GOLD, 6)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	if Cup.active():
		top.add_child(UI.label("Stella %d" % Game.cup["star"], 24, Color.WHITE, 6))
	elif Game.stars > 0:
		top.add_child(UI.label("Record: stella %d" % Game.stars, 24, Color.WHITE, 6))
	if not Cup.active():
		_new(v)
	elif not Game.cup["offer"].is_empty():
		_offer(v)
	else:
		_board(v)


func _text(v: VBoxContainer, s: String, size := 21, col := UI.CREAM) -> void:
	var p := PanelContainer.new()
	v.add_child(p)
	var l := UI.label(s, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)


## Nessuna coppa in corso: l'esito di quella finita e la stella da cui ripartire.
func _new(v: VBoxContainer) -> void:
	if news == "coppa":
		_text(v, "Coppa vinta! Stella %d conquistata: %d monete e 2 allenamenti." % [won_star, won_coins], 22, UI.GOLD)
	elif news == "fuori":
		_text(v, "Eliminati. Monete ed esperienza restano: si riparte dai quarti.")
	_text(v, "Tre partite a eliminazione contro squadre che hai già battuto, allenate per metterti in difficoltà. Dopo ogni vittoria scegli un aiuto che vale fino alla finale.")
	var h := UI.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var less := UI.button("-", func() -> void:
		_star -= 1
		_refresh(), Vector2(56, 48), Color("3f6fc0"))
	less.disabled = _star <= 1
	h.add_child(less)
	var l := UI.label("Stella %d" % _star, 30, Color.WHITE, 6)
	l.custom_minimum_size.x = 150
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(l)
	var more := UI.button("+", func() -> void:
		_star += 1
		_refresh(), Vector2(56, 48), Color("3f6fc0"))
	more.disabled = _star > Game.stars
	h.add_child(more)
	var pz := UI.label("Premio: %d monete. Ogni stella vinta ne apre una più difficile." % Cup.prize(_star), 20, UI.GOLD, 5)
	pz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pz)
	var go := UI.button("COMINCIA LA COPPA", func() -> void:
		var r := RandomNumberGenerator.new()
		Cup.start(_star, r)
		Game.save_game()
		news = ""
		_refresh(), Vector2(316, 50))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(go)


func _offer(v: VBoxContainer) -> void:
	_text(v, "Passate il turno! Scegli un aiuto: vale fino alla finale.", 22, UI.GOLD)
	var h := UI.hbox(10)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	for k: String in Game.cup["offer"]:
		var d: Dictionary = Cup.PERKS[k]
		var b := UI.button("", func() -> void:
			Snd.play("good")
			Cup.take(k)
			Game.save_game()
			_refresh(), Vector2(150, 120), Color(d["col"]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
		var w := UI.vbox(8)
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(UI.full(w))
		w.offset_left = 8
		w.offset_right = -8
		for x: Array in [[d["name"], 26, Color.WHITE], [d["desc"], 20, UI.CREAM]]:
			var l := UI.label(x[0], x[1], x[2], 5)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			w.add_child(l)


func _board(v: VBoxContainer) -> void:
	var h := UI.hbox(10)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var now := int(Game.cup["round"])
	for i in 3:
		var id: String = Game.cup["teams"][i]
		var t: Dictionary = DB.teams[id]
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UI.box(Color(t["shirt"]).darkened(0.62), UI.GOLD if i == now else Color("5a648c"), 3 if i == now else 1, 6, 8))
		h.add_child(p)
		var w := UI.vbox(2)
		p.add_child(w)
		var show := i <= now          # le squadre dei turni dopo restano una sorpresa
		for x: Array in [[Cup.ROUNDS[i] + (": vinta" if i < now else ""), 20, UI.GREEN if i < now else UI.GOLD]]:
			var l := UI.label(x[0], x[1], x[2], 4)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			w.add_child(l)
		if show:
			var pic := UI.pic(DB.portrait(star_of(id), "determined"), Vector2(96, 96))
			pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			w.add_child(pic)
		else:
			var q := UI.label("?", 72, Color("8a93b8"), 6)
			q.custom_minimum_size.y = 96
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			w.add_child(q)
		var n := UI.label("%s\nLiv. %d%s" % [t["short"] if show else "Da scoprire", Cup.level(i), "  " + DB.styles[id]["name"] if show else ""], 18)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.add_child(n)
	var names: Array = Game.cup["perks"].map(func(k: String) -> String: return Cup.PERKS[k]["name"])
	var pl := UI.label("Aiuti: " + (", ".join(names) if not names.is_empty() else "nessuno, per ora"), 19, UI.CREAM, 5)
	v.add_child(pl)
	var f := UI.hbox(10)
	v.add_child(f)
	var go := UI.button("GIOCA: %s" % Cup.ROUNDS[now].to_upper(), func() -> void: get_parent().play_cup(), Vector2(250, 48))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_child(go)
	f.add_child(UI.button("Squadra", _squad, Vector2(120, 48), Color("3f6fc0")))
	f.add_child(UI.button("Sicuro?" if _sure else "Ritirati", func() -> void:
		if _sure:
			Game.cup = {}
			Game.save_game()
		_sure = not _sure
		_refresh(), Vector2(110, 48), Color("a83a3a") if _sure else Color("5a648c")))


static func star_of(team: String) -> String:
	var t: Dictionary = DB.teams[team]
	if t.get("star", "") != "":
		return t["star"]
	for p: Dictionary in t["players"]:
		if not DB.techs_at(p["id"], int(t["level"])).is_empty():
			return p["id"]
	return t["players"][9]["id"]


func _squad() -> void:
	var s := SquadScreen.new()
	s.to_cup = true
	get_parent().show_screen(s)


func back() -> void:
	get_parent().hub()
