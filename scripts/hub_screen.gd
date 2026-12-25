class_name HubScreen
extends Control
## Menu tra una partita e l'altra.

const TALK := {
	"nico": "Dopo l'allenamento, gara di tiri. Chi perde offre il gelato!",
	"mira": "Quando un avversario copre i passaggi, è il momento di dribblarlo.",
	"bruno": "Se il tiro è forte, mettimi davanti alla porta. Ci penso io.",
	"elia": "Più un portiere para, più si stanca. È matematica.",
	"gemma": "Un passaggio in area apre il tiro al volo. Pensaci!",
	"omar": "La grinta si recupera correndo. Strano, ma funziona.",
	"tino": "Correre è bellissimo. Correre con la palla di più!",
	"dario": "La Presa è elegante. La Respinta è sicura. Io scelgo secondo il tiro.",
	"pietro": "Datemi un cross e io ci metto la testa.",
	"sandro": "Ho lucidato i pali. Portano fortuna.",
	"leo": "Nonno, stiamo arrivando.",
	"sveva": "Dario è bravo. Ma se si stanca, io sono pronta.",
	"ivo": "In panchina si vede tutto il campo. Anche dove passeranno la palla.",
	"delia": "Quando sei stanco, chiedi il cambio. Non è una sconfitta.",
	"febo": "Mister, entro? Mister? E adesso? Mister?",
}


func _ready() -> void:
	Snd.music("hub")
	add_child(UI.bg("bg/centro" if Game.national() and DB.art("bg_hd/centro") else "bg/school_day"))
	var sf := UI.safe(self)
	var m := UI.margin(14 + int(sf.x), 10, 14 + int(sf.y), 10)
	add_child(UI.full(m))
	var h := UI.hbox(12)
	m.add_child(h)
	# a sinistra: compagno che parla
	var left := Control.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(left)
	var here: Array = TALK.keys().filter(func(id: String) -> bool: return Game.roster.has(id))
	var who: String = here[randi() % here.size()]
	var pic := UI.pic(DB.portrait(who, "happy"), Vector2(224, 224))
	pic.anchor_top = 1.0
	pic.anchor_bottom = 1.0
	pic.offset_top = -214
	pic.offset_bottom = 10
	pic.offset_right = 224
	left.add_child(pic)
	var b := PanelContainer.new()
	b.anchor_right = 1.0
	b.offset_top = 38
	left.add_child(b)
	var bl := UI.label("%s: %s" % [DB.people[who]["short"], TALK[who]], 20)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_child(bl)
	left.add_child(UI.label("%s  Liv. medio %.1f   V %d  P %d" % [Game.club()["short"], Game.avg_level(), Game.wins, Game.losses], 22, Color.WHITE, 6))
	if Daily.open():
		var day := UI.button("Sfida del giorno" if not Daily.done() else "Sfida del giorno: vinta!", _daily, Vector2(0, 42), Color("c89a10") if not Daily.done() else Color("35a86a"))
		day.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		day.offset_top = -42
		left.add_child(day)
	# a destra: menu
	var v := UI.vbox(7)
	v.custom_minimum_size.x = 316
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var main := get_parent()
	if Game.finished():
		var e := PanelContainer.new()
		v.add_child(e)
		var el := UI.label("Campioni del mondo!\nOgni squadra chiede la rivincita.", 22, UI.GOLD)
		el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.add_child(el)
		var two := UI.hbox(7)
		v.add_child(two)
		two.add_child(UI.button("COPPA", func() -> void: main.cup(), Vector2(130, 44)))
		two.add_child(UI.button("NUOVA STAGIONE", _season, Vector2(179, 44), Color("c89a10")))
	else:
		var ch: Dictionary = DB.chapters[Game.chapter]
		var t: Dictionary = DB.teams[ch["opponent"]]
		var c := PanelContainer.new()
		v.add_child(c)
		var cv := UI.vbox(2)
		c.add_child(cv)
		cv.add_child(UI.label("Capitolo %d: %s" % [Game.chapter + 1, ch["title"]], 22, UI.GOLD))
		if Game.stage == "intro":
			var gl := UI.label(Game.now()["goal"], 19)
			gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(gl)
		if Game.stage == "match":
			var star: String = t.get("star", "")
			if star == "":
				star = t["players"].filter(func(p: Dictionary) -> bool: return not DB.techs_at(p["id"], Game.rival_level(ch)).is_empty())[0]["id"]
			var ch2 := UI.hbox(8)
			cv.add_child(ch2)
			ch2.add_child(UI.pic(DB.portrait(star, "determined"), Vector2(56, 56)))
			var l := UI.label("%s\nLiv. %d  %s" % [t["name"], Game.rival_level(ch), DB.styles[ch["opponent"]]["name"]], 19)
			ch2.add_child(l)
		v.add_child(UI.button("GIOCA LA PARTITA" if Game.stage == "match" else "CONTINUA LA STORIA", _go, Vector2(316, 44)))
	v.add_child(UI.button("TORNA ALLA MAPPA", back, Vector2(316, 44), Color("2f8f8a")))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	v.add_child(g)
	var tr := UI.button("Allenamento (%d)" % Game.sessions, func() -> void: main.show_screen(TrainingScreen.new()), Vector2(154, 46), Color("35a86a"))
	tr.disabled = Game.sessions <= 0
	g.add_child(tr)
	g.add_child(UI.button("Squadra", func() -> void: main.show_screen(SquadScreen.new()), Vector2(154, 46), Color("3f6fc0")))
	var fr := UI.button("Amichevole", _friendly, Vector2(154, 46), Color("8a5bd0"))
	fr.disabled = Game.chapter == 0
	g.add_child(fr)
	g.add_child(UI.button("Opzioni", func() -> void: add_child(OptionsPanel.new()), Vector2(154, 46), Color("5a648c")))
	var shop := UI.button("Negozio (%d)" % Game.coins, func() -> void: main.show_screen(ShopScreen.new()), Vector2(154, 40), Color("c0603a"))
	shop.disabled = Game.chapter == 0
	g.add_child(shop)
	g.add_child(UI.button("Torna al titolo", _title, Vector2(154, 40), Color("5a648c")))


