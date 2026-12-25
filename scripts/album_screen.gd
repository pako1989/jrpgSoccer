class_name AlbumScreen
extends Control
## Album dei ricordi: le scene gia' vissute da rivedere, i trofei e i primati della squadra.

const TROPHIES := [["Coppa dei Due Mari", "ch>=5", "ffd84a"], ["Torneo delle Stelle", "fine", "9ad8ff"], ["Mondiale giovanile", "fine2", "ffb04a"], ["Una notte con la cometa", "sogno", "e0cc9e"]]

static var _tab := 0
static var _team := 0         # squadra aperta nelle carte
static var _at := 0            # dove si era arrivati a scorrere
var _body: Control
var _sc: ScrollContainer
var _zoom: Control             # carta aperta da vicino


func _ready() -> void:
	Snd.music("town")
	add_child(UI.bg("bg/town_sunset", 0.45))
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full(_body))
	_refresh()


func _set_tab(t: int) -> void:
	_tab = t
	_at = 0
	_refresh()


func _refresh() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var sf := UI.safe(self)
	var m := UI.margin(12 + int(sf.x), 8, 12 + int(sf.y), 8)
	_body.add_child(UI.full(m))
	var v := UI.vbox(6)
	m.add_child(v)
	var top := UI.hbox(8)
	v.add_child(top)
	top.add_child(UI.button("Indietro", back, Vector2(100, 38), Color("5a648c")))
	var names := ["Ricordi", "Primati", "Carte", "Traguardi" if Awards.waiting() == 0 else "Traguardi (%d)" % Awards.waiting()]
	for i in names.size():
		top.add_child(UI.button(names[i], _set_tab.bind(i), Vector2(112 if i < 3 else 140, 38), UI.ORANGE if i == _tab else Color("3f6fc0")))
	_sc = UI.scroll()
	_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_sc)
	var l := UI.vbox(5)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(l)
	if _tab == 0:
		_memories(l)
	elif _tab == 1:
		_records(l)
	elif _tab == 2:
		_cards(l)
	else:
		_awards(l)
	_scroll.call_deferred()


func _scroll() -> void:
	await get_tree().process_frame
	if is_instance_valid(_sc):
		_sc.scroll_vertical = _at


## Le scene di un capitolo gia' giocato: prima della partita e dopo.
static func before(c: int) -> Array:
	var ch: Dictionary = DB.chapters[c]
	var out: Array = []
	for st: Dictionary in ch["steps"]:
		out += st["lines"]
	return out + ch["pre"]


func _memories(l: Control) -> void:
	for c in DB.chapters.size():
		var ch: Dictionary = DB.chapters[c]
		if c >= Game.chapter and Game.season == 1:
			_row(l, "", "Capitolo %d: ???" % (c + 1), [])
			continue
		var t: Dictionary = DB.teams[ch["opponent"]]
		_row(l, t.get("star", t["players"][9]["id"]), "%d. %s" % [c + 1, ch["title"]],
			[["Storia", before(c), ch["title"]], ["Finale", ch["outro"], ""]])
	if Game.flags.has("sogno"):
		_row(l, "old10", "Una notte con la cometa", [["Storia", DB.dream["pre"], ""], ["Finale", DB.dream["win"], ""]])


func _row(l: Control, who: String, title: String, scenes: Array) -> void:
	var h := _line(l)
	if who != "":
		h.add_child(UI.pic(DB.portrait(who), Vector2(42, 42)))
	var t := UI.label(title, 21, UI.CREAM if who != "" else UI.GREY)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	h.add_child(t)
	for s: Array in scenes:
		h.add_child(UI.button(s[0], _watch.bind(s[1], s[2]), Vector2(92, 40), Color("8a5bd0")))
		h.get_child(-1).mouse_filter = Control.MOUSE_FILTER_PASS


