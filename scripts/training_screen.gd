class_name TrainingScreen
extends Control
## Allenamento: scegli esercizio e giocatore, poi ferma il cursore al momento giusto.

const DRILLS := [
	{"name": "Tiri in porta", "stats": ["tir"], "col": "e0503a", "desc": "Tiro"},
	{"name": "Slalom", "stats": ["dri", "vel"], "col": "3f8fe0", "desc": "Dribbling e velocità"},
	{"name": "Passaggi", "stats": ["pas", "int"], "col": "35a86a", "desc": "Passaggio e intercetto"},
	{"name": "Muro", "stats": ["con", "blo"], "col": "b07a3a", "desc": "Contrasto e blocco"},
	{"name": "Corsa sul mare", "stats": ["gri"], "col": "d0a020", "desc": "Grinta massima"},
	{"name": "Parate", "stats": ["par"], "col": "2f9aa8", "desc": "Solo per i portieri", "keeper": true},
]

var _drill := 0
var _who := "leo"
var _body: Control
var _bar: Control
var _pos := 0.0
var _vel := 0.9
var _zone := 0.5
var _w := 0.2
var _round := 0
var _pts := 0
var _run := false
var _spr: TextureRect
var _msg: Label
var _playing := false


func _ready() -> void:
	Snd.music("hub")
	add_child(UI.bg("bg/school_sunset", 0.1))
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE      # altrimenti copre lo schermo e si prende i tocchi
	add_child(UI.full(_body))
	_menu()


func _clear() -> void:
	for c in _body.get_children():
		c.queue_free()


func _menu() -> void:
	_playing = false
	_clear()
	var sf := UI.safe(self)
	var m := UI.margin(12 + int(sf.x), 8, 12 + int(sf.y), 8)
	_body.add_child(UI.full(m))
	var v := UI.vbox(6)
	m.add_child(v)
	var top := UI.hbox(10)
	v.add_child(top)
	top.add_child(UI.button("Indietro", back, Vector2(100, 38), Color("5a648c")))
	top.add_child(UI.label("Allenamenti disponibili: %d" % Game.sessions, 24, Color.WHITE, 6))
	var h := UI.hbox(10)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var a := UI.vbox(4)
	h.add_child(a)
	for i in DRILLS.size():
		var d: Dictionary = DRILLS[i]
		var b := UI.button("%s: %s" % [d["name"], d["desc"]], func() -> void:
			_drill = i
			var gk: bool = DB.people[_who]["role"] == "GK"
			if d.has("keeper") and not gk:
				_who = Game.order[0]
			elif gk and "tir" in d["stats"]:
				_who = "leo"
			_menu(), Vector2(306, 43), Color(d["col"]) if i == _drill else Color("3a4468"))
		a.add_child(b)
	var r := UI.vbox(6)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(r)
	var g := GridContainer.new()
	g.columns = 4
	var sc := UI.scroll()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(g)
	r.add_child(sc)
	var only: bool = DRILLS[_drill].has("keeper")
	for id: String in Game.order + Game.bench():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(66, 58)
		UI.tint(b, UI.ORANGE if id == _who else Color("3a4468"))
		b.disabled = only and DB.people[id]["role"] != "GK"
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.clip_contents = true
		var p := UI.pic(DB.portrait(id), Vector2(56, 56))
		p.position = Vector2(5, 1)
		if b.disabled:
			p.modulate = Color(0.4, 0.4, 0.5)
		b.add_child(p)
		b.pressed.connect(func() -> void:
			Snd.play("click")
			_who = id
			_menu())
		g.add_child(b)
	var st := Game.stats(_who)
	var tx: Array = []
	for s: String in DRILLS[_drill]["stats"]:
		tx.append("%s %d" % [DB.STAT_NAMES[s], st[s]])
	r.add_child(UI.label("%s   %s" % [DB.people[_who]["short"], "  ".join(tx)], 21, UI.GOLD, 5))
	var go := UI.button("INIZIA", _start, Vector2(200, 48))
	go.disabled = Game.sessions <= 0
	r.add_child(go)


