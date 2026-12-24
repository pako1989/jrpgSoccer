class_name SquadScreen
extends Control
## Schede dei giocatori e modulo.

var _sel := "leo"
var _tab := 0
var _swap := ""
var _body: Control


func _ready() -> void:
	add_child(UI.bg("bg/locker", 0.45))
	var sf := UI.safe(self)
	var m := UI.margin(12 + int(sf.x), 8, 12 + int(sf.y), 8)
	add_child(UI.full(m))
	var v := UI.vbox(6)
	m.add_child(v)
	var top := UI.hbox(8)
	v.add_child(top)
	top.add_child(UI.button("Indietro", back, Vector2(100, 38), Color("5a648c")))
	top.add_child(UI.button("Giocatori", _set_tab.bind(0), Vector2(120, 38), Color("3f6fc0")))
	top.add_child(UI.button("Modulo", _set_tab.bind(1), Vector2(120, 38), Color("3f6fc0")))
	_body = Control.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_body)
	_refresh.call_deferred()


func _set_tab(t: int) -> void:
	_tab = t
	_swap = ""
	_refresh()


func _refresh() -> void:
	for c in _body.get_children():
		c.queue_free()
	if _tab == 0:
		_players()
	else:
		_formation()


func _players() -> void:
	var h := UI.hbox(8)
	_body.add_child(UI.full(h))
	var sc := UI.scroll()
	sc.custom_minimum_size.x = 204
	h.add_child(sc)
	var list := UI.vbox(4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for id: String in Game.order + Game.bench():
		var p: Dictionary = DB.people[id]
		var b := UI.button("%d  %s  Lv %d" % [p["num"], p["short"], Game.roster[id]["lv"]] + ("  R" if not id in Game.order else ""), func() -> void:
			_sel = id
			_detail(h), Vector2(184, 38), UI.ORANGE if id == _sel else Color("3a4a8a"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.set_meta("id", id)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		list.add_child(b)
	_detail(h)


func _detail(h: Control) -> void:
	if h.has_node("Detail"):
		var o := h.get_node("Detail")
		h.remove_child(o)
		o.queue_free()
		for b: Button in h.get_child(0).get_child(0).get_children():
			UI.tint(b, UI.ORANGE if b.get_meta("id") == _sel else Color("3a4a8a"))
	var p: Dictionary = DB.people[_sel]
	var r: Dictionary = Game.roster[_sel]
	var st := Game.stats(_sel)
	var pc := PanelContainer.new()
	pc.name = "Detail"
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(pc)
	var hh := UI.hbox(10)
	pc.add_child(hh)
	var a := UI.vbox(2)
	hh.add_child(a)
	a.add_child(UI.pic(DB.portrait(_sel, "normal"), Vector2(112, 112)))
	a.add_child(UI.label(p["name"], 20, UI.GOLD))
	a.add_child(UI.label("%s\nLivello %d" % [DB.ROLE_NAMES[p["role"]], r["lv"]], 18))
	a.add_child(UI.bar(r["xp"], DB.xp_next(r["lv"]), Color("7ac0ff"), Vector2(112, 8)))
	a.add_child(UI.label("Esp. %d/%d" % [r["xp"], DB.xp_next(r["lv"])], 16))
	a.add_child(UI.label("Gol %d" % int(Game.goals.get(_sel, 0)), 16))
	var b := UI.vbox(1)
	b.custom_minimum_size.x = 128
	hh.add_child(b)
	for s in DB.STATS:
		var row := UI.hbox(4)
		var l := UI.label(DB.STAT_NAMES[s], 17)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var bonus := int(r["bonus"].get(s, 0))
		row.add_child(UI.label(str(st[s]), 18, UI.GREEN if bonus > 0 else Color.WHITE))
		b.add_child(row)
		b.add_child(UI.bar(st[s], 250 if s == "gri" else 75, UI.GOLD if s == "gri" else UI.ORANGE, Vector2(128, 5)))
	var sc := UI.scroll()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(sc)
	var c := UI.vbox(5)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(c)
	c.add_child(UI.label("Tecniche", 20, UI.GOLD))
	for t: String in r["techs"]:
		var d: Dictionary = DB.techs[t]
		c.add_child(UI.label("%s  (G %d)" % [d["name"], d["cost"]], 19, Color(d["color"]).lightened(0.3)))
		var ds := UI.label(d.get("desc", ""), 16)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.add_child(ds)
		if d.has("duo"):
			c.add_child(UI.label("Combinata con " + DB.people[d["duo"]]["short"], 16, UI.GOLD))
	for t: String in DB.techs:
		var w: Dictionary = DB.techs[t]["who"]
		if w.has(_sel) and not t in r["techs"]:
			c.add_child(UI.label("??? (Livello %d)" % w[_sel] if int(w[_sel]) > 0 else "??? (Storia)", 17, UI.GREY))


func _formation() -> void:
	var h := UI.hbox(10)
	_body.add_child(UI.full(h))
	var f := Control.new()
	f.custom_minimum_size = Vector2(430, 0)
	f.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(f)
	f.draw.connect(func() -> void:
		var grass := DB.art("bg_hd/pitch")
		if grass:  # un pezzo di prato senza righe
			f.draw_texture_rect_region(grass, Rect2(Vector2.ZERO, f.size), Rect2(645, 210, 525, 525 * f.size.y / f.size.x), Color(0.88, 0.88, 0.88))
		else:
			f.draw_rect(Rect2(Vector2.ZERO, f.size), Color("2f7f3c"))
		f.draw_rect(Rect2(Vector2.ZERO, f.size), Color(1, 1, 1, 0.7), false, 2)
		f.draw_line(Vector2(f.size.x - 14, 0), Vector2(f.size.x - 14, f.size.y), Color(1, 1, 1, 0.7), 2)
		f.draw_rect(Rect2(0, f.size.y * 0.22, 90, f.size.y * 0.56), Color(1, 1, 1, 0.7), false, 2))
	var pos: Array = DB.FORMATIONS[Game.formation]
	for i in 11:
		var id: String = Game.order[i]
		var b := _figure(id)
		f.add_child(b)
		var pl := func() -> void: b.position = Vector2(pos[i][0] / 0.5 * (f.size.x - 50) - 8, pos[i][1] * (f.size.y - 30) - 20).clamp(Vector2(2, 2), f.size - Vector2(54, 56))
		f.resized.connect(pl)
		pl.call_deferred()
	var v := UI.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var fg := GridContainer.new()
	fg.columns = 2
	v.add_child(fg)
	for k: String in DB.FORMATIONS:
		fg.add_child(UI.button(k, func() -> void:
			Game.formation = k
			_refresh(), Vector2(80, 38), UI.ORANGE if k == Game.formation else Color("3a4a8a")))
	var t := UI.label("Tocca due giocatori per scambiarli di posto." if _swap == "" else "Con chi scambi %s?" % DB.people[_swap]["short"], 18, UI.CREAM, 4)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if Game.bench().is_empty():
		return
	v.add_child(UI.label("Panchina", 20, UI.GOLD, 4))
	var sc := UI.scroll()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var bg := GridContainer.new()
	bg.columns = 2
	bg.add_theme_constant_override("h_separation", 24)
	bg.add_theme_constant_override("v_separation", 6)
	sc.add_child(bg)
	for id: String in Game.bench():
		var b := _figure(id)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		bg.add_child(b)


func _figure(id: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(52, 54)
	b.size = Vector2(52, 54)
	var ar := AtlasTexture.new()
	var hd := DB.art("field_hd/" + id)
	ar.atlas = hd if hd else DB.tex("field/" + id)
	ar.region = Rect2(0, hd.get_height() / 3.0, hd.get_width() / 8.0, hd.get_height() / 3.0) if hd else Rect2(0, 0, 40, 44)
	var pc := UI.pic(ar, Vector2(48, 52) if hd else Vector2(40, 44))
	pc.position = Vector2(2, -12) if hd else Vector2(6, -4)
	if hd:
		pc.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.add_child(pc)
	var l := UI.label(DB.people[id]["short"], 16, UI.GOLD if id == _swap else Color.WHITE, 5)
	l.position = Vector2(-10, 34)
	l.size.x = 72
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(l)
	b.pressed.connect(_tap.bind(id))
	return b


func _tap(id: String) -> void:
	Snd.play("click")
	if _swap == "":
		_swap = id
	elif (DB.people[id]["role"] == "GK") != (DB.people[_swap]["role"] == "GK"):
		_swap = id        # in porta va solo un portiere: ricomincia la scelta da qui
	else:
		var a := Game.order.find(_swap)
		var b := Game.order.find(id)
		if a >= 0:
			Game.order[a] = id
		if b >= 0:
			Game.order[b] = _swap
		_swap = ""
	_refresh()


func back() -> void:
	get_parent().hub()