func _line(l: Control) -> HBoxContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(Color("16224fe0"), Color.TRANSPARENT, 0, 4, 10))
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_child(box)
	var h := UI.hbox(8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(h)
	return h


func _watch(lines: Array, title: String) -> void:
	_at = _sc.scroll_vertical
	get_parent().remember(lines, title)


func _records(l: Control) -> void:
	var tr := _line(l)
	for x: Array in TROPHIES:
		if Game.cond(x[1]) or Game.season > 1 and x[1] != "sogno":
			tr.add_child(_trophy(x[0], Color(x[2])))
	if Game.stars > 0:
		tr.add_child(_trophy("Coppa della Cometa, stella %d" % Game.stars, Color("c8a0ff")))
	if tr.get_child_count() == 0:
		tr.add_child(UI.label("La bacheca è ancora vuota. Il preside l'ha spolverata lo stesso.", 20))
	var total := 0
	for id: String in Game.goals:
		total += int(Game.goals[id])
	var top: Array = Game.goals.keys().filter(func(id: String) -> bool: return Game.roster.has(id) and int(Game.goals[id]) > 0)
	top.sort_custom(func(a: String, b: String) -> bool: return int(Game.goals[a]) > int(Game.goals[b]))
	var best := ["", "", 0]        # tecnica piu' usata
	var masters := 0
	for id: String in Game.roster:
		for t: String in Game.roster[id]["uses"]:
			var n := int(Game.roster[id]["uses"][t])
			masters += int(t in Game.roster[id]["techs"] and Game.grade(id, t) == 3)
			if n > best[2]:
				best = [id, t, n]
	if Game.season > 1:
		_fact(l, "Stagione", str(Game.season))
	_fact(l, "Partite", "%d vinte, %d perse" % [Game.wins, Game.losses])
	_fact(l, "Gol segnati", str(total))
	if best[2] > 0:
		_fact(l, "Tecnica preferita", "%s di %s (%d volte)" % [DB.techs[best[1]]["name"], DB.people[best[0]]["short"], best[2]])
	_fact(l, "Tecniche al grado massimo", str(masters))
	_fact(l, "Figurine", "%d di %d" % [Game.num("figurine"), DB.world["figurine"].size()])
	_fact(l, "Incarichi finiti", "%d di %d" % [DB.world["quests"].filter(func(q: Dictionary) -> bool: return Game.cond(q["done"])).size(), DB.world["quests"].size()])
	for i in mini(5, top.size()):
		var h := _line(l)
		h.add_child(UI.label("%d." % (i + 1), 22, UI.GOLD))
		h.add_child(UI.pic(DB.portrait(top[i], "happy"), Vector2(40, 40)))
		var n := UI.label(DB.people[top[i]]["name"], 20)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		h.add_child(UI.label("%d gol" % int(Game.goals[top[i]]), 20, UI.GOLD))


func _fact(l: Control, what: String, value: String) -> void:
	var h := _line(l)
	var a := UI.label(what, 20, UI.CREAM)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(UI.label(value, 20, UI.GOLD))


func _trophy(text: String, col: Color) -> Control:
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c := Control.new()
	c.custom_minimum_size = Vector2(80, 58)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var o := Vector2(c.size.x / 2, 4)
		c.draw_arc(o + Vector2(-18, 12), 9, 0, TAU, 20, col.darkened(0.25), 4, true)
		c.draw_arc(o + Vector2(18, 12), 9, 0, TAU, 20, col.darkened(0.25), 4, true)
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-19, 0), o + Vector2(19, 0), o + Vector2(15, 20), o + Vector2(5, 31), o + Vector2(-5, 31), o + Vector2(-15, 20)]), col)
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-14, 3), o + Vector2(-8, 3), o + Vector2(-5, 22), o + Vector2(-10, 17)]), col.lightened(0.55))
		c.draw_rect(Rect2(o + Vector2(-3, 30), Vector2(6, 10)), col.darkened(0.2))
		c.draw_rect(Rect2(o + Vector2(-14, 40), Vector2(28, 8)), col.darkened(0.45)))
	v.add_child(c)
	var t := UI.label(text, 16, Color.WHITE, 3)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	return v


func back() -> void:
	if is_instance_valid(_zoom):
		_zoom.queue_free()
		_zoom = null
		return
	get_parent().to_map()


# ---------------------------------------------------------------- traguardi

## Prima quelli con un premio da ritirare, poi i piu' vicini.
func _awards(l: Control) -> void:
	var list: Array = Awards.LIST.duplicate()
	var near := func(a: Array) -> float:
		var got := Awards.reached(a)
		if got > Awards.taken(a[0]):
			return 2.0
		return -1.0 if got == 3 else minf(1.0, Awards.value(a[0]) / float(a[3][got]))
	list.sort_custom(func(a: Array, b: Array) -> bool: return near.call(a) > near.call(b))
	for a: Array in list:
		var got := Awards.reached(a)
		var pay := got > Awards.taken(a[0])
		var step := mini(Awards.taken(a[0]) if pay else got, 2)
		var h := _line(l)
		h.add_child(_medal(got))
		var v := UI.vbox(-2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(v)
		v.add_child(UI.label(a[1], 20, UI.GOLD if got == 3 else UI.CREAM))
		v.add_child(UI.label(a[2] % a[3][step], 17, UI.GREY.lightened(0.3)))
		if pay:
			var b := UI.button("Ritira", _claim.bind(a), Vector2(110, 40), Color("35a86a"))
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			h.add_child(b)
		elif got == 3:
			h.add_child(UI.label("Completo", 19, UI.GREEN))
		else:
			var r := UI.vbox(2)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.alignment = BoxContainer.ALIGNMENT_CENTER
			h.add_child(r)
			var n := UI.label("%d / %d" % [Awards.value(a[0]), a[3][got]], 18)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			r.add_child(n)
			r.add_child(UI.bar(Awards.value(a[0]), a[3][got], Awards.METAL[got], Vector2(120, 8)))
			var c := UI.label("+%d" % Awards.COINS[got], 18, UI.GOLD)
			c.custom_minimum_size.x = 48
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			h.add_child(c)


func _claim(a: Array) -> void:
	_at = _sc.scroll_vertical
	var c := Awards.claim(a)
	Game.save_game()
	Snd.play("levelup")
	_refresh()
	var l := UI.label("+%d monete" % c, 40, UI.GOLD, 10)
	add_child(l)
	l.reset_size()
	l.position = (size - l.size) / 2
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 50, 0.9).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.5)
	t.tween_callback(l.queue_free)