func _daily() -> void:
	var p := DailyPanel.new()
	p.play.connect(func() -> void: get_parent().play_daily())
	add_child(p)


func _season() -> void:
	var c := ConfirmPanel.new()
	c.text = "La storia ricomincia dal primo capitolo con avversari più forti. Tieni livelli, tecniche, monete, oggetti e intesa. Chi si è unito dopo torna al suo capitolo."
	c.yes.connect(func() -> void:
		Game.new_season()
		Game.save_game()
		get_parent().story())
	add_child(c)


func _go() -> void:
	get_parent().story()


func _friendly() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.75)
	add_child(UI.full(dim))
	var c := CenterContainer.new()
	dim.add_child(UI.full(c))
	var p := PanelContainer.new()
	c.add_child(p)
	var v := UI.vbox(7)
	p.add_child(v)
	v.add_child(UI.label("Amichevole: dà esperienza e un allenamento" if not Game.national() else "Vinci e chi vedi con il + entra in nazionale", 22, UI.GOLD))
	if Cup.open():
		v.add_child(UI.button("Coppa della Cometa%s" % (": in corso" if Cup.active() else ""), func() -> void: get_parent().cup(), Vector2(380, 42)))
	var sc := UI.scroll()
	sc.custom_minimum_size = Vector2(392, minf(170 if Cup.open() else 220, 47 * mini(Game.chapter, 9)))
	v.add_child(sc)
	var list := UI.vbox(7)
	sc.add_child(list)
	var seen := {}
	for i in mini(Game.chapter, DB.chapters.size()):
		var id: String = DB.chapters[i]["opponent"]
		if seen.has(id):
			continue
		seen[id] = true
		var t: Dictionary = DB.teams[id]
		# gli avversari gia' battuti crescono con la squadra
		var lv := maxi(int(t["level"]), int(Game.avg_level()) + (2 if Game.national() else 0))
		var prize: Array = Game.at_stake(id).map(func(p: Dictionary) -> String: return p["short"])
		var b := UI.button("%s   Liv. %d%s" % [t["name"], lv, "" if prize.is_empty() else "   + " + " e ".join(prize)], func() -> void: get_parent().play_match(id, lv, true), Vector2(380, 40), Color(t["shirt"]).darkened(0.35))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		list.add_child(b)
	v.add_child(UI.button("Indietro", dim.queue_free, Vector2(380, 36), Color("5a648c")))


func back() -> void:
	get_parent().to_map()


func _title() -> void:
	Game.save_game()
	get_parent().title()
