class_name TrainingScreen
extends Control
## Allenamento: scegli esercizio e giocatore, poi gioca il minigioco (vedi Drill).

const DRILLS := [
	{"name": "Tiri in porta", "game": "tiri", "stats": ["tir"], "col": "e0503a", "desc": "Tiro"},
	{"name": "Slalom", "game": "slalom", "stats": ["dri", "vel"], "col": "3f8fe0", "desc": "Dribbling e velocità"},
	{"name": "Passaggi", "game": "passaggi", "stats": ["pas", "int"], "col": "35a86a", "desc": "Passaggio e intercetto"},
	{"name": "Muro", "game": "muro", "stats": ["con", "blo"], "col": "b07a3a", "desc": "Contrasto e blocco"},
	{"name": "Corsa sul mare", "game": "corsa", "stats": ["gri"], "col": "d0a020", "desc": "Grinta massima"},
	{"name": "Parate", "game": "parate", "stats": ["par"], "col": "2f9aa8", "desc": "Solo per i portieri", "keeper": true},
]

var _drill := 0
var _who := "leo"
var _body: Control
var _game: Drill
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
	_game = Drill.make(DRILLS[_drill]["game"])
	_game.who = _who
	_game.size = size
	_game.rng.randomize()
	_body.add_child(UI.full(_game))
	_msg = UI.label(DRILLS[_drill]["name"], 32, UI.GOLD, 9)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.position = Vector2(0, 6)
	_msg.size.x = size.x
	_body.add_child(_msg)
	_game.said.connect(func(t: String, good: int) -> void:
		_msg.text = t
		_msg.add_theme_color_override("font_color", [Color("ff9a8a"), Color.WHITE, UI.GOLD][good]))
	_game.done.connect(func(p: int) -> void:
		await get_tree().create_timer(0.7).timeout
		if is_inside_tree():
			_result(p))
	# prima le istruzioni, poi si parte
	var card := CenterContainer.new()
	_body.add_child(UI.full(card))
	var pc := PanelContainer.new()
	card.add_child(pc)
	var v := UI.vbox(10)
	pc.add_child(v)
	var l := UI.label(_game.rules(), 22)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 380
	v.add_child(l)
	v.add_child(UI.button("VIA!", func() -> void:
		card.queue_free()
		_game.start(), Vector2(200, 48)))


## Punti 0-6: da +1 a +3 divisi tra le statistiche dell'esercizio.
static func gain(pts: int) -> int:
	return 1 + int(pts >= 3) + int(pts >= 5)


func _result(pts: int) -> void:
	var stats: Array = DRILLS[_drill]["stats"]
	var g := gain(pts)
	var tx: Array = []
	for i in stats.size():
		var v := g if i == 0 else maxi(1, g - 1)
		if stats[i] == "gri":
			v = g * 4
		Game.add_bonus(_who, stats[i], v)
		tx.append("%s +%d" % [DB.STAT_NAMES[stats[i]], v])
	var xp := 25 + pts * 12
	var r := Game.add_xp(_who, xp)
	Game.save_game()
	Snd.play("levelup")
	_playing = false
	_clear()
	var pic := UI.pic(DB.portrait(_who, "happy" if pts >= 3 else "determined"), Vector2(150, 150))
	var v := UI.vbox(6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(UI.full(v))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	var stars := UI.label("%s   %d punti su 6" % [["Ci riproviamo!", "Buon lavoro!", "Ottimo!"][gain(pts) - 1], pts], 30, UI.GOLD, 8)
	var line := "%s   Esperienza +%d" % ["   ".join(tx), xp]
	if r["levels"] > 0:
		line += "   Livello %d!" % Game.roster[_who]["lv"]
	for t: String in r["techs"]:
		line += "\nNuova tecnica: %s!" % DB.techs[t]["name"]
	var gained := UI.label(line, 23, Color.WHITE, 7)
	for l: Label in [stars, gained]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var b := UI.button("Avanti", func() -> void:
		if Game.sessions > 0:
			_menu()
		else:
			back(), Vector2(180, 48))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)


func back() -> void:
	if not _playing:
		get_parent().hub()
