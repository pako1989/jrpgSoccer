class_name ResultScreen
extends Control
## Risultato, esperienza, livelli e tecniche imparate.

signal done
var _rows: Array = []
var _title := ""
var _sub := ""
var _won := false
var _friendly := false
var _coins := 0
var _feats := false          # un traguardo appena raggiunto
var extra := ""              # riga in fondo al posto di quella solita
var _goals: Array = []       # righe degli obiettivi
var _pack: Dictionary = {}   # carte trovate, vedi Cards
var _panel: PackPanel
var _stats: Array = []       # noi e loro: tiri, falli, cartellini, angoli, fuorigioco


func setup(sim: MatchSim, level: int, friendly: bool, goals: Array = []) -> void:
	_won = sim.winner() == 0
	_friendly = friendly
	_stats = [sim.shots, sim.stats["fouls"], [sim.stats["yellow"][0] + sim.stats["red"][0], sim.stats["yellow"][1] + sim.stats["red"][1]], sim.stats["corners"], sim.stats["offsides"]]
	_title = "VITTORIA!" if _won else ("PAREGGIO" if sim.winner() < 0 else "SCONFITTA")
	_sub = "%s %d - %d %s" % [sim.names[0], sim.score[0], sim.score[1], sim.names[1]]
	if not sim.pens.is_empty():
		_sub += "  (%d - %d rig.)" % [sim.pens["s"][0], sim.pens["s"][1]]
	_coins = Game.match_coins(level, _won, friendly, sim.score[0])
	for g: Dictionary in goals:
		_goals.append(MatchGoals.row(g, sim))
		if MatchGoals.met(g, sim):
			_coins += g["coins"]
	Game.coins += _coins
	_pack = Cards.open(DB.people[sim.teams[1][0].id]["team"], _won)
	var ready_ := Awards.waiting()
	Awards.count(sim)
	Game.banned = sim.sent[0].map(func(p: MatchSim.Player) -> String: return p.id)
	var base := Game.match_xp(level, _won, friendly)
	for p: MatchSim.Player in sim.played(0):
		var xp := base + p.goals * 25 + p.assists * 15 + p.duels * 5 + p.saves * 10
		Game.goals[p.id] = int(Game.goals.get(p.id, 0)) + p.goals
		var before: int = Game.roster[p.id]["lv"]
		var r := Game.add_xp(p.id, xp)
		_rows.append({"p": p, "xp": xp, "from": before, "to": Game.roster[p.id]["lv"], "techs": r["techs"], "up": Game.practise(p.id, p.used), "v": p.goals * 3 + p.assists * 2 + p.duels + p.saves * 1.5})
	for p: MatchSim.Player in sim.bench[0]:       # chi resta in panchina impara guardando
		var before: int = Game.roster[p.id]["lv"]
		var xp := int(base * 0.7)
		var r := Game.add_xp(p.id, xp)
		_rows.append({"p": p, "xp": xp, "from": before, "to": Game.roster[p.id]["lv"], "techs": r["techs"], "up": [], "v": -1})
	_feats = Awards.waiting() > ready_


