class_name InviteScreen
extends Control
## Gelato con un compagno: dopo ogni vittoria se ne invita uno, e l'intesa cresce di un cuore.

var _sel := ""
var _body: Control


func _ready() -> void:
	Snd.music("town")
	add_child(UI.bg("bg/island_day" if Game.away() else "bg/town_day", 0.3))
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full(_body))
	_refresh()


static func mates() -> Array:
	return Game.roster.keys().filter(func(id: String) -> bool: return id != "leo")


func _refresh() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var sf := UI.safe(self)
	var m := UI.margin(12 + int(sf.x), 8, 12 + int(sf.y), 8)
	_body.add_child(UI.full(m))
	var v := UI.vbox(6)
	m.add_child(v)
	var top := UI.hbox(10)
	v.add_child(top)
	top.add_child(UI.button("Indietro", back, Vector2(100, 38), Color("5a648c")))
	var ttl := UI.label("Chi inviti per un gelato?", 26, Color.WHITE, 6)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(ttl)
	top.add_child(UI.label("%d monete" % Game.coins, 22, UI.GOLD, 6))
	var h := UI.hbox(10)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var sc := UI.scroll()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sc)
	var g := GridContainer.new()
	g.columns = 4
	sc.add_child(g)
	for id: String in mates():
		var b := UI.button("", func() -> void:
			_sel = id
			_refresh(), Vector2(88, 92), UI.ORANGE if id == _sel else Color("3a4468"))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.clip_contents = true
		var p := UI.pic(DB.portrait(id), Vector2(66, 66))
		p.position = Vector2(11, 2)
		b.add_child(p)
		var x := Hearts.make(Game.hearts(id), 13)
		x.position = Vector2(6, 72)
		b.add_child(x)
		g.add_child(b)
	var pc := PanelContainer.new()
	pc.custom_minimum_size.x = 210
	h.add_child(pc)
	var d := UI.vbox(6)
	pc.add_child(d)
	var text := func(t: String, s: int, col: Color) -> void:
		var l := UI.label(t, s, col)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_child(l)
	if _sel != "":
		text.call(DB.people[_sel]["short"], 26, UI.GOLD)
		d.add_child(Hearts.make(Game.hearts(_sel), 22))
	text.call("Ogni cuore dà a quel giocatore il 2% in più in tutte le statistiche, e le tecniche combinate con lui costano meno grinta.", 17, UI.CREAM)
	var why := Game.invite_problem(_sel)
	if why != "":
		text.call(why, 18, Color("ffb0a0"))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.add_child(sp)
	var go := UI.button("INVITA (%d monete)" % Game.INVITE, _invite, Vector2(190, 48))
	go.disabled = why != "" or _sel == ""
	d.add_child(go)


func _invite() -> void:
	if _sel == "" or Game.invite_problem(_sel) != "":
		return
	get_parent().scene(Game.invite(_sel), "island_day" if Game.away() else "town_day")


func back() -> void:
	get_parent().hub()
