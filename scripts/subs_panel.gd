class_name SubsPanel
extends ColorRect
## Sostituzioni durante la partita: scegli chi esce, poi chi entra.

signal closed
var sim: MatchSim
var title := "Sostituzioni"
var _out: MatchSim.Player
var _in: MatchSim.Player
var _box: VBoxContainer
var _at := 0                   # quanto e' scorsa la panchina


func _init(s: MatchSim, t := "Sostituzioni") -> void:
	sim = s
	title = t


func _ready() -> void:
	color = Color(0.03, 0.05, 0.15, 0.94)
	UI.full(self)
	var sf := UI.safe(self)
	var m := UI.margin(12 + int(sf.x), 6, 12 + int(sf.y), 6)
	add_child(UI.full(m))
	_box = UI.vbox(4)
	m.add_child(_box)
	_refresh()


func _refresh() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var left := sim.subs_left(0)
	var top := UI.hbox(10)
	_box.add_child(top)
	var tl := UI.label("%s   Cambi rimasti: %d" % [title, left], 24, UI.GOLD)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tl)
	top.add_child(UI.button("Fatto", close, Vector2(110, 38), Color("5a648c")))
	var hint := "Chi è stanco rende meno. Chi esce non può rientrare."
	if left <= 0:
		hint = "Non puoi fare altri cambi."
	elif _out:
		hint = "Chi entra al posto di %s?" % _out.short
	_box.add_child(UI.label(hint, 19))
	var h := UI.hbox(12)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(h)
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.size_flags_stretch_ratio = 1.7
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 4)
	h.add_child(g)
	for p: MatchSim.Player in sim.teams[0]:
		g.add_child(_card(p, p == _out, left <= 0, func() -> void:
			_out = p
			_in = null
			_at = 0
			_refresh()))
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var sc := UI.scroll()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var list := UI.vbox(4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var ps: Array = sim.bench[0].duplicate()
	if _out:                       # prima chi puo' entrare al suo posto
		ps = ps.filter(func(p: MatchSim.Player) -> bool: return sim.can_sub(_out, p)) + ps.filter(func(p: MatchSim.Player) -> bool: return not sim.can_sub(_out, p))
	for p: MatchSim.Player in ps:
		var b := _card(p, p == _in, _out == null or not sim.can_sub(_out, p), func() -> void:
			_in = p
			_at = sc.scroll_vertical
			_refresh())
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		list.add_child(b)
	sc.set_deferred("scroll_vertical", _at)
	if _in:
		v.add_child(UI.button("CAMBIA", _swap, Vector2(100, 44), UI.GREEN.darkened(0.3)))


## Nome, ruolo ed energia; la seconda barra e' la grinta.
func _card(p: MatchSim.Player, on: bool, off: bool, cb: Callable) -> Button:
	var b := UI.button("", cb, Vector2(100, 42), UI.ORANGE if on else Color("3a4a8a"))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = off
	var h := UI.hbox(6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	UI.full(h)
	h.offset_left = 4
	h.offset_right = -6
	b.add_child(h)
	var pic := UI.pic(DB.portrait(p.id), Vector2(34, 34))
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	var l := UI.label("%s  %s" % [p.short, {"GK": "Por", "DF": "Dif", "MF": "Cen", "FW": "Att"}[p.role]], 18, Color.WHITE, 4)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	h.add_child(l)
	var v := UI.vbox(3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var ec := UI.GREEN if p.fresh > 0.65 else (UI.GOLD if p.fresh > 0.45 else UI.RED)
	v.add_child(UI.label(("%d%%" % roundi(p.fresh * 100)) + ("  GIALLO" if p.yellow > 0 else ""), 16, ec, 4))
	v.add_child(UI.bar(p.gp, p.gp_max, UI.GOLD, Vector2(44, 5)))
	return b


func _swap() -> void:
	if sim.substitute(_out, _in):
		Snd.play("good")
	_out = null
	_in = null
	_refresh()


func close() -> void:
	closed.emit()
	queue_free()