func _ready() -> void:
	Snd.music("win" if _won else "sad")
	add_child(UI.bg("bg/stadium_day", 0.45))
	var sf := UI.safe(self)
	var m := UI.margin(14 + int(sf.x), 6, 14 + int(sf.y), 8)
	add_child(UI.full(m))
	var v := UI.vbox(4)
	m.add_child(v)
	var h := UI.hbox(16)
	v.add_child(h)
	h.add_child(UI.label(_title, 46, UI.GOLD if _won else UI.CREAM, 10))
	var s := UI.label(_sub, 24, Color.WHITE, 6)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var best: Dictionary = _rows[0]
	for r: Dictionary in _rows:
		if r["v"] > best["v"]:
			best = r
	var body := UI.hbox(10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var pc := PanelContainer.new()
	body.add_child(pc)
	var pv := UI.vbox(0)
	pc.add_child(pv)
	pv.add_child(UI.label("Migliore in campo", 18, UI.GOLD))
	pv.add_child(UI.pic(DB.portrait(best["p"].id, "happy" if _won else "determined"), Vector2(68, 68)))
	pv.add_child(UI.label(best["p"].short, 22))
	pv.add_child(UI.label("Gol %d  Assist %d" % [best["p"].goals, best["p"].assists], 16))
	pv.add_child(UI.label("Duelli %d%s" % [best["p"].duels, "  Parate %d" % best["p"].saves if best["p"].role == "GK" else ""], 16))
	for k: Array in [["Tiri", _stats[0]], ["Falli", _stats[1]], ["Cartellini", _stats[2]], ["Angoli", _stats[3]], ["Fuorigioco", _stats[4]]]:
		pv.add_child(UI.label("%s %d - %d" % [k[0], k[1][0], k[1][1]], 15, UI.GREY.lightened(0.3)))
	var sc := UI.scroll()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(sc)
	var g := UI.vbox(3)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(g)
	if not _goals.is_empty():
		var gb := PanelContainer.new()
		gb.add_theme_stylebox_override("panel", UI.box(Color("16224fe0"), UI.GOLD, 1, 3, 8))
		gb.mouse_filter = Control.MOUSE_FILTER_PASS
		g.add_child(gb)
		var gv := UI.vbox(0)
		gb.add_child(gv)
		for l: Label in _goals:
			gv.add_child(l)
	_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _news(a) > _news(b))
	for r: Dictionary in _rows:
		var p: MatchSim.Player = r["p"]
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", UI.box(Color("16224fe0"), Color.TRANSPARENT, 0, 3, 8))
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		g.add_child(box)
		var hb := UI.hbox(8)
		box.add_child(hb)
		var n := UI.label(p.short, 20)
		n.custom_minimum_size.x = 64
		hb.add_child(n)
		var x := UI.label("+%d esp." % r["xp"], 18, Color("7ac0ff"))
		x.custom_minimum_size.x = 82
		hb.add_child(x)
		hb.add_child(UI.label("Lv %d" % r["to"] if r["to"] == r["from"] else "Lv %d > %d" % [r["from"], r["to"]], 20, UI.GOLD if r["to"] > r["from"] else UI.CREAM))
		if p.id in Game.banned:
			hb.add_child(UI.label("Squalificato", 18, UI.RED.lightened(0.3)))
		for t: String in r["techs"]:
			hb.add_child(UI.label(DB.techs[t]["name"] + "!", 20, UI.GREEN))
		for t: String in r["up"]:
			hb.add_child(UI.label("%s V%d!" % [DB.techs[t]["name"], Game.grade(p.id, t)], 20, UI.GOLD))
	var foot := UI.hbox(12)
	v.add_child(foot)
	var note := "Hai guadagnato %d monete e %s." % [_coins, "3 allenamenti" if _won and not _friendly else "un allenamento"]
	if not _won and not _friendly:
		note += " Allenati, passa da Gino e riprova!"
	if not Game.banned.is_empty():
		note = "%d monete. %s la prossima partita." % [_coins, DB.people[Game.banned[0]]["short"] + " salta" if Game.banned.size() == 1 else "Gli espulsi saltano"]
	if extra != "":
		note = "%s  In tutto +%d monete." % [extra, _coins]
	if _feats:
		note += " Traguardo raggiunto: il premio è nell'Album!"
	var nl := UI.label(note, 20, Color.WHITE, 5)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(nl)
	foot.add_child(UI.button("Avanti", back, Vector2(150, 44)))
	if _rows.any(func(r: Dictionary) -> bool: return r["to"] > r["from"]):
		Snd.play("levelup")


## In cima chi ha qualcosa di nuovo da mostrare, poi chi ha giocato meglio.
static func _news(r: Dictionary) -> float:
	return int(r["p"].id in Game.banned) * 1000 + (r["techs"].size() + r["up"].size()) * 100 + r["v"]


## Prima di uscire si apre la bustina.
func back() -> void:
	if is_instance_valid(_panel):
		_panel.back()
	elif not _pack["cards"].is_empty() and _panel == null:
		_panel = PackPanel.new()
		_panel.pack = _pack
		_panel.closed.connect(done.emit)
		add_child(_panel)
	else:
		done.emit()