## Tre medaglie in fila: quelle vinte sono accese.
func _medal(n: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(66, 34)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		for i in 3:
			var o := Vector2(12 + i * 21, 19)
			var col: Color = Awards.METAL[i] if i < n else Color("33406a")
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(-6, -18), o + Vector2(6, -18), o + Vector2(3, -6), o + Vector2(-3, -6)]), Color("c0403a") if i < n else Color("2a3560"))
			c.draw_circle(o, 9.5, col.darkened(0.35))
			c.draw_circle(o, 7.5, col))
	return c


# ---------------------------------------------------------------- carte

func _turn(d: int) -> void:
	_team = posmod(_team + d, Cards.teams().size())
	_at = 0
	Snd.play("click")
	_refresh()


## Una squadra alla volta: undici carte, quelle che mancano sono sagome.
func _cards(l: Control) -> void:
	var team: String = Cards.teams()[_team]
	var ids := Cards.ids(team)
	var n := Cards.have(team)
	var total := 0
	for t: String in Cards.teams():
		total += Cards.have(t)
	var h := _line(l)
	h.add_child(UI.button("<", _turn.bind(-1), Vector2(52, 40), Color("8a5bd0")))
	var t := UI.label("%s  %d/11" % [DB.teams[team]["name"], n] if n > 0 else "Squadra misteriosa", 21, UI.GOLD if n == 11 else UI.CREAM)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.clip_text = true
	h.add_child(t)
	h.add_child(UI.label("Tutte: %d/%d" % [total, Cards.teams().size() * 11], 18, UI.GREY.lightened(0.3)))
	h.add_child(UI.button(">", _turn.bind(1), Vector2(52, 40), Color("8a5bd0")))
	var g := HFlowContainer.new()
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	g.alignment = FlowContainer.ALIGNMENT_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_child(g)
	for id: String in ids:
		var c := Cards.make(id, 94, Game.cards.has(id))
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		if Game.cards.has(id):
			var b := Button.new()          # tutta la carta si tocca
			b.flat = true
			b.focus_mode = Control.FOCUS_NONE
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.pressed.connect(_detail.bind(id))
			for st in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
			c.add_child(b)
		g.add_child(c)
	if n < 11:
		var tip := UI.label("Batti questa squadra, anche in amichevole, per trovare le carte che mancano." if n > 0 else "Le carte arrivano dopo la prima partita contro di loro.", 18, UI.GREY.lightened(0.3))
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_child(tip)


## La carta da vicino, con le statistiche al livello della squadra.
func _detail(id: String) -> void:
	Snd.play("click")
	var p: Dictionary = DB.people[id]
	var team: Dictionary = DB.teams[p["team"]]
	var lv := int(team["level"])
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.85)
	add_child(UI.full(dim))
	_zoom = dim
	var cc := CenterContainer.new()
	dim.add_child(UI.full(cc))
	var h := UI.hbox(14)
	cc.add_child(h)
	var big := Cards.make(id, 220)
	big.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(big)
	var pc := PanelContainer.new()
	pc.custom_minimum_size.x = 320
	h.add_child(pc)
	var v := UI.vbox(2)
	pc.add_child(v)
	v.add_child(UI.label(p["name"], 24, UI.GOLD))
	v.add_child(UI.label("%s, livello %d" % [DB.ROLE_NAMES[p["role"]], lv], 18, Color("7ac0ff")))
	var st := DB.stats_at(id, lv)
	var top := 1
	for s: String in st:
		if s != "gri":
			top = maxi(top, st[s])
	for s: String in DB.STATS:
		if s == "gri" or (s == "par") != (p["role"] == "GK") and (s == "par" or s in ["dri", "tir"]):
			continue
		var r := UI.hbox(8)
		var a := UI.label(DB.STAT_NAMES[s], 17)
		a.custom_minimum_size.x = 100
		r.add_child(a)
		var b := UI.bar(st[s], top, UI.GOLD if st[s] == top else Color("7ac0ff"), Vector2(130, 9))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(b)
		r.add_child(UI.label(str(st[s]), 17))
		v.add_child(r)
	var te: Array = DB.techs_at(id, lv).map(func(t: String) -> String: return DB.techs[t]["name"])
	if not te.is_empty():
		var tl := UI.label(", ".join(te), 18, UI.GREEN)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(tl)
	v.add_child(UI.button("Chiudi", back, Vector2(140, 40), Color("5a648c")))