func _start() -> void:
	Game.sessions -= 1
	Game.save_game()
	_clear()
	_playing = true
	_round = 0
	_pts = 0
	_spr = UI.pic(null, Vector2(264, 252))
	_pose("ready")
	_spr.position = Vector2(size.x / 2 - 132, size.y - 330)
	_body.add_child(_spr)
	_msg = UI.label("Tocca quando il cursore è al centro!", 28, Color.WHITE, 8)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.position = Vector2(0, 12)
	_msg.size.x = size.x
	_body.add_child(_msg)
	_bar = Control.new()
	_bar.size = Vector2(480, 34)
	_bar.position = Vector2((size.x - 480) / 2, size.y - 62)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_body.add_child(_bar)
	_new_round()


func _pose(p: String) -> void:
	if AnimeBody.has(_who):
		AnimeBody.pose(_spr, _who, p, _spr.size / 2 / 1.5)
		_spr.get_node("Anime").scale = Vector2(1.5, 1.5)
		_spr.get_node("Anime").position = _spr.size / 2
	else:
		_spr.texture = DB.action(_who, p)


func _new_round() -> void:
	_pos = 0.0
	_vel = 0.75 + _round * 0.28
	_w = 0.24 - _round * 0.045
	_zone = randf_range(0.3, 0.85)
	_pose("ready")
	_run = true


func _draw_bar() -> void:
	var s := _bar.size
	_bar.draw_rect(Rect2(-3, -3, s.x + 6, s.y + 6), UI.CREAM)
	_bar.draw_rect(Rect2(Vector2.ZERO, s), UI.NAVY)
	_bar.draw_rect(Rect2((_zone - _w / 2) * s.x, 0, _w * s.x, s.y), UI.GREEN.darkened(0.2))
	_bar.draw_rect(Rect2((_zone - _w / 7) * s.x, 0, _w / 3.5 * s.x, s.y), UI.GOLD)
	_bar.draw_rect(Rect2(_pos * s.x - 3, -8, 6, s.y + 16), Color.WHITE)


func _process(d: float) -> void:
	if not _run:
		return
	_pos += _vel * d
	if _pos >= 1.0:
		_pos = 1.0
		_vel = -absf(_vel)
	elif _pos <= 0.0:
		_pos = 0.0
		_vel = absf(_vel)
	_bar.queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and _run:
		tap()


func tap() -> void:
	_run = false
	var off := absf(_pos - _zone)
	var poses: Array = {"tir": ["kick3", "fall"], "dri": ["run0", "fall"], "pas": ["kick3", "fall"], "con": ["slide", "fall"], "gri": ["win", "fall"], "par": ["dive1", "fall"]}[DRILLS[_drill]["stats"][0]]
	if off <= _w / 7:
		_pts += 2
		_msg.text = "PERFETTO!"
		Snd.play("perfect")
		_pose(poses[0])
	elif off <= _w / 2:
		_pts += 1
		_msg.text = "Bene!"
		Snd.play("good")
		_pose(poses[0])
	else:
		_msg.text = "Mancato..."
		Snd.play("fail")
		_pose(poses[1])
	_round += 1
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree():
		return
	if _round < 3:
		_msg.text = "Ancora! %d di 3" % (_round + 1)
		_new_round()
	else:
		_result()


## Punti 0-6: da +1 a +3 divisi tra le statistiche dell'esercizio.
static func gain(pts: int) -> int:
	return 1 + int(pts >= 3) + int(pts >= 5)


func _result() -> void:
	var stats: Array = DRILLS[_drill]["stats"]
	var g := gain(_pts)
	var tx: Array = []
	for i in stats.size():
		var v := g if i == 0 else maxi(1, g - 1)
		if stats[i] == "gri":
			v = g * 4
		Game.add_bonus(_who, stats[i], v)
		tx.append("%s +%d" % [DB.STAT_NAMES[stats[i]], v])
	var xp := 25 + _pts * 12
	var r := Game.add_xp(_who, xp)
	Game.save_game()
	Snd.play("levelup")
	_bar.hide()
	_pose("win")
	var line := "%s   Esperienza +%d" % ["   ".join(tx), xp]
	if r["levels"] > 0:
		line += "   Livello %d!" % Game.roster[_who]["lv"]
	for t: String in r["techs"]:
		line += "\nNuova tecnica: %s!" % DB.techs[t]["name"]
	_msg.text = line
	var b := UI.button("Avanti", func() -> void:
		if Game.sessions > 0:
			_menu()
		else:
			back(), Vector2(180, 48))
	b.position = Vector2(size.x / 2 - 90, size.y - 62)
	_body.add_child(b)


func back() -> void:
	if not _playing or Game.sessions == 0 and not _run:
		get_parent().hub()
