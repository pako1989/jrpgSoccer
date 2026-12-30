extends SceneTree
## Test automatici: godot --headless --path . --script res://tests/run_tests.gd

var ok := 0
var bad := 0
var game: Node
var db: Node


func check(c: bool, what: String) -> void:
	if c:
		ok += 1
	else:
		bad += 1
		printerr("FALLITO: ", what)


func _initialize() -> void:
	await process_frame
	game = root.get_node("Game")
	db = root.get_node("DB")
	game.save_path = "user://test_save.json"
	game.options["music"] = 0.0
	game.options["sfx"] = 0.0
	var only := OS.get_cmdline_user_args()
	for t in ["data", "text", "save", "progress", "oldsave", "difficulty", "subs", "duo", "rules", "training", "shop", "styles", "goals", "surge", "tactics", "grades", "hearts", "dream", "bans", "album", "weather", "season", "memory", "guide", "slots", "radio", "cards", "audio", "versus", "daily", "held", "timing", "dash", "banter", "assist", "awards", "life", "fieldfx", "onrun", "runview", "sim", "pens", "layout", "quests", "touch", "map", "choices", "reach", "halftime", "national", "cup", "story"]:
		if only.is_empty() or t in only:
			check(await call("t_" + t) == true, t + " interrotto")
	print("Risultati: %d ok, %d falliti" % [ok, bad])
	quit(1 if bad else 0)


func t_data() -> bool:
	for d in ["field_hd", "portraits_hd", "heads", "bodies", "map_hd", "bg_hd", "ui_hd", "specials"]:      # un'importazione interrotta lascia immagini che non si aprono
		for n in DirAccess.get_files_at("res://assets/" + d):
			if n.ends_with(".webp"):
				check(load("res://assets/%s/%s" % [d, n]) is Texture2D, "immagine %s/%s" % [d, n])
	for k: String in db.teams:
		var ps: Array = db.teams[k]["players"]
		for p: Dictionary in ps + db.teams[k].get("bench", []):
			check(ResourceLoader.exists("res://assets/portraits/%s.png" % db.face(p["id"])), "ritratto " + p["id"])
			if k[0] != "_":
				check(ResourceLoader.exists("res://assets/field/%s.png" % db.face(p["id"])) and ResourceLoader.exists("res://assets/action/%s.png" % db.face(p["id"])), "sprite " + p["id"])
				check(p["s"].size() == 9, "statistiche " + p["id"])
		if k[0] != "_":
			check(ps.size() == 11 and ps[0]["role"] == "GK", "rosa " + k)
			check(db.FORMATIONS.has(db.teams[k]["formation"]), "modulo " + k)
	for f: String in db.FORMATIONS:
		check(db.FORMATIONS[f].size() == 11, "posizioni " + f)
	for t: String in db.techs:
		var d: Dictionary = db.techs[t]
		for id: String in d["who"]:
			check(db.people.has(id), "tecnica %s di %s" % [t, id])
			if int(d["who"][id]) == 0:
				var taught := false
				for ch: Dictionary in db.chapters:
					taught = taught or t in ch.get("learn_half", [])
					for st: Dictionary in ch["steps"]:
						taught = taught or "!learn:" + t in st["lines"]
				taught = taught or "!learn:" + t in db.dream["win"]
				check(taught, "mai insegnata: " + t)
		check(not d.has("duo") or db.people.has(d["duo"]), "compagno " + t)
	for ch: Dictionary in db.chapters:
		check(db.teams.has(ch["opponent"]), "avversario")
		for part in ["pre", "half_win", "half_lose", "outro"]:
			check_lines(ch[part])
		for st: Dictionary in ch["steps"] + [ch["match"]]:
			check_lines(st.get("lines", []))
			if st.has("who"):
				check(db.people.has(st["who"]) and db.map.has(st["area"]), "tappa " + st["goal"])
				check(ResourceLoader.exists("res://assets/field/%s.png" % db.face(st["who"])), "sprite sulla mappa " + st["who"])
	for k: String in db.joins:
		check(db.teams.has(k), "rivincita " + k)
		check_lines(db.joins[k])
	for k in ["pre", "again", "win", "lose", "rewin"]:
		check_lines(db.dream[k])
	for p: Dictionary in db.world["people"]:
		check(db.people.has(p["id"]) and ResourceLoader.exists("res://assets/field/%s.png" % db.face(p["id"])), "abitante " + p["id"])
		for a: Dictionary in p["at"]:
			check(db.map.has(a["area"]), "zona di " + p["id"])
		for l: Dictionary in p["say"]:
			check_lines(l["lines"])
		check(p["say"][-1]["if"] == "", "battuta di riserva per " + p["id"])
	for t: Dictionary in db.world["things"]:
		check_lines(t.get("lines", []))
	for k: String in db.map:
		check(ResourceLoader.exists("res://assets/map/g_%s.png" % k), "terreno " + k)
		for q: Array in db.map[k]["props"]:
			check(ResourceLoader.exists("res://assets/map/%s.png" % q[0]), "oggetto " + q[0])
		for e: Dictionary in db.map[k]["exits"]:
			check(db.map.has(e["to"]), "uscita di " + k)
	return true


func check_lines(lines: Array) -> void:
	for l: Variant in lines:
		if l is Dictionary:
			if l.has("drill"):
				check(l["title"].length() <= 26 and l["foes"].size() > 0 and db.people.has(l["who"]), "minigioco " + l["title"])
				check(l["foes"].all(func(id: String) -> bool: return db.people.has(id)), "avversari di " + l["title"])
				check(l["drill"] in ["tiri", "slalom", "passaggi", "muro", "corsa", "parate"], l["drill"])
				check_lines(l["good"] + l["ok"])
			elif l.has("ask"):
				check_lines([l["ask"]])
				check(l["opts"].size() >= 2, "almeno due scelte")
				for o: Dictionary in l["opts"]:
					check(o["t"].length() <= 48, "scelta troppo lunga: " + o["t"])
					check_lines(o["then"])
			else:
				check_lines(l["then"] + l["else"])
		elif l.begins_with("@bg:"):
			check(ResourceLoader.exists("res://assets/bg/%s.png" % l.substr(4)), l)
		elif l.begins_with("@mus:"):
			check(ResourceLoader.exists("res://assets/audio/mus_%s.ogg" % l.substr(5)), l)
		elif l.begins_with("!"):
			var a: PackedStringArray = l.substr(1).split(":")
			var good := false
			match a[0]:
				"flag": good = a.size() == 2
				"sessions", "xp", "coins": good = int(a[1]) > 0
				"learn": good = db.techs.has(a[1])
				"stat": good = db.people.has(a[1]) and a[2] in db.STATS and int(a[3]) > 0
				"bond": good = db.people.has(a[1]) and int(a[2]) > 0
			check(good, "effetto: " + l)
		else:
			var s: PackedStringArray = l.split("|", true, 2)
			check(s.size() == 3 and (s[0] == "" or db.people.has(s[0])) and s[1] in db.EXPR, "riga: " + l)
			var f: Font = load("res://assets/fonts/CometaSans.ttf")
			var h: float = f.get_multiline_string_size(s[-1], HORIZONTAL_ALIGNMENT_LEFT, 578, 25).y      # riquadro a 640x360
			check(h <= f.get_height(25) * 3 + 1, "battuta troppo lunga: " + l)


func t_text() -> bool:
	var f: Font = load("res://assets/fonts/CometaSans.ttf")
	var all := ""
	for p in ["res://data/story.json", "res://data/techniques.json", "res://data/teams.json", "res://data/world.json", "res://data/items.json", "res://data/bonds.json", "res://data/tactics.json", "res://data/weather.json", "res://data/styles.json", "res://data/guide.json", "res://data/radio.json"]:
		all += FileAccess.get_file_as_string(p)
	for n in DirAccess.get_files_at("res://scripts"):
		if n.ends_with(".gd"):
			all += FileAccess.get_file_as_string("res://scripts/" + n)
	var miss := {}
	for c in all:
		if c.unicode_at(0) > 32 and not f.has_char(c.unicode_at(0)):
			miss[c] = true
	check(miss.is_empty(), "caratteri mancanti nel font: %s" % [miss.keys()])
	return true


func t_save() -> bool:
	game.new_game()
	game.chapter = 2
	game.stage = "match"
	game.formation = "3-5-2"
	game.add_xp("leo", 900)
	game.add_bonus("leo", "tir", 3)
	game.learn("tiro_cometa")
	var a := game.order[3] as String
	game.order[3] = game.order[9]
	game.order[9] = a
	var before := JSON.stringify(game.to_dict())
	game.save_game()
	game.new_game()
	check(game.load_game(), "caricamento")
	check(JSON.stringify(JSON.parse_string(before)) == JSON.stringify(JSON.parse_string(JSON.stringify(game.to_dict()))), "salvataggio identico")
	for junk in ["", "{", "[]", "{\"version\":1}", "{\"version\":99,\"roster\":{},\"order\":[]}"]:
		var f := FileAccess.open(game.save_path, FileAccess.WRITE)
		f.store_string(junk)
		f.close()
		DirAccess.remove_absolute(game.save_path + ".bak")
		check(not game.load_game(), "salvataggio rovinato rifiutato: " + junk)
	game.erase(0)
	game.new_game()
	return true


func t_progress() -> bool:
	game.new_game()
	for ch: Dictionary in db.chapters:          # arrivare a ogni partita al livello giusto senza ripetere amichevoli
		var lv := int(db.teams[ch["opponent"]]["level"])
		print("  %s: noi %.1f, loro %d" % [ch["opponent"], game.avg_level(), lv])
		check(game.avg_level() >= lv - 2.0, "livello sufficiente per " + ch["opponent"])
		for id: String in game.roster:
			game.add_xp(id, game.match_xp(lv, true, false) + 10)
	game.add_xp("leo", 1000000)
	check(game.roster["leo"]["lv"] == db.MAX_LEVEL and game.roster["leo"]["xp"] == 0, "livello massimo")
	for t: String in ["scatto_cometa"]:
		check(t in game.roster["leo"]["techs"], "tecnica per livello")
	game.new_game()
	return true


## Un salvataggio della 0.1.0 (senza riserve) si apre e riceve le riserve al livello giusto.
func t_oldsave() -> bool:
	game.new_game()
	var starters: Array = game.order.duplicate()
	var ros := {}
	for id: String in starters:
		ros[id] = {"lv": 9, "xp": 30, "bonus": {"tir": 2}, "techs": []}
	var old := {"version": 1, "chapter": 3, "stage": "match", "sessions": 2, "formation": "4-4-2", "order": starters,
		"roster": ros, "wins": 3, "losses": 1, "goals": {"leo": 5}, "tutorial_done": true}
	check(game.from_dict(JSON.parse_string(JSON.stringify(old))), "salvataggio 0.1.0 accettato")
	check(game.chapter == 3 and game.formation == "4-4-2" and game.roster["leo"]["lv"] == 9 and game.roster["leo"]["bonus"]["tir"] == 2, "progressi conservati")
	check(game.stage == "match" and game.now().has("match") and game.area == "paese", "tappa dal vecchio salvataggio")
	check(game.bench().size() == 4 and game.order == starters, "riserve aggiunte %s" % [game.bench()])
	check(game.roster["febo"]["lv"] == 9, "livello delle riserve %d" % game.roster["febo"]["lv"])
	check("diga_porto" in game.roster["bruno"]["techs"], "tecniche nuove nei salvataggi vecchi")
	game.order[0] = "sveva"
	game.order[10] = "febo"
	check(game.from_dict(JSON.parse_string(JSON.stringify(game.to_dict()))) and game.order[0] == "sveva" and "nico" in game.bench(), "formazione con riserve salvata")
	game.new_game()
	check(game.bench().is_empty(), "nessuna riserva nel primo capitolo")
	game.chapter = 1
	check(game.bench().size() == 4, "riserve dopo il primo capitolo")
	game.new_game()
	return true


func t_difficulty() -> bool:
	var setup: GDScript = load("res://scripts/match_setup.gd")
	var last := 0
	for i in 3:
		game.options["difficulty"] = i
		var v := int(setup.enemy("falco", 12)["players"][9]["stats"]["tir"])
		check(v > last, "avversari piu' forti a difficolta' %d" % i)
		last = v
	game.options["difficulty"] = 1
	return true


func t_subs() -> bool:
	game.new_game()
	game.chapter = 1
	var m := new_sim("tigri", 3, [true, false])
	var out: Object = m.carrier
	var febo: Object = m.bench[0].filter(func(p: Object) -> bool: return p.id == "febo")[0]
	var sveva: Object = m.bench[0].filter(func(p: Object) -> bool: return p.id == "sveva")[0]
	check(not m.substitute(out, sveva), "un portiere non gioca fuori porta")
	check(not m.substitute(m.keeper(0), febo), "in porta solo un portiere")
	check(m.substitute(out, febo) and m.carrier == febo and febo.pos == out.pos and febo.role == out.role, "il cambio eredita palla e posizione")
	check(not m.substitute(febo, out), "chi esce non rientra")
	check(m.substitute(m.keeper(0), sveva) and m.keeper(0) == sveva, "cambio del portiere")
	check(m.substitute(m.teams[0][1], m.bench[0][0]) and m.subs_left(0) == 0, "tre cambi")
	check(not m.substitute(m.teams[0][2], m.bench[0][0]), "il quarto cambio e' rifiutato")
	check(m.played(0).size() == 14 and m.teams[0].size() == 11, "giocatori contati")
	var n := 0
	while m.phase != 3 and n < 60000:
		n += 1
		if m.phase == 2:
			m.choose(m.decision["options"].filter(func(o: Dictionary) -> bool: return o["enabled"])[0])
		else:
			m.tick(1.0 / 30.0)
		m.events.clear()
	check(m.phase == 3, "partita con cambi finisce")
	check(m.teams[0][5].fresh < 0.75 and m.teams[0][5].fresh > 0.1, "energia a fine partita %.2f" % m.teams[0][5].fresh)
	game.new_game()
	return true


func t_duo() -> bool:
	game.new_game()
	var m := new_sim("tigri", 3, [true, false])
	var leo: Object = m.by_id(0, "leo")
	var nico: Object = m.by_id(0, "nico")
	leo.techs = ["cometa_gemella"]
	leo.pos = Vector2(1200, 480)
	nico.pos = Vector2(1200, 700)
	check(m._tech_opts(leo, "shot")[0]["enabled"], "combinata disponibile")
	var gp: float = nico.gp
	m._begin_shot(leo, m.opt(leo, "shot", "cometa_gemella"), false, null)
	check(is_equal_approx(nico.gp, gp - 16.0), "il compagno paga una volta la grinta")
	m.phase = 0
	leo.gp = leo.gp_max
	leo.pos = Vector2(1200, 480)
	nico.pos = Vector2(200, 480)
	var o: Dictionary = m._tech_opts(leo, "shot")[0]
	check(not o["enabled"] and o["note"] == "Nico lontano", "compagno lontano")
	m.teams[0].erase(nico)
	check(m._tech_opts(leo, "shot").is_empty(), "compagno fuori dal campo")
	return true


func t_rules() -> bool:
	game.new_game()
	# fuorigioco: oltre il penultimo difensore, nella meta' campo avversaria e davanti alla palla
	var m := new_sim("tigri", 3, [true, false])
	var leo: Object = m.by_id(0, "leo")
	var nico: Object = m.by_id(0, "nico")
	for o: Object in m.teams[1]:
		o.pos = Vector2(1300, 100)
	m.keeper(1).pos = Vector2(1580, 480)
	leo.pos = Vector2(1000, 480)
	nico.pos = Vector2(1400, 480)
	check(m.is_offside(leo, nico), "in fuorigioco")
	nico.pos.x = 1290
	check(not m.is_offside(leo, nico), "in linea")
	nico.pos.x = 1400
	leo.pos.x = 1450
	check(not m.is_offside(leo, nico), "dietro la palla")
	leo.pos.x = 600
	m.keeper(1).pos.x = 700
	for o: Object in m.teams[1]:
		o.pos.x = 700
	nico.pos.x = 780
	check(not m.is_offside(leo, nico), "nella propria meta' campo")
	nico.pos.x = 1400
	m.events.clear()
	m._launch_pass(leo, nico, 1.0, null, m.opt(leo, "pass"))
	check(m.events[0]["type"] == "offside" and m.carrier.team == 1, "palla agli avversari")
	# fallo fuori e dentro l'area
	m.phase = 0
	leo.pos = Vector2(900, 480)
	m._foul(leo, m.teams[1][3])
	check(m.decision["kind"] == "freekick" and m.carrier.team == 0, "punizione")
	check(m.teams[1].all(func(o: Object) -> bool: return o.pos.distance_to(m.carrier.pos) >= 99.0), "distanza dalla punizione")
	m.phase = 0
	leo.pos = Vector2(1500, 480)
	m.events.clear()
	m._foul(leo, m.teams[1][3])
	check(m.decision["kind"] == "pen_shoot" and m.events[0]["pen"], "rigore per noi")
	var sc: int = m.score[0]
	m._pk["ai_dir"] = 0
	m.rng.seed = 1
	m.choose(m.decision["options"][2])
	var scored: bool = m.events.any(func(e: Dictionary) -> bool: return e["type"] == "goal")
	check(m.score[0] == sc + int(scored) and m.pens.is_empty() and m.phase != 3, "il rigore in partita non apre la serie finale")
	m.phase = 0
	m._foul(m.by_id(1, "tig10"), m.teams[0][3])
	check(m.decision.get("kind") != "pen_save", "a centrocampo niente rigore")
	m.phase = 0
	m.by_id(1, "tig10").pos = Vector2(100, 480)
	m._foul(m.by_id(1, "tig10"), m.teams[0][3])
	check(m.decision["kind"] == "pen_save", "rigore contro")
	# angolo
	m.phase = 0
	m._corner(0, 100.0)
	check(m.decision["kind"] == "corner" and m.carrier.pos.x > 1580 and m.carrier.pos.y < 20, "pallone sulla bandierina")
	var inside: Array = m.teams[0].filter(func(p: Object) -> bool: return m.in_area(p.pos, 1))
	check(inside.size() >= 4, "uomini in area %d" % inside.size())
	m.events.clear()
	m.choose(m.decision["options"][0], inside[0])
	check(m.events[0]["type"] == "pass", "dall'angolo non c'e' fuorigioco")
	# cartellini: due gialli fanno un rosso, chi esce non si sostituisce e la squadra resta in dieci
	m = new_sim("tigri", 3, [true, false])
	var bad_: Object = m.teams[0][3]
	check(m._book(bad_, 1) == 1 and bad_.yellow == 1 and m.teams[0].size() == 11, "ammonito")
	check(m._book(bad_, 1) == 2 and m.teams[0].size() == 10 and not bad_ in m.teams[0], "secondo giallo")
	check(bad_ in m.played(0) and m.subs_left(0) == mini(3, m.bench[0].size()), "espulso, ma i cambi restano")
	for i in 10:
		check(m.teams[0][i].idx == i, "posti in ordine dopo l'espulsione")
	check(m._book(m.keeper(0), 2) == 1 and m.keeper(0).role == "GK", "il portiere resta")
	check(m._book(m.teams[0][5], 2) == 2 and m._book(m.teams[0][5], 2) == 1 and m.teams[0].size() == 9, "mai sotto i nove")
	if not m.bench[0].is_empty():
		var inn: Object = m.bench[0].filter(func(p: Object) -> bool: return p.role != "GK")[0]
		m.phase = 0
		check(m.substitute(m.teams[0][8], inn) and m.teams[0][8] == inn and m.teams[0].size() == 9, "cambio in dieci")
	m._kickoff(0)
	m._corner(0, 100.0)
	m._free_kick(1, Vector2(300, 480))
	# rimessa laterale
	m.phase = 0
	m.events.clear()
	m._throw_in(0, Vector2(800, 30))
	check(m.decision["kind"] == "throwin" and m.carrier.pos.y < 6 and m.events[0]["type"] == "throwin", "rimessa sulla linea")
	var to: Object = m._throw_target(m.carrier)
	check(to.pos.distance_to(m.carrier.pos) <= m.THROW, "rimessa a portata di mano")
	m.choose(m.decision["options"][0])
	check(m.phase == 1 and m._flight["team"] == 0, "rimessa battuta")
	var rs: Control = load("res://scripts/result_screen.gd").new()
	rs.setup(m, 5, false, [{"k": "tech", "coins": 80}, {"k": "fair", "coins": 60}, {"k": "margin", "coins": 90}])
	rs.theme = load("res://scripts/ui.gd").theme()
	rs.size = Vector2(640, 360)
	root.add_child(rs)
	await process_frame
	await process_frame
	check(rs.get_child(1).get_combined_minimum_size().y <= 360, "risultato dentro lo schermo %d" % rs.get_child(1).get_combined_minimum_size().y)
	rs.queue_free()
	# molte partite intere con un arbitro severo: si arriva sempre in fondo
	for i in 12:
		m = new_sim("lupi", 19, [false, false])
		m.rng.seed = i + 1
		m.style[0] = {"rough": 0.5}
		m.style[1] = {"rough": 0.5}
		var guard := 0
		while m.phase != 3 and guard < 60000:
			m.tick(0.05)
			guard += 1
		check(m.phase == 3 and m.teams[0].size() >= 9 and m.teams[1].size() >= 9, "partita dura finita %d-%d" % [m.teams[0].size(), m.teams[1].size()])
	return true


## Un tocco vero ferma il cursore dell'allenamento.
## Ogni esercizio, giocato con tocchi veri: chi gioca bene fa punti, chi non tocca nulla no.
func t_training() -> bool:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.6).timeout
	var cls: GDScript = load("res://scripts/training_screen.gd")
	for i in cls.DRILLS.size():
		for good in [true, false]:
			game.new_game()
			game.sessions = 1
			while main._busy:
				await process_frame
			main.show_screen(cls.new())
			await create_timer(0.7).timeout
			var s: Control = main._screen
			var n: String = cls.DRILLS[i]["name"]
			s._drill = i
			s._who = "dario" if cls.DRILLS[i].has("keeper") else "leo"
			s._menu()
			await process_frame
			check(await press(s, "INIZIA"), n + ": inizia")
			await create_timer(0.1).timeout
			var g: Control = s._game
			g.rng.seed = 7
			check(await press(s, "VIA!"), n + ": via")
			if not good and g.rules().begins_with("Tocca la porta"):      # qui si aspetta il tiro senza fretta
				g.tap(Vector2(5, 5))
				g.turn = 2
			Engine.time_scale = 2.0 if good else 8.0
			var got := [-1]
			g.done.connect(func(p: int) -> void: got[0] = p)
			var t0 := Time.get_ticks_msec()
			while got[0] < 0 and Time.get_ticks_msec() - t0 < 40000:
				if good and g.running:
					await drill_bot(g)
				await process_frame
			Engine.time_scale = 1.0
			check(got[0] >= 4 if good else got[0] in [0, 1], "%s: %s fa %d punti" % [n, "chi gioca bene" if good else "chi non tocca", got[0]])
			await create_timer(0.9).timeout
			check(await press(s, "Avanti"), n + ": finito")
			await create_timer(0.5).timeout
	main.queue_free()
	await process_frame
	return true


## Giocatore attento: decide come farebbe una persona, guardando solo cio' che si vede.
func drill_bot(g: Control) -> void:
	var c: Vector2 = Vector2.INF
	match g.who + "/" + g.rules().substr(0, 14):
		"leo/Tocca la porta":
			if g.aim == Vector2.INF and absf(g.kx - g.size.x / 2) > 75.0:
				c = Vector2(g.goal.position.x + 32 if g.kx > g.size.x / 2 else g.goal.end.x - 32, g.goal.position.y + 30)
		"leo/Tocca in alto ":
			for r: Dictionary in g.rows:
				if not r["done"]:
					if g.lane in r["lanes"] and r["x"] < 420.0:
						var free: Array = [0, 1, 2].filter(func(l: int) -> bool: return not l in r["lanes"])
						free.sort_custom(func(a: int, b: int) -> bool: return absi(a - g.lane) < absi(b - g.lane))
						c = Vector2(500, 60 if free[0] < g.lane else 340)
					break
		"leo/Tocca il compa":
			if g.target < 0 and g.left < 0.6:
				c = g.mates[g.free].position - Vector2(0, 30)
		"leo/Tocca la corsi":
			if g.pick < 0 and g.way > 0.72:
				c = Vector2(g.lane_x(g.lane), 250)
		"leo/Tieni premuto ":
			var want: bool = g.v + g.speed * 0.22 < g.band()
			if want != g.hold:
				await touch(Vector2(200, 200), want)
		_:
			if g.dive == Vector2.INF and g.k > 0.55:
				c = g.to
	if c != Vector2.INF:
		await touch(c, true)
		await touch(c, false)


func t_shop() -> bool:
	for i: String in db.items:
		var it: Dictionary = db.items[i]
		check(db.SLOTS.has(it["slot"]) and int(it["price"]) > 0 and int(it["ch"]) >= 1 and int(it["ch"]) <= db.chapters.size(), "oggetto " + i)
		check(it["bonus"].keys().all(func(s: String) -> bool: return s in db.STATS), "bonus di " + i)
	game.new_game()
	game.chapter = 5
	game.coins = 1000
	var base: int = game.stats("leo")["tir"]
	check(game.buy("cannone") and game.coins == 700 and game.wear("leo", "cannone"), "compra e indossa")
	check(game.stats("leo")["tir"] == base + 4 and game.bag.is_empty(), "il bonus vale")
	check(game.buy("vulcano") and not game.buy("vulcano") and game.coins == 20, "senza monete non si compra")
	check(game.wear("leo", "vulcano") and game.stats("leo")["tir"] == base + 7 and game.bag == {"cannone": 1}, "il vecchio torna nella borsa")
	check(not game.wear("leo", "vulcano") and not game.can_wear("leo", "polpo") and game.can_wear("dario", "polpo"), "guanti solo ai portieri")
	var d: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.new_game()
	check(game.from_dict(d) and game.worn("leo", "scarpe") == "vulcano" and game.bag == {"cannone": 1} and game.coins == 20, "salvataggio con oggetti")
	check(load("res://scripts/match_setup.gd").ours()["players"].filter(func(p: Dictionary) -> bool: return p["id"] == "leo")[0]["stats"]["tir"] == base + 7, "vale in partita")
	check(game.sell("cannone") and game.coins == 170 and not game.sell("cannone"), "vendita a meta' prezzo")
	d.erase("coins")
	d.erase("gear")
	d.erase("bag")
	d["wins"] = 4
	check(game.from_dict(d) and game.coins == 1000 and game.gear.is_empty(), "arretrati ai salvataggi vecchi")
	# con i tocchi: dal menu al negozio, compra per Nico, poi lo toglie dalla scheda squadra
	game.new_game()
	game.chapter = 2
	game.coins = 500
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.6).timeout
	main.menu()
	await create_timer(0.8).timeout
	check(await press(main._screen, "Negozio (500)"), "apre il negozio")
	await create_timer(0.8).timeout
	check(is_a(main._screen, "ShopScreen") and await press(main._screen, "Scarpini Cannone"), "sceglie gli scarpini")
	main._screen._who = "nico"
	main._screen._refresh()
	await process_frame
	check(await press(main._screen, "COMPRA E INDOSSA") and game.worn("nico", "scarpe") == "cannone" and game.coins == 200, "comprato per Nico")
	await process_frame
	check(await press(main._screen, "Indietro"), "torna al menu")
	await create_timer(0.8).timeout
	check(await press(main._screen, "Squadra"), "apre la squadra")
	await create_timer(0.8).timeout
	main._screen._sel = "nico"
	check(await press(main._screen, "Equipaggia"), "scheda equipaggiamento")
	await process_frame
	await process_frame
	check(await press(main._screen, "Togli") and game.worn("nico", "scarpe") == "" and game.bag.has("cannone"), "toglie gli scarpini")
	main.queue_free()
	game.new_game()
	await process_frame
	return true


func t_styles() -> bool:
	var f: Font = load("res://assets/fonts/CometaSans.ttf")
	for ch: Dictionary in db.chapters:
		var s: Dictionary = db.styles.get(ch["opponent"], {})
		check(s.has("tip") and s.has("name"), "stile di " + ch["opponent"])
		check(f.get_multiline_string_size(s["tip"], HORIZONTAL_ALIGNMENT_LEFT, 440, 22).y <= f.get_height(22) * 4 + 1, "consiglio lungo " + ch["opponent"])
	# chi studia le mosse risponde con quella giusta, ma solo a chi si ripete
	game.new_game()
	var m := new_sim("falco", 3, [true, false])
	var a: Object = m.teams[0][9]
	var d: Object = m.teams[1][2]
	var share := func() -> float:
		var n := 0
		for i in 400:
			n += int(m._ai_defend(a, d)["type"] == "tackle")
		return n / 400.0
	a.pos = Vector2(700, 480)
	var before: float = share.call()
	check(m.expected() == "", "all'inizio non sa niente")
	for i in 8:
		m._note_move("dribble")
	check(share.call() > before + 0.08 and m.expected() == "dribble", "impara il dribbling %.2f > %.2f" % [share.call(), before])
	for i in 4:
		m._note_move("pass")
		m._note_move("shot")
	check(m.expected() == "", "chi cambia mossa torna imprevedibile")
	game.new_game()
	return true


func t_goals() -> bool:
	var cls: GDScript = load("res://scripts/match_goals.gd")
	game.new_game()
	check(cls.pick("molo", false).is_empty(), "nessun obiettivo nella prima partita")
	game.chapter = 3
	var seen := {}
	for i in 60:
		game.wins = i
		var gs: Array = cls.pick("volpi", false)
		check(gs.size() == 3 and gs == cls.pick("volpi", false), "tre obiettivi stabili")
		check(gs[0]["k"] != gs[1]["k"] and gs[1]["k"] != gs[2]["k"], "obiettivi diversi")
		for g: Dictionary in gs:
			seen[g["k"]] = g
	check(not seen.has("duo") or game.chapter > 0, "coppie")
	for k: String in cls.COINS:
		seen[k] = seen.get(k, {"k": k, "coins": 10, "who": "nico"})
	var m := new_sim("volpi", 4, [true, false])
	check(seen.values().all(func(g: Dictionary) -> bool: return not cls.met(g, m) and not cls.lost(g, m)), "all'inizio niente e' deciso")
	m.half = 1
	m._shot = {"p": m.by_id(0, "nico"), "pw": 9999.0, "o": {"tech": "fulmine_dorato"}, "aerial": true}
	m._finish_shot({"mult": 1.0, "cost": 0, "tech": ""})
	seen["who"]["who"] = "nico"
	for k in ["who", "tech", "air", "early"]:
		check(cls.met(seen[k], m), "raggiunto " + k)
	m.score = [3, 0]
	m.phase = 3
	for k in ["clean", "three", "fair", "margin"]:
		check(cls.met(seen[k], m), "raggiunto a fine partita " + k)
	check(cls.lost(seen["glove"], m) and not cls.met(seen["glove"], m), "mancato")
	var r: Control = load("res://scripts/result_screen.gd").new()
	var c: int = game.coins
	r.setup(m, 9, false, [seen["clean"], seen["glove"]])
	check(game.coins == c + game.match_coins(9, true, false, 3) + seen["clean"]["coins"], "premio pagato una volta")
	r.free()
	game.new_game()
	return true


func new_sim(team: String, seed_: int, human: Array) -> Object:
	var setup: GDScript = load("res://scripts/match_setup.gd")
	var m: Object = load("res://scripts/match_sim.gd").new()
	m.human = human
	m.setup(setup.ours(), setup.enemy(team, 8), seed_)
	return m


## Slancio: si riempie, si usa quando si vuole, dura poco e dimezza il costo delle tecniche.
func t_surge() -> bool:
	game.new_game()
	var m := new_sim("tigri", 3, [true, false])
	var leo: Object = m.by_id(0, "leo")
	leo.techs = ["tiro_cometa"]
	m.start_surge(0)
	check(m.surge[0] == 0.0, "a barra vuota non parte")
	var cost: int = m.opt(leo, "shot", "tiro_cometa")["cost"]
	var v: float = m.val(leo, "tir")
	for i in 20:
		m._flow(0, "duel")
	check(m.flow[0] == 100.0 and m.can_surge(0) and not m.can_surge(1), "barra piena")
	m.events.clear()
	m.start_surge(0)
	check(m.events.size() == 1 and m.events[0]["type"] == "surge", "annuncio")
	check(m.opt(leo, "shot", "tiro_cometa")["cost"] == ceili(cost / 2.0) and m.val(leo, "tir") > v, "effetti")
	m._flow(0, "duel")
	check(m.flow[0] == 0.0, "durante lo slancio la barra non si riempie")
	m.surge[0] = 0.01
	m.phase = 0
	m.tick(0.05)
	check(m.surge[0] == 0.0 and m.opt(leo, "shot", "tiro_cometa")["cost"] == cost, "finisce")
	m.flow[1] = 100.0
	m.phase = 0
	m._give(m.teams[1][9])
	m.teams[1][9].pos = Vector2(500, 480)
	m.tick(0.02)
	check(m.surge[1] > 0.0, "l'avversario lo usa in attacco")
	return true


## Tattiche: si salvano, cambiano la squadra e il computer le usa nel finale.
func t_tactics() -> bool:
	game.new_game()
	for id: String in db.tactics:
		check(db.tactics[id].has("name") and db.tactics[id].has("tip"), "tattica " + id)
		for s: String in db.tactics[id].get("mods", {}):
			check(db.STAT_NAMES.has(s), "statistica %s in %s" % [s, id])
	game.tactic = "avanti"
	var d: Variant = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.new_game()
	check(game.tactic == "equilibrio" and game.from_dict(d) and game.tactic == "avanti", "tattica salvata")
	d["tactic"] = "inventata"
	check(game.from_dict(d) and game.tactic == "equilibrio", "tattica sconosciuta")
	game.new_game()
	var m := new_sim("tigri", 3, [true, false])
	var leo: Object = m.by_id(0, "leo")
	var v: float = m.val(leo, "tir")
	m.set_tactic(0, "avanti")
	check(m.val(leo, "tir") > v, "tutti avanti: tiri piu' forti")
	check(m.trait_of(1, "press", 2) == 3.0, "senza tattica vale lo stile")
	m.score = [1, 0]
	m.clock = 61.0
	m.half = 2
	m.events.clear()
	m._rethink()
	m._rethink()
	check(m.tactic[1] == "avanti" and m.tactic[0] == "avanti" and m.events.size() == 1, "chi perde si butta avanti, una volta sola")
	m.score = [0, 1]
	m.clock = 80.0
	m._rethink()
	check(m.tactic[1] == "barricata", "chi vince di misura si chiude")
	return true


## Le tecniche crescono con l'uso: si salvano, rendono di piu' e il risultato le annuncia.
func t_grades() -> bool:
	game.new_game()
	game.learn("tiro_cometa")
	check(game.grade("leo", "tiro_cometa") == 1, "grado 1")
	check(game.practise("leo", {"tiro_cometa": 7}).is_empty(), "sette usi non bastano")
	check(game.practise("leo", {"tiro_cometa": 1}) == ["tiro_cometa"] and game.grade("leo", "tiro_cometa") == 2, "grado 2")
	var d: Variant = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.new_game()
	check(game.from_dict(d) and game.grade("leo", "tiro_cometa") == 2, "grado salvato")
	d["roster"]["leo"].erase("uses")
	check(game.from_dict(d) and game.grade("leo", "tiro_cometa") == 1, "salvataggio di prima")
	game.practise("leo", {"tiro_cometa": 24})
	var m := new_sim("tigri", 3, [true, false])
	var leo: Object = m.by_id(0, "leo")
	var o: Dictionary = m.opt(leo, "shot", "tiro_cometa")
	check(o["grade"] == 3 and is_equal_approx(o["mult"], db.techs["tiro_cometa"]["mult"] * 1.1) and m.title(o).ends_with(" V3"), "grado 3 in partita")
	m.pay(leo, o)
	m.pay(leo, m.opt(leo, "shot"))
	check(leo.used == {"tiro_cometa": 1}, "usi contati")
	var setup: GDScript = load("res://scripts/match_setup.gd")
	for x: Array in [[5, 1], [14, 2], [30, 3]]:
		check(setup.enemy("falco", x[0])["players"][9]["grade"] == x[1], "avversari al livello %d" % x[0])
	return true


## Intesa: gelati, cuori, statistiche e costo delle tecniche combinate.
func t_hearts() -> bool:
	for id: String in db.bonds:
		check(id == "tutti" or db.people.has(id) and db.people[id]["team"] == "cometa", "gelato con " + id)
		for sc: Array in db.bonds[id]:
			check_lines(sc)
	game.new_game()
	game.coins = 1000
	check(game.invite_problem("nico") != "", "prima di vincere niente gelato")
	game.wins = 1
	check(game.can_invite() and game.invite_problem("nico") == "", "dopo una vittoria si'")
	var first: Array = game.invite("nico")
	game.fx_apply(first.filter(func(l: String) -> bool: return l.begins_with("!")))
	check(game.hearts("nico") == 1 and game.coins == 940 and not game.can_invite(), "un cuore, un gelato per vittoria")
	for i in 6:
		game.wins += 1
		var sc: Array = game.invite("nico")
		check(sc != first and sc.size() >= 2, "scena diversa")
		game.fx_apply(["!bond:nico:1"])
	check(game.hearts("nico") == game.MAX_HEARTS, "cinque cuori al massimo")
	game.wins += 1
	check(game.invite_problem("nico") != "" and game.invite_problem("mira") == "", "chi ha tutti i cuori non serve invitarlo")
	game.learn("cometa_gemella")
	var m := new_sim("tigri", 3, [true, false])
	var leo: Object = m.by_id(0, "leo")
	m.by_id(0, "nico").pos = leo.pos
	check(m.opt(leo, "shot", "cometa_gemella")["cost"] == roundi(db.techs["cometa_gemella"]["cost"] * 0.7), "combinata meno cara")
	check(m.by_id(0, "nico").st["gri"] > game.stats("nico")["gri"], "statistiche migliori")
	return true


func t_sim() -> bool:
	var rng := RandomNumberGenerator.new()
	for i in 10:
		rng.seed = i
		var m := new_sim(["falco", "volpi", "lago"][i % 3], i + 1, [true, false])
		m.half_seconds = 60.0
		m.knockout = true
		for t: String in db.techs:
			game.learn(t)
		var steps := 0
		var goals := 0
		var kinds := {}
		var sane := true
		while m.phase != 3 and steps < 60000:
			steps += 1
			if m.phase == 2:
				var d: Dictionary = m.decision
				kinds[d["kind"]] = true
				var en: Array = d["options"].filter(func(o: Dictionary) -> bool: return o["enabled"])
				sane = sane and not en.is_empty() and d["side"] == 0
				m.choose(en[rng.randi() % en.size()])
			else:
				if rng.randf() < 0.004:
					m.open_command()
				else:
					m.tick(1.0 / 30.0, Vector2.from_angle(rng.randf() * TAU) if rng.randf() < 0.3 else Vector2.ZERO)
			for e: Dictionary in m.events:
				if e["type"] == "goal":
					goals += 1
			m.events.clear()
			for t in 2:
				for p: Object in m.teams[t]:
					sane = sane and p.gp >= 0.0 and p.gp <= p.gp_max and p.pos.x >= 0 and p.pos.x <= 1600 and p.pos.y >= 0 and p.pos.y <= 960
		check(m.phase == 3, "partita %d finisce" % i)
		check(sane, "partita %d coerente" % i)
		check(goals == m.score[0] + m.score[1], "gol contati")
		check(m.winner() >= 0, "eliminazione diretta con vincitore")
		check(kinds.has("duel_att") and kinds.has("duel_def") and kinds.has("keeper"), "tipi di scelta %s" % [kinds.keys()])
	return true


func t_pens() -> bool:
	for i in 200:
		var m := new_sim("tigri", i + 1, [i % 2 == 0, false])
		m.knockout = true
		m.half = 2
		m.clock = 89.999
		m.tick(0.1)
		var n := 0
		while m.phase == 2 and n < 200:
			n += 1
			m.choose(m.decision["options"][n % 3])
		if m.phase != 3 or m.winner() < 0:
			check(false, "rigori %d" % i)
			return true
	check(true, "rigori")
	return true


func t_layout() -> bool:
	game.new_game()
	game.chapter = 3
	game.stage = "match"
	game.sessions = 2
	for t: String in db.techs:                       # tutte le tecniche, al grado che occupa piu' spazio
		if db.techs[t]["who"].has("leo"):
			game.learn(t)
			game.roster["leo"]["uses"][t] = 9
	for sz: Vector2i in [Vector2i(640, 360), Vector2i(800, 360), Vector2i(640, 480)]:
		for n in ["title", "hub", "squad", "training", "shop", "map", "cup", "cup_board", "cup_offer", "invite"]:
			game.cup = {} if n in ["cup", "hub"] else {"star": 2, "round": 1, "teams": ["volpi", "molo", "tigri"], "perks": ["oro"], "offer": ["fuoco", "capitano", "panini"] if n == "cup_offer" else []}
			var vp := SubViewport.new()
			vp.size = sz
			root.add_child(vp)
			var holder := Control.new()
			holder.theme = load("res://scripts/ui.gd").theme()
			holder.size = sz
			vp.add_child(holder)
			var s: Control = load("res://scripts/%s_screen.gd" % n.split("_")[0]).new()
			holder.add_child(s)
			s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			await process_frame
			await process_frame
			await process_frame
			for b: Control in s.find_children("*", "Button", true, false):
				var in_scroll := false
				var q: Node = b
				while q != s:
					q = q.get_parent()
					in_scroll = in_scroll or q is ScrollContainer
				if b.is_visible_in_tree() and not in_scroll and not Rect2(Vector2(-1, -1), Vector2(sz) + Vector2(2, 2)).encloses(b.get_global_rect()):
					check(false, "%s fuori schermo a %s: %s %s" % [n, sz, b.get("text"), b.get_global_rect()])
			if n == "squad":
				var d: Control = s.find_child("Detail", true, false)
				check(d.get_global_rect().end.x <= sz.x, "scheda del giocatore fuori schermo a %s: %s" % [sz, d.get_global_rect()])
			ok += 1
			vp.free()
	return true


func touch(at: Vector2, down: bool, idx := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	await process_frame
	await process_frame


func tap(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	await touch(at, true)
	await touch(at, false)


func is_a(n: Node, cls: String) -> bool:
	return n != null and n.get_script() != null and n.get_script().get_global_name() == cls


func press(v: Control, text: String) -> bool:
	for b: Control in v.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree() or b.is_queued_for_deletion():
			continue
		var hit: bool = b.get("text") == text
		for l: Label in b.find_children("*", "Label", true, false):
			hit = hit or l.text == text
		if hit:
			await tap(b)
			return true
	return false


## Tocchi veri sullo schermo: levetta, COMANDI, passaggio, pausa.
func t_touch() -> bool:
	game.new_game()
	game.chapter = 1
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.6).timeout
	game.tutorial_done = true
	game.flags["stile_molo"] = 1
	game.flags["regola_scatto"] = 1
	game.flags["regola_passaggio"] = 1
	game.flags["regola_cambia"] = 1
	main.play_match("molo", 2, true)
	await create_timer(1.0).timeout
	var v: Control = main._screen
	while v._busy:
		await process_frame
	var p: Object = v.sim.carrier
	var y: float = p.pos.y
	await touch(Vector2(120, 200), true)
	var dr := InputEventScreenDrag.new()
	dr.index = 0
	dr.position = root.get_final_transform() * Vector2(120, 150)
	Input.parse_input_event(dr)
	await create_timer(0.7).timeout
	check(v._joy.y < -0.8, "levetta %s" % v._joy)
	check(p.pos.y < y - 25.0, "il giocatore va dove punta il dito (%.0f)" % (p.pos.y - y))
	v.sim._duel_cd = 9.0
	await touch(v._run.get_global_rect().get_center(), true, 1)
	check(p.dash > 0.0 and not v.sim.can_dash(0) and v._joy.y < -0.8, "scatto con il secondo dito mentre si guida")
	await touch(v._run.get_global_rect().get_center(), false, 1)
	await touch(Vector2(120, 150), false)
	check(v._joy == Vector2.ZERO, "levetta rilasciata")
	for side in 2:                          # passaggio al volo: a sinistra con un colpetto, a destra appena si tocca
		v.sim._give(v.sim.teams[0][9])
		v.sim._duel_cd = 9.0
		for q: Object in v.sim.teams[0] + v.sim.teams[1]:
			q.stun = 9.0
			q.pos = Vector2(1500 if q.team == 1 else 60, 60)
		var from: Object = v.sim.carrier
		var to: Object = v.sim.teams[0][8]
		from.pos = Vector2(800, 480)
		to.pos = from.pos + Vector2(-150 if side == 0 else 150, 40)
		v.sim.ball = from.pos
		await create_timer(0.5).timeout
		v.sim._duel_cd = 9.0
		var at: Vector2 = to.pos + v._world.position + Vector2(0, -16)
		check(v._mates.any(func(m: Dictionary) -> bool: return m["p"] == to), "compagno segnato")
		await touch(at, true)
		await touch(at, false)
		check(v.sim.carrier != from and (v.sim._flight.get("to") == to or v.sim.carrier == to), "passaggio al volo %d" % side)
		check(not v._busy, "l'azione non si ferma")
		await create_timer(0.6).timeout
		check(v.sim.carrier == to, "arriva %d" % side)
	for q: Object in v.sim.teams[0]:
		q.stun = 0.0
	v.sim._give(v.sim.teams[1][9])
	v.sim.carrier.pos = Vector2(800, 480)
	v.sim.ball = Vector2(800, 480)
	for i in 3:
		v.sim.teams[0][7 + i].pos = Vector2(500 + i * 60, 480 + i * 60)
	v.sim._duel_cd = 9.0
	await create_timer(0.4).timeout
	var was: Object = v.sim.active_def
	check(was != null and v._swap.visible and not v._cmd.visible, "in difesa c'e' CAMBIA")
	await touch(v._swap.get_global_rect().get_center(), true)
	await touch(v._swap.get_global_rect().get_center(), false)
	var now: Object = v.sim.active_def
	check(now != null and now != was, "cambia difensore")
	for q: Object in v.sim.teams[0]:
		if q != now and q.role != "GK" and v._view().grow(-60).has_point(q.pos):
			var spot: Vector2 = q.pos + v._world.position + Vector2(0, -16)
			await touch(spot, true)
			await touch(spot, false)
			check(v.sim.active_def != now, "si prende chi si tocca")
			break
	v.sim._give(v.sim.teams[0][9])
	v.sim._duel_cd = 9.0
	v.sim._duel_cd = 9.0
	check(await press(v, "II"), "pausa")
	check(await press(v, "Riprendi"), "riprendi")
	check(not v._busy, "si riparte dopo la pausa")
	check(await press(v, "II") and await press(v, "Cambi (3)"), "apre i cambi")
	check(await press(v, "Nico  Att") and await press(v, "Febo  Att") and await press(v, "CAMBIA") and await press(v, "Fatto"), "cambio con i tocchi")
	while v._busy:
		await process_frame
	check(v.sim.by_id(0, "febo") != null and v.sim.by_id(0, "nico") == null and v._spr.size() == 22 and v._spr.has(v.sim.by_id(0, "febo")), "Febo in campo al posto di Nico")
	await process_frame
	await process_frame
	p = v.sim.carrier
	v.sim._duel_cd = 9.0
	check(await press(v, "COMANDI"), "pulsante comandi")
	await create_timer(0.3).timeout
	check(v.sim.phase == 2, "menu aperto")
	check(await press(v, "Passaggio"), "sceglie passaggio")
	await create_timer(0.1).timeout
	check(await press(v, "PASSA"), "conferma passaggio")
	await create_timer(0.1).timeout
	check(v.sim.carrier == null or v.sim.carrier != p, "palla passata")
	main.queue_free()
	await process_frame
	return true


## Cammina con la levetta, parla con il pulsante, cambia zona.
func t_map() -> bool:
	game.new_game()
	game.step = 1
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.6).timeout
	main.hub()
	await create_timer(0.8).timeout
	var m: Control = main._screen
	check(is_a(m, "MapScreen"), "si torna alla mappa")
	var y: float = m.me.position.y
	await touch(Vector2(120, 200), true)
	var dr := InputEventScreenDrag.new()
	dr.position = root.get_final_transform() * Vector2(120, 250)
	Input.parse_input_event(dr)
	await create_timer(0.5).timeout
	check(m.me.position.y > y + 30, "Leo cammina (%.0f)" % (m.me.position.y - y))
	await touch(Vector2(120, 250), false)
	m.me.position = Vector2(330, 455)
	await process_frame
	await process_frame
	check(m._act.visible, "pulsante PARLA vicino alla nonna")
	await touch(Vector2(560, 300), true)
	await touch(Vector2(560, 300), false)
	check(m._busy, "dialogo aperto")
	var t0 := Time.get_ticks_msec()
	while m._busy and Time.get_ticks_msec() - t0 < 6000:
		await process_frame
		for c in m.get_children():
			if is_a(c, "StoryScreen"):
				c.advance()
	check(not m._busy and m._hud.visible, "dialogo chiuso")
	m.me.position = Vector2(640, 20)
	m._joy = Vector2.UP
	await create_timer(0.9).timeout
	m._joy = Vector2.ZERO
	check(game.area == "scuola", "la strada a nord porta a scuola (%s)" % game.area)
	check(await press(m, "Diario") and m.has_node("Diary") and await press(m, "Chiudi"), "diario")
	check(await press(m, "Menu"), "menu")
	await create_timer(0.8).timeout
	check(is_a(main._screen, "HubScreen") and await press(main._screen, "TORNA ALLA MAPPA"), "dal menu alla mappa")
	await create_timer(0.8).timeout
	check(is_a(main._screen, "MapScreen") and game.area == "scuola", "posizione conservata")
	main.queue_free()
	await process_frame
	return true


## Scelte, effetti, "Salta" e salvataggio delle scelte.
func t_choices() -> bool:
	game.new_game()
	var lines := ["|normal|Uno.", {"ask": "leo|happy|Due?", "opts": [{"t": "A", "then": ["!stat:leo:tir:2", "!flag:prova", "leo|happy|A."]}, {"t": "B", "then": ["!bond:nico:1"]}]}, "!sessions:2", "|normal|Fine."]
	for k in 2:
		var s: Control = load("res://scripts/story_screen.gd").new()
		s.overlay = true
		s.setup(lines)
		root.add_child(s)
		await process_frame
		s.skip()
		await process_frame
		await process_frame
		check(s.choosing(), "Salta si ferma alla scelta")
		check(not game.flags.has("prova") or k == 1, "effetti solo alla fine")
		s.choose(k)
		s.skip()
		check(s._over, "scena finita")
		s.queue_free()
	check(int(game.roster["leo"]["bonus"].get("tir", 0)) == 2 and game.num("i_nico") == 1 and game.sessions == 4, "effetti applicati una volta")
	check(lines.size() == 4, "i dati della storia non cambiano")
	check(game.cond("prova&!altro|ch>=3") and not game.cond("ch>=1") and game.cond("ch<1&sessions=0"), "condizioni")
	game.chapter = 5
	game.step = 2
	check(not game.roster.has("riccardo"), "Riccardo non ancora in squadra")
	game.fx_apply(["!stat:riccardo:pas:2", "!flag:riccardo"])
	check(game.roster.has("riccardo") and int(game.roster["riccardo"]["bonus"].get("pas", 0)) == 2, "Riccardo entra con il bonus")
	var d: Variant = JSON.parse_string(JSON.stringify(game.to_dict()))
	check(game.from_dict(d) and game.num("prova") == 1 and game.step == 2 and game.roster.has("riccardo"), "scelte salvate")
	game.new_game()
	return true


## In ogni momento della storia si puo' arrivare a piedi da chiunque, a ogni cosa e a ogni uscita.
func t_reach() -> bool:
	var cls: GDScript = load("res://scripts/map_screen.gd")
	game.new_game()
	var places := {}
	for c in db.chapters.size() + 1:
		game.chapter = c
		var n: int = db.chapters[c]["steps"].size() + 1 if c < db.chapters.size() else 1
		for st in n:
			game.step = st
			if c > 5 or c == 5 and st > 2:
				game.flags["riccardo"] = 1
			var now: Dictionary = game.now()
			if now.has("area"):
				for a: String in db.map:
					if a == now["area"] or (a == "isola" and not game.away()):
						continue
					check(not cls.route(a, now["area"]).is_empty(), "strada da %s a %s (cap. %d, tappa %d)" % [a, now["area"], c + 1, st])
			for a: String in db.map:
				game.area = a
				var m: Control = cls.new()
				m.size = Vector2(640, 360)
				root.add_child(m)
				var e: Dictionary = db.map[a]["exits"][0]
				var from: Vector2 = {"paese": Vector2(640, 850), "scuola": Vector2(640, 850), "porto": Vector2(640, 60), "isola": Vector2(640, 770), "casa": Vector2(240, 270), "spogliatoio": Vector2(240, 270)}[a]
				var seen := flood(m, from)
				var near := func(p: Vector2, r: float) -> bool:
					for q: Vector2i in seen:
						if Vector2(q * 8).distance_to(p) < r:
							return true
					return false
				for w: Object in m.people:
					check(near.call(w.position, 36.0), "raggiungere %s in %s (cap. %d, tappa %d)" % [w.id, a, c + 1, st])
				for t: Dictionary in m._things:
					check(near.call(t["pos"], 40.0), "raggiungere %s %s" % [t["label"], a])
				for k: String in m._figs:
					check(near.call(m._figs[k].position, 14.0), "raggiungere %s %s" % [k, a])
				for x: Dictionary in db.map[a]["exits"]:
					var r: Rect2 = cls._rect(x["r"])
					check(seen.keys().any(func(q: Vector2i) -> bool: return r.has_point(Vector2(q * 8))), "uscita verso %s da %s" % [x["to"], a])
				m.free()
		await process_frame
	game.new_game()
	return true


## Ogni incarico si finisce anche se lo si riprende a storia conclusa; quelli della nazionale anche subito.
func t_quests() -> bool:
	var last: int = db.chapters.size()
	for q: Dictionary in db.world["quests"]:
		if q["done"].begins_with("rec_") or q["done"] == "sogno":       # si fanno vincendo una partita
			continue
		var offers := 0
		for c in last + 1:
			for later in 2:
				game.new_game()
				for i in c:                       # la storia gia' vissuta, con le prime risposte
					for st: Dictionary in db.chapters[i]["steps"]:
						hear(st["lines"])
				game.chapter = c
				game.step = 0 if c == last else db.chapters[c]["steps"].size()
				if not around(q["if"]):
					continue
				offers += 1
				if later:
					game.chapter = last
					game.step = 0
				elif c < game.NATIONAL:               # qualcuno arriva solo nei capitoli dopo
					continue
				game.flags["figurine"] = db.world["figurine"].size()
				check(around(q["done"]), "%s: accettato al capitolo %d, finito al %d" % [q["name"], c + 1, game.chapter + 1])
		check(offers > 0, "nessuno propone: " + q["name"])
	game.new_game()
	return true


## Parla con tutti finche' succede qualcosa di nuovo; vero appena la condizione e' soddisfatta.
func around(goal: String) -> bool:
	var cls: GDScript = load("res://scripts/map_screen.gd")
	for turn in 12:
		if game.cond(goal):
			return true
		for p: Dictionary in db.world["people"]:
			if p["at"].any(func(a: Dictionary) -> bool: return game.cond(a.get("if", ""))) and cls.tells_new(cls.lines_for(p["id"])):
				hear(cls.lines_for(p["id"]))
				if game.cond(goal):
					return true
		for t: Dictionary in db.world["things"]:
			if game.cond(t.get("if", "")) and cls.tells_new(t.get("lines", [])):
				hear(t["lines"])
	return game.cond(goal)


func hear(lines: Array) -> void:
	for l: Variant in lines:
		if l is String:
			if l.begins_with("!"):
				game.fx_apply([l])
		elif l.has("opts"):
			hear(l["opts"][0]["then"])
		elif l.has("drill"):
			hear(l["good"])
		else:
			hear(l["then"] if game.cond(l["if"]) else l["else"])


func flood(m: Control, from: Vector2) -> Dictionary:
	var solid: Array = m._solids.duplicate()
	for w: Object in m.people:
		if not w.patrol:
			solid.append(w.body())
	var a := Vector2i(from / 8)
	var seen := {a: true}
	var todo: Array[Vector2i] = [a]
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var z := q + d
			var p := Vector2(z * 8)
			if seen.has(z) or p.x < 8 or p.x > m._map["w"] - 8 or p.y < -12 or p.y > m._map["h"] + 12:
				continue
			var f: Rect2 = m._feet(p)
			var hit := false
			for r: Rect2 in solid:
				if r.intersects(f):
					hit = true
					break
			if not hit:
				seen[z] = true
				todo.append(z)
	return seen


## Intervallo senza scelte automatiche: storia, poi cambi, poi si riparte.
func t_halftime() -> bool:
	game.new_game()
	game.chapter = 4
	game.stage = "match"
	game.tutorial_done = true
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.6).timeout
	game.flags["stile_falco"] = 1
	game.flags["regola_scatto"] = 1
	game.flags["regola_passaggio"] = 1
	game.flags["regola_cambia"] = 1
	main.play_match("falco", 12, false)
	await create_timer(1.0).timeout
	var v: Control = main._screen
	while v._busy:
		await process_frame
	v.sim.clock = 44.999
	v.sim._duel_cd = 9.0
	var t0 := Time.get_ticks_msec()
	while not is_a(v._panel, "SubsPanel") and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
		for c in v.get_children():
			if is_a(c, "StoryScreen") and not c.is_queued_for_deletion():
				c.advance()
	check(is_a(v._panel, "SubsPanel"), "cambi proposti all'intervallo")
	check("supernova" in v.sim.by_id(0, "leo").techs, "tecnica dell'intervallo subito in campo")
	await create_timer(0.2).timeout
	check(await press(v, "Fatto"), "chiude i cambi")
	t0 = Time.get_ticks_msec()
	while v._busy and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	check(not v._busy and v.sim.half == 2, "secondo tempo")
	main.queue_free()
	await process_frame
	return true


## Gioca tutta la storia dalle schermate vere, con scelte automatiche.
func t_story() -> bool:
	game.new_game()
	game.options["half"] = 0
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var seen := {}
	var t0 := Time.get_ticks_msec()
	main._screen = null
	await create_timer(0.8, true, false, true).timeout
	main.story()
	var fixed := {}
	while not game.finished() and Time.get_ticks_msec() - t0 < 420000:
		Engine.time_scale = 60.0
		await process_frame
		if main._busy or not is_instance_valid(main._screen):
			continue
		var s: Control = main._screen
		var n: String = s.get_script().get_global_name()
		seen[n] = true
		if n == "StoryScreen":
			if s.stage:                       # un minigioco si salta, il successivo si gioca
				seen["drill"] = int(seen.get("drill", 0)) + 1
				if seen["drill"] % 2:
					s.stage.leave()
				else:
					s.stage.game.finish()
					while s.stage:
						await process_frame
			elif s.choosing():
				s.choose(game.num("scelte") % s._opts.size())
				game.flags["scelte"] = game.num("scelte") + 1
			s.advance()
		elif n == "MapScreen":
			main.story()
		elif n == "ResultScreen":
			s.back()
		elif n == "MatchView":
			s.autoplay = true
			for b in s.get_children():       # un suggerimento aperto prima di autoplay aspetta un tocco
				if b is Button:
					b.pressed.emit()
			if not fixed.has(s.get_instance_id()):        # partita accorciata e vinta
				fixed[s.get_instance_id()] = true
				s.sim.half_seconds = 14.0
			if s.sim.half == 2 and s.sim.score[0] <= s.sim.score[1]:
				s.sim.score[0] = s.sim.score[1] + 1
	Engine.time_scale = 1.0
	check(game.finished(), "storia completata (capitolo %d)" % game.chapter)
	check(int(seen.get("drill", 0)) >= 13, "minigiochi nella storia: %d" % seen.get("drill", 0))
	for t in ["tiro_cometa", "cometa_gemella", "supernova", "cometa_due_mari", "prisma_aurora"]:
		check(t in game.roster["leo"]["techs"], "imparata " + t)
	for x: Array in [["tancredi", "zanna_mare"], ["lara", "volpe_ghiaccio"], ["saverio", "muro_due_mari"]]:
		check(game.roster.has(x[0]) and x[1] in game.roster[x[0]]["techs"], "%s con %s" % x)
	check(seen.has("MatchView") and seen.has("ResultScreen") and seen.has("MapScreen") and game.roster.has("riccardo"), "schermate viste %s" % [seen.keys()])
	print("  storia completa in %d s, vittorie %d" % [(Time.get_ticks_msec() - t0) / 1000, game.wins])
	main.queue_free()
	await process_frame
	return true


## La nazionale: chi c'e', con che divisa, e come si convincono gli altri a entrare.
func t_guide() -> bool:
	var g: Control = load("res://scripts/guide_panel.gd").new()
	root.add_child(g)
	await process_frame
	for i in db.guide.size():
		g.open(i)
		await process_frame
		check(g._text.get_child_count() == db.guide[i]["x"].size() + 1, "argomento " + db.guide[i]["t"])
		check(g._text.get_combined_minimum_size().x <= g._sc.size.x, "larghezza " + db.guide[i]["t"])
	g.back()
	await process_frame
	check(not is_instance_valid(g), "si chiude")
	return true


func t_slots() -> bool:
	for i in game.SLOTS:
		game.erase(i)
	check(not game.any_save() and game.free_slot() == 0, "nessuna partita")
	game.options["diffs"] = []
	for i in game.SLOTS:
		game.use_slot(i)
		game.options["difficulty"] = i
		game.save_options()
		game.new_game()
		game.chapter = [2, 9, db.chapters.size()][i]
		game.wins = i + 3
		game.season = i + 1
		game.save_game()
	check(game.free_slot() == -1, "posti finiti")
	for i in game.SLOTS:
		game.use_slot(i)
		check(game.load_game() and game.wins == i + 3 and game.chapter == [2, 9, db.chapters.size()][i], "partita %d separata" % i)
		check(game.options["difficulty"] == i, "difficolta' della partita %d" % i)
		check(game.summary(i)["wins"] == i + 3, "riassunto %d" % i)
	# l'ultimo file si rovina: torna quello prima
	game.use_slot(1)
	game.load_game()
	game.coins = 77
	game.save_game()
	game.coins = 99
	game.save_game()
	var f := FileAccess.open(game.slot_path(1), FileAccess.WRITE)
	f.store_string("{rotto")
	f.close()
	check(game.load_game() and game.coins == 77, "copia di riserva")
	DirAccess.remove_absolute(game.slot_path(1) + ".bak")
	check(game.summary(1).has("broken") and not game.load_game(), "rovinata senza copia")
	for sz: Vector2i in [Vector2i(640, 360), Vector2i(800, 360)]:
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var holder := Control.new()
		holder.theme = load("res://scripts/ui.gd").theme()
		holder.size = sz
		vp.add_child(holder)
		var p: Control = load("res://scripts/slots_panel.gd").new()
		holder.add_child(p)
		for n in 3:
			await process_frame
		var bs := p.find_children("*", "Button", true, false)
		check(bs.size() == 6, "pulsanti delle partite")
		for b: Control in bs:
			check(Rect2(Vector2.ZERO, sz).encloses(b.get_global_rect()), "pulsante fuori schermo %s" % b.get_global_rect())
		vp.free()
	game.erase(1)
	check(game.free_slot() == 1 and game.has_save(0) and game.has_save(2), "cancellata solo una")
	var c := ConfigFile.new()                  # opzioni di una versione con una partita sola
	c.set_value("opzioni", "difficulty", 2)
	c.save("user://options.cfg")
	game.options["diffs"] = []
	game.options["slot"] = 0
	game.load_options()
	game.use_slot(1)
	game.use_slot(0)
	check(game.options["difficulty"] == 2, "difficolta' vecchia conservata")
	for i in game.SLOTS:
		game.erase(i)
	game.options["diffs"] = []
	game.use_slot(0)
	game.new_game()
	return true


## Ogni suono chiamato dal codice e dalla storia esiste; le due tracce di una partita durano uguale.
func t_audio() -> bool:
	var snd: Node = root.get_node("Snd")
	var rx := RegEx.create_from_string("Snd\\.(music|play)\\((.*)")
	var word := RegEx.create_from_string("\"([a-z_0-9]+)\"")
	var n := 0
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd"):
			continue
		for m in rx.search_all(FileAccess.get_file_as_string("res://scripts/" + f)):
			for w in word.search_all(m.get_string(2)):
				var k := w.get_string(1)
				if k in ["music", "id", "new", "round"] or db.teams.has(k):
					continue
				n += 1
				check(ResourceLoader.exists("res://assets/audio/%s_%s.ogg" % ["mus" if m.get_string(1) == "music" else "sfx", k]), "suono %s in %s" % [k, f])
	check(n > 50, "suoni trovati %d" % n)
	for w in RegEx.create_from_string("@mus:([a-z_]+)").search_all(FileAccess.get_file_as_string("res://data/story.json")):
		check(ResourceLoader.exists("res://assets/audio/mus_%s.ogg" % w.get_string(1)), "musica " + w.get_string(1))
	for k in ["match", "boss", "world", "dream"]:
		snd.music(k)
		check(snd._mix != null and absf(snd._mix.get_sync_stream(0).get_length() - snd._mix.get_sync_stream(1).get_length()) < 0.002, "due tracce uguali " + k)
		var cold: float = snd._mix.get_sync_stream_volume(1)
		snd.heat(1.0)
		for i in 40:
			snd._process(0.05)
		check(cold < -60.0 and snd._mix.get_sync_stream_volume(1) > -0.1, "la traccia calda sale " + k)
	snd.music("town")
	check(snd._mix == null and snd._heat == 0.0, "fuori dalla partita una traccia sola")
	snd.music("")
	return true


## Sfida del giorno: regole, premi, giorni di fila, partite intere con ogni regola.
## Una partita fotografata a meta' e ripresa deve continuare identica all'originale.
func t_held() -> bool:
	var Held: GDScript = load("res://scripts/held.gd")
	var setup: GDScript = load("res://scripts/match_setup.gd")
	var Sim: GDScript = load("res://scripts/match_sim.gd")
	game.new_game()
	game.chapter = 6
	game.recruit()
	for n in 6:
		var a: Object = Sim.new()
		a.setup(setup.ours(), setup.enemy("volpi", 8), 40 + n)
		a.set_weather(["sereno", "vento", "neve"][n % 3])
		_advance(a, 10.0 + n * 13.0)
		if a.subs_left(0) > 0:
			a.substitute(a.teams[0][5], a.bench[0].filter(func(p: Object) -> bool: return db.people[p.id]["role"] != "GK")[0])
		var s: Dictionary = bytes_to_var(var_to_bytes(a.freeze()))
		check(not s.is_empty(), "fotografia al %d'" % a.clock)
		var b: Object = Sim.new()
		b.setup(setup.ours(), setup.enemy("volpi", 8), 999)
		b.thaw(s)
		check(b.score == a.score and b.clock == a.clock and b.off[0].size() == 1 and b.weather == a.weather and b.carrier.id == a.carrier.id, "ripresa uguale")
		for m: Object in [a, b]:
			m.active_def = null
			_advance(m, 88.0)
		check(a.score == b.score and a.shots == b.shots and is_equal_approx(a.clock, b.clock) and a.stats == b.stats, "continua uguale (%s, %s)" % [a.score, b.score])
	# dall'inizio alla fine attraverso la schermata
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	load("res://scripts/versus.gd").skip = true
	for kind: String in ["match", "cup", "daily", "dream"]:
		game.new_game()
		game.chapter = db.chapters.size() if kind == "dream" else 7
		game.recruit()
		game.tutorial_done = true
		if kind == "cup":
			load("res://scripts/cup.gd").start(1)
		main.callv({"match": "play_match", "cup": "play_cup", "daily": "play_daily", "dream": "play_dream"}[kind], ["volpi", 9, true] if kind == "match" else [])
		await _until(func() -> bool: return not main._busy and is_a(main._screen, "MatchView"))
		var v: Object = main._screen
		var today: String = v.sim.rule
		if today == "golden":            # un gol chiuderebbe la partita prima della fotografia
			v.sim.rule = ""
		_advance(v.sim, 20.0 if v.sim.half == 1 else 60.0)
		v.sim.rule = today
		v.sim.score[0] = 3
		v.sim.events.clear()
		main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		if v.sim.rule == "rigori":
			check(Held.read().is_empty(), "ai rigori non si salva")
			main.title()
		else:
			var at: float = v.sim.clock
			var rule: String = v.sim.rule
			check(FileAccess.file_exists(Held.path()), "%s: scritta" % kind)
			main.title()
			await _until(func() -> bool: return not main._busy and is_a(main._screen, "TitleScreen"))
			main._screen._continue()
			await process_frame
			var ask: Object = main._screen._panel
			check(is_a(ask, "ConfirmPanel") and "3 - " in ask.text, "%s: chiede" % kind)
			ask.yes.emit()
			await _until(func() -> bool: return not main._busy and is_a(main._screen, "MatchView"))
			var w: Object = main._screen
			check(w.sim.score[0] == 3 and is_equal_approx(w.sim.clock, at) and w.ticket["kind"] == kind and w.sim.rule == rule, "%s: ripresa" % kind)
			w._quit = true
			w.finished.emit(null)
			check(not FileAccess.file_exists(Held.path()), "%s: finita, via il file" % kind)
		await _until(func() -> bool: return not main._busy and not is_a(main._screen, "MatchView"))
	var big: Object = new_sim("volpi", 5, [true, false])
	var t0 := Time.get_ticks_usec()
	for i in 100:
		big.freeze()
	print("  una fotografia: %.2f ms" % ((Time.get_ticks_usec() - t0) / 100000.0))
	# un salvataggio andato avanti, o un file rovinato, non riprende niente
	for bad in 2:
		Held.write({"kind": "match", "state": {"sim": {}}})
		check(not Held.read().is_empty(), "valida")
		if bad == 0:
			game.wins += 1
		else:
			var f := FileAccess.open(Held.path(), FileAccess.WRITE)
			f.store_string("{}")
			f.close()
		check(Held.read().is_empty() and not FileAccess.file_exists(Held.path()), "scartata")
	main.queue_free()
	await process_frame
	return true


## Il tocco a tempo: giudizi, tocco vero sullo schermo, effetto sulla scelta.
func t_timing() -> bool:
	var Ring: GDScript = load("res://scripts/timing_ring.gd")
	for x: Array in [[0.0, "perfect"], [-0.06, "perfect"], [0.12, "good"], [-0.15, "good"], [-0.3, "early"], [0.3, "late"]]:
		check(Ring.grade(x[0]) == x[1], "scarto %s" % x[0])
	check(Ring.gain("early") == 1.0 and Ring.gain("late") == 1.0, "sbagliare non toglie niente")
	for x: Array in [[0.0, 1.12], [-0.5, 1.0], [99.0, 1.0]]:      # a tempo, presto, mai
		var r: Control = Ring.new()
		r.who = "leo"
		root.add_child(r)
		var got := [0.0]
		r.done.connect(func(k: float) -> void: got[0] = k)
		if x[0] < 10.0:
			r._t = Ring.WAIT + r.close + x[0]
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = true
			r._gui_input(e)
			r._gui_input(e)
		for i in 60:
			if is_instance_valid(r) and not r.is_queued_for_deletion():
				r._process(0.05)
		check(is_equal_approx(got[0], x[1]), "tocco %s: %s" % [x[0], got[0]])
		await process_frame
		check(not is_instance_valid(r), "si toglie")
	return true


## Lo scatto: corre di piu', stanca, poi deve riprendere fiato; dopo una fotografia continua.
func t_dash() -> bool:
	game.new_game()
	var far := []
	for quick: bool in [false, true]:
		var m := new_sim("tigri", 3, [true, true])
		m._duel_cd = 99.0
		var p: Object = m.carrier
		var x: float = p.pos.x
		var f: float = p.fresh
		if quick:
			m.start_dash(0)
			check(p.dash > 0.0 and p.fresh < f and not m.can_dash(0), "parte")
			m.start_dash(1)
			check(m.dash_cd[1] == 0.0 or m.active_def != null, "chi non ha nessuno non scatta")
		for i in 20:
			m.tick(0.05, Vector2(1, 0))
		far.append(p.pos.x - x)
		if quick:
			var b := new_sim("tigri", 3, [true, true])
			b.thaw(m.freeze())
			check(is_equal_approx(b.carrier.dash, p.dash) and b.dash_cd == m.dash_cd, "nella fotografia")
			for i in 100:
				m._duel_cd = 9.0
				m.dash_cd[0] = maxf(0.0, m.dash_cd[0] - 0.05)
			check(m.can_dash(0), "dopo il riposo si riparte")
			p.fresh = 0.1
			check(not m.can_dash(0), "sfinito non scatta")
	check(far[1] > far[0] * 1.3, "piu' veloce %s" % [far])
	return true


## Battute: ognuno esiste, ogni capitano ha le sue, i fumetti sono piccoli, e nessuno parla da fuori.
func t_banter() -> bool:
	var sc: GDScript = load("res://scripts/banter.gd")
	game.new_game()
	for who: String in db.banter:
		check(db.people.has(who), "chi e' %s" % who)
	for t: String in db.teams:
		var foe: Dictionary = db.teams[t]
		if db.styles.has(t) or t == "sogno":
			var star: String = foe.get("star", foe["players"][9]["id"])
			for k in ["start", "goal", "hurt", "late"]:
				check(not sc.lines(star, k).is_empty(), "%s: %s" % [star, k])
	var sim := new_sim("lupi", 5, [true, false])
	var holder := Control.new()
	holder.theme = load("res://scripts/ui.gd").theme()
	root.add_child(holder)
	var b: Control = sc.new(sim, "lup4")
	holder.add_child(b)
	b.play(0.1)
	check(b._l.text == db.banter["lup4"]["start"][0] and b.modulate.a == 0.0 or b._left > 0.0, "apre il capitano")
	for who: String in db.banter:
		for k: String in db.banter[who]:
			for x: String in db.banter[who][k]:
				b._l.text = x
				b.reset_size()
				check(b.size.x <= 250 and b.size.y <= 80, "fumetto grande (%s): %s" % [b.size, x])
	b._queue.clear()
	b._left = 0.0
	sim.score[0] = 1
	b.hear({"type": "goal", "team": 0, "p": sim.by_id(0, "leo"), "minute": 5})
	check(b._queue == [["leo", "goal"], ["lup4", "hurt"]], "gol nostro: %s" % [b._queue])
	b.play(0.1)
	b.play(0.1)
	check(b.modulate.a > 0.9 and b._l.text in db.banter["leo"]["goal"], "si vede")
	b._queue.clear()
	sim.clock = 80.0
	sim.score = [0, 1]
	b.play(0.1)
	check(b._queue.size() == 1 and b._queue[0][1] == "late" and sim.by_id(0, b._queue[0][0]) != null, "nel finale parla chi perde")
	holder.free()
	return true


## Assist: conta solo l'ultimo passaggio a chi segna, e non se nel frattempo la palla e' passata ad altri.
func t_assist() -> bool:
	game.new_game()
	var m := new_sim("tigri", 3, [true, false])
	var nico: Object = m.by_id(0, "nico")
	var leo: Object = m.by_id(0, "leo")
	for lost: bool in [false, true]:
		m._give(nico)
		leo.pos = Vector2(600, 480)
		m._flight = {"a": nico.pos, "b": leo.pos, "t": 0.0, "dur": 0.1, "arc": 0.0, "to": leo, "team": 0, "kind": "pass", "by": "nico"}
		m.phase = 1
		m.carrier = null
		for i in 5:
			if m.phase == 1:
				m._tick_flight(0.05)
		check(m.carrier == leo and m.fed == ["leo", "nico"], "passaggio ricordato %s" % [m.fed])
		if lost:
			m._give(m.teams[1][5])
			m._give(leo)
		m.events.clear()
		var n: int = m.score[0]
		for i in 200:
			if m.score[0] > n:
				break
			m._shot = {"p": leo, "o": m.opt(leo, "shot"), "pw": 9999.0, "aerial": false}
			m._finish_shot(m.opt(m.keeper(1), "save"))
		var g: Array = m.events.filter(func(e: Dictionary) -> bool: return e["type"] == "goal")
		check(g.size() == 1 and g[0]["assist"] == (null if lost else nico), "assist nel gol")
	check(nico.assists == 1 and leo.goals == 2, "conteggio")
	return true


## Traguardi: si contano, si ritirano una volta sola, restano nel salvataggio e nella nuova stagione.
func t_awards() -> bool:
	var A: GDScript = load("res://scripts/awards.gd")
	game.new_game()
	for a: Array in A.LIST:
		check(A.value(a[0]) >= 0 and a[3][0] < a[3][1] and a[3][1] < a[3][2], "gradini di " + a[0])
		check(not "%" in a[2] % 5, "testo di " + a[0])
	check(A.LIST.filter(func(a: Array) -> bool: return a[0] == "cards")[0][3][2] <= load("res://scripts/cards.gd").teams().size() * 11, "carte abbastanza")
	check(A.LIST.filter(func(a: Array) -> bool: return a[0] == "quests")[0][3][2] <= db.world["quests"].size(), "incarichi abbastanza")
	check(A.waiting() == 0, "all'inizio niente")
	var m := new_sim("tigri", 3, [true, false])
	m.score = [4, 0]
	m.by_id(0, "leo").goals = 3
	m.by_id(0, "nico").assists = 5
	m.keeper(0).saves = 11
	m.feats["perfect"] = 6
	A.count(m)
	check(game.tally["hat"] == 1 and game.tally["clean"] == 1 and game.tally["big"] == 1, "conti %s" % game.tally)
	check(A.waiting() == 4, "da ritirare %d" % A.waiting())
	var saves: Array = A.LIST.filter(func(a: Array) -> bool: return a[0] == "saves")[0]
	game.tally["saves"] = 70
	var c: int = game.coins
	check(A.claim(saves) == 140 and game.coins == c + 140, "due gradini insieme")
	check(A.claim(saves) == 0 and game.coins == c + 140, "una volta sola")
	var d: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.new_game()
	check(game.from_dict(d) and game.tally["saves"] == 70 and A.taken("saves") == 2, "nel salvataggio")
	game.new_season()
	check(A.taken("saves") == 2 and game.tally["saves"] == 70, "nella nuova stagione")
	var s: Control = load("res://scripts/album_screen.gd").new()
	s.theme = load("res://scripts/ui.gd").theme()
	root.add_child(s)
	s.size = Vector2(640, 360)
	s._set_tab(3)
	await process_frame
	await process_frame
	check(s._body.get_combined_minimum_size().x <= 640, "larghezza %d" % s._body.get_combined_minimum_size().x)
	check(await press(s, "Ritira"), "pulsante")
	check(A.waiting() == 2, "ne resta uno in meno: %d" % A.waiting())
	s._set_tab(0)
	s.queue_free()
	await process_frame
	game.new_game()
	return true


## Segni sul campo: nascono, spariscono, restano pochi e non cambiano la partita.
func t_fieldfx() -> bool:
	game.new_game()
	for w: String in db.weather:
		var ends: Array = []
		for on: bool in [false, true]:
			var m := new_sim("tigri", 3, [false, false])
			m.set_weather(w)
			var fx: Node2D = load("res://scripts/field_fx.gd").new(m)
			fx.view = Rect2(0, 0, 1600, 960)
			var most := 0
			var trail := 0
			for i in 400:
				m.tick(0.05)
				m.events.clear()
				if on:
					fx.step(0.05)
					most = maxi(most, fx.bits.size())
					trail = maxi(trail, fx.trail.size())
			ends.append([m.score.duplicate(), m.ball])
			if on:
				check(most > 5 and most <= fx.MANY and fx.prints.size() <= fx.MANY, "%s: pezzetti %d" % [w, most])
				check(trail > 3 and trail <= 17, "scia %d" % trail)
				check((fx.prints.size() > 0) == (w == "neve"), "impronte solo sulla neve")
			fx.air.free()
			fx.free()
		check(ends[0] == ends[1], "stessa partita con e senza: " + w)
	return true


## Duelli di corsa: solo lontano dalle porte, senza domande ne' tecniche; vicino si sceglie ancora.
func t_onrun() -> bool:
	game.new_game()
	var far := 0
	var near := 0
	for on: bool in [false, true]:
		for n in 6:
			var m := new_sim("tigri", 50 + n, [true, false])
			m.on_run = on
			var last: Array = []
			while m.phase != m.Phase.DONE:
				if m.phase == m.Phase.DECIDE:
					var dc: Dictionary = m.decision
					if dc["kind"] in ["duel_att", "duel_def"]:
						var a: Object = dc["actor"] if dc["kind"] == "duel_att" else dc["foe"]
						check(not m.far_duel(a), "vicino alle porte si sceglie")
						near += int(on)
					var en: Array = dc["options"].filter(func(o: Dictionary) -> bool: return o["enabled"])
					m.choose(en[m.rng.randi() % en.size()])
				else:
					m.tick(0.05)
				for e: Dictionary in m.events:
					if e.get("run", false):
						far += 1
						check(on, "di corsa solo se acceso")
						check(e["ao"]["tech"] == "" and e["dop"]["tech"] == "" and not e["shot"], "di corsa niente tecniche")
						last.append(e["win"])
				m.events.clear()
			check(not on or (true in last and false in last), "si vince e si perde")
	check(far > 60 and near > 60, "di corsa %d, scelti %d" % [far, near])
	# chi e' ammonito non rischia il contrasto
	var s := new_sim("tigri", 3, [true, false])
	s.on_run = true
	for i in 30:
		var a: Object = s.teams[1][9]
		var d: Object = s.teams[0][5]
		s._give(a)
		a.pos = Vector2(800, 480)
		d.pos = Vector2(790, 480)
		d.yellow = 1
		s.events.clear()
		s._begin_duel(a, d)
		var ev: Array = s.events.filter(func(e: Dictionary) -> bool: return e["type"] == "duel")
		check(ev.size() == 1 and ev[0]["dop"]["type"] == "intercept", "ammonito: intercetto")
		s.phase = s.Phase.RUN
	return true


## Nella schermata il duello di corsa non toglie il dito dalla levetta e non apre pannelli.
func t_runview() -> bool:
	game.new_game()
	game.chapter = 1
	game.tutorial_done = true
	for k: String in ["stile_tigri", "regola_scatto", "regola_corsa", "regola_passaggio", "regola_cambia"]:
		game.flags[k] = 1
	for w: String in db.weather:           # il tempo e' a caso: nessuna spiegazione in mezzo
		game.flags["meteo_" + w] = 1
	load("res://scripts/versus.gd").skip = true
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	main.play_match("tigri", 5, true)
	await _within(func() -> bool: return not main._busy and is_a(main._screen, "MatchView") and not main._screen._busy)
	var v: Control = main._screen
	v.sim.style[1] = v.sim.style[1].merged({"rough": -1.0}, true)      # un fallo aprirebbe la punizione
	for on: bool in [true, false]:
		game.options["run_duels"] = on
		var a: Object = v.sim.teams[0][9]
		var d: Object = v.sim.teams[1][5]
		for q: Object in v.sim.teams[0] + v.sim.teams[1]:
			q.stun = 9.0
			q.pos = Vector2(1500 if q.team == 1 else 60, 60)
		v.sim._give(a)
		v.sim.phase = v.sim.Phase.RUN
		v.sim.events.clear()
		a.pos = Vector2(800, 480)
		v.sim._duel_cd = 9.0
		await touch(Vector2(120, 250), true)
		check(v._joy_id == 0, "dito sulla levetta")
		d.pos = a.pos + Vector2(8, 0)
		d.stun = 0.0
		v.sim._duel_cd = 0.0
		await _within(func() -> bool: return v.sim.phase == v.sim.Phase.DECIDE or on and v.sim._duel_cd > 0.0)
		check((v.sim.phase == v.sim.Phase.DECIDE) != on, "pannello solo se scelto")
		if on:
			check(v._joy_id == 0 and not v._busy, "la corsa continua")
		await touch(Vector2(120, 250), false)
		if v._busy and on:
			await _within(func() -> bool: return not v._busy or v.sim.phase == v.sim.Phase.DECIDE)
	game.options["run_duels"] = true
	v._quit = true
	main.queue_free()
	await process_frame
	return true


## Mappa viva: solo all'aperto, i piccioni scappano e tornano, non cambiano il salvataggio.
func t_life() -> bool:
	game.new_game()
	var s: Control = load("res://scripts/map_screen.gd").new()
	s.theme = load("res://scripts/ui.gd").theme()
	root.add_child(s)
	for area: String in db.map:
		s.load_area(area, Vector2(db.map[area]["w"], db.map[area]["h"]) / 2, "down")
		check((s.life != null) == (area in ["paese", "scuola", "porto", "isola"]), "aperto o chiuso: " + area)
		if s.life == null:
			continue
		check(s.life.birds.size() >= 3, "%s: piccioni %d" % [area, s.life.birds.size()])
		await process_frame
		await process_frame
	s.set_process(false)
	s.load_area("paese", Vector2(640, 600), "down")
	var was := JSON.stringify(game.to_dict())
	var l: Object = s.life
	var b: Object = l.birds[0]
	s.me.position = b.pos + Vector2(20, 0)
	l._process(0.1)
	check(b.away > 0.0, "scappa")
	for i in 5:
		l._process(0.1)
	check(b.up > 30.0 and b.pos.distance_to(s.me.position) > 60.0, "vola via")
	s.me.position = b.home + Vector2(500 if b.home.x < 640 else -500, 0)
	for i in 300:
		l._process(0.1)
	check(b.away <= 0.0 and b.pos == b.home, "torna")
	check(JSON.stringify(game.to_dict()) == was, "il salvataggio non cambia")
	s.queue_free()
	await process_frame
	return true


## Porta avanti la partita, tutta al computer, finche' si corre almeno al minuto dato.
func _advance(m: Object, minute: float) -> void:
	m.human = [false, false]
	while m.phase != 3 and (m.clock < minute or m.phase != 0):
		m.tick(0.05)
		m.events.clear()


func _until(f: Callable) -> void:
	for i in 600:
		if f.call():
			return
		await process_frame
	check(false, "attesa troppo lunga")


## Come _until, ma a secondi: senza schermo i fotogrammi corrono piu' delle animazioni.
func _within(f: Callable, secs := 12.0) -> void:
	var end := Time.get_ticks_msec() + secs * 1000.0
	while not f.call():
		if Time.get_ticks_msec() > end:
			check(false, "attesa oltre %d secondi" % int(secs))
			return
		await process_frame


func t_daily() -> bool:
	var k: GDScript = load("res://scripts/daily.gd")
	game.new_game()
	game.chapter = 8
	var seen := {}
	for i in 7:
		seen[k.rule("2026-12-%02d" % (20 + i))] = 1
	check(seen.size() == k.RULES.size(), "tutte le regole in una settimana")
	var a: String = k.rival("2026-12-25")
	game.chapter = 9
	check(k.rival("2026-12-25") == a, "stessa squadra tutto il giorno")
	var c: int = game.coins
	check(k.win("2026-12-25") == 250 and game.coins == c + 250 and k.win("2026-12-25") == 0, "un premio al giorno")
	check(k.streak("2026-12-26") == 1 and k.prize("2026-12-26") == 300, "il premio cresce")
	check(k.win("2026-12-26") == 300 and k.streak("2026-12-26") == 2 and k.streak("2026-12-28") == 0, "giorni di fila")
	check(k.prize("2027-01-01") == 250, "saltare un giorno azzera")
	var d: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	check(game.from_dict(d) and k.streak("2026-12-26") == 2 and k.valid({"team": "boh"}) == {} and k.valid(3) == {}, "salvataggio")
	for r: String in k.RULES:
		for s in 3:
			var m := new_sim("volpi", s + 1, [true, false])
			m.knockout = r in ["golden", "rigori"]
			m.half_seconds = 40.0
			m.play_by(r)
			if r == "dieci":
				check(m.teams[0].size() == 10 and m.by_id(0, "leo") != null, "in dieci")
				var last: Object = m.teams[0][9]
				check(m.substitute(last, m.bench[0].filter(func(p: Object) -> bool: return db.people[p.id]["role"] != "GK")[0]) and m.teams[0].size() == 10 and not last in m.teams[0], "cambio in dieci")
			var n := 0
			var goals := 0
			while m.phase != 3 and n < 40000:
				n += 1
				for e: Dictionary in m.events:
					goals += int(e["type"] == "goal")
				m.events.clear()
				if m.phase == 2:
					var en: Array = m.decision["options"].filter(func(o: Dictionary) -> bool: return o["enabled"])
					if r == "piedi":
						check(en.all(func(o: Dictionary) -> bool: return o["tech"] == ""), "niente tecniche")
					m.choose(en[n % en.size()])
				else:
					m.tick(1.0 / 30.0)
			check(m.phase == 3, "finisce " + r)
			if r == "golden":
				check(m.score[0] + m.score[1] <= 1 and m.winner() >= 0, "un gol solo")
			if r == "rigori":
				check(m.score == [0, 0] and m.winner() >= 0, "solo rigori")
			if r == "rimonta":
				check(m.score[1] >= 1, "si parte sotto")
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await secs_(0.6)
	main.menu()
	await secs_(0.7)
	main._screen._daily()
	await process_frame
	main.play_daily()
	await secs_(0.7)
	var v: Control = main._screen
	v.autoplay = true
	v.sim.score = [3, 0]
	v.sim.pens = {}
	v.finished.emit(v.sim)
	await secs_(0.8)
	check(k.done() and main._screen.extra.begins_with("Sfida vinta"), "vittoria segnata")
	main.queue_free()
	await process_frame
	game.new_game()
	return true


## Presentazione: ogni squadra ci sta, a schermo stretto e largo.
func t_versus() -> bool:
	for sz: Vector2i in [Vector2i(640, 360), Vector2i(800, 360)]:
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var holder := Control.new()
		holder.theme = load("res://scripts/ui.gd").theme()
		holder.size = sz
		vp.add_child(holder)
		for ch: Dictionary in db.chapters + [{"opponent": db.dream["team"]}]:
			var t: Dictionary = db.teams[ch["opponent"]]
			var v: Control = load("res://scripts/versus.gd").new()
			v.ours = {"name": "Nazionale dei Due Mari", "col": Color.BLUE, "trim": Color.GOLD, "who": "leo", "line": "Livello medio 30"}
			v.theirs = {"name": t["name"], "col": Color(t["shirt"]), "trim": Color(t["trim"]), "who": t.get("star", t["players"][9]["id"]), "line": "%s, %s" % ["Montgomery", db.styles[ch["opponent"]]["name"]]}
			holder.add_child(v)
			for i in 3:
				await process_frame
			for l: Control in v.find_children("*", "Label", true, false):
				var r := l.get_global_rect()
				check(l.name == "VS" or r.position.x >= 0 and r.end.x <= sz.x and r.end.y <= sz.y and l.get_minimum_size().x <= r.size.x + 1, "%s fuori: %s" % [l.get("text"), r])
			var over := [false]
			v.done.connect(func() -> void: over[0] = true)
			v.finish()
			check(over[0], "finisce")
			await process_frame
		vp.free()
	return true


## Carte: bustine, doppioni, squadre complete, salvataggio e album.
func t_cards() -> bool:
	var k: GDScript = load("res://scripts/cards.gd")
	game.new_game()
	game.cards = {}
	check(k.teams().size() == 15 and k.teams().all(func(t: String) -> bool: return k.ids(t).size() == 11), "squadre con le carte")
	var wins := 0
	while k.have("molo") < 11 and wins < 40:
		wins += 1
		var had: int = k.have("molo")
		var money: int = game.coins
		var p: Dictionary = k.open("molo", true)
		check(p["cards"].size() == 4 and p["cards"][0]["new"] and k.have("molo") > had, "almeno una nuova")
		var seen := {}
		for c: Dictionary in p["cards"]:
			seen[c["id"]] = 1
		check(seen.size() == 4, "carte diverse nella bustina")
		check(game.coins == money + p["coins"], "monete")
		check((p["full"] == ["molo"]) == (k.have("molo") == 11), "squadra completa annunciata una volta")
	check(wins <= 11, "undici vittorie bastano")
	print("  molo completo in ", wins, " vittorie")
	check(k.open("molo", false)["cards"].size() == 1 and k.open("molo", true)["full"].is_empty(), "sconfitta e squadra gia' completa")
	check(k.open("cometa", true)["cards"].is_empty(), "nessuna carta nostra")
	var d: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	var was: Dictionary = game.cards.duplicate()
	game.new_game()
	check(game.cards.is_empty() and game.from_dict(d) and game.cards == was, "salvate")
	d.erase("cards")
	d["chapter"] = 4
	check(game.from_dict(d) and game.cards.size() == 12, "regalo a chi arriva da una versione vecchia")
	for sz: Vector2i in [Vector2i(640, 360), Vector2i(800, 360)]:
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var holder := Control.new()
		holder.theme = load("res://scripts/ui.gd").theme()
		holder.size = sz
		vp.add_child(holder)
		var pp: Control = load("res://scripts/pack_panel.gd").new()
		game.cards = {}
		pp.pack = k.open("auravia", true)
		pp.pack["full"] = ["kamari"]
		holder.add_child(pp)
		for i in 3:
			await process_frame
		check(Rect2(Vector2.ZERO, sz).encloses(pp._btn.get_global_rect()), "Avanti sullo schermo %s" % pp._btn.get_global_rect())
		check(pp._cards[3][1].get_global_rect().end.x <= sz.x, "quarta carta sullo schermo")
		pp.back()
		await process_frame
		check(is_instance_valid(pp) and pp._open == 4, "il primo tocco gira le carte")
		pp.back()
		await process_frame
		var a: Control = load("res://scripts/album_screen.gd").new()
		holder.add_child(a)
		a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for t: String in k.teams():
			for id: String in k.ids(t):
				game.cards[id] = 1
		a._set_tab(2)
		for t: String in k.teams():
			for id: String in k.ids(t):
				a._detail(id)
				await process_frame
				await process_frame
				var box: Rect2 = a._zoom.get_child(0).get_child(0).get_global_rect()
				check(Rect2(Vector2.ZERO, sz).encloses(box), "scheda di %s fuori schermo %s" % [id, box])
				a.back()
			a._turn(1)
			await process_frame
		a._set_tab(0)
		a._team = 0
		vp.free()
	game.new_game()
	return true


## Radiocronaca: ogni frase si completa e sta in una riga, e una partita intera non la mette in crisi.
func t_radio() -> bool:
	var sc: GDScript = load("res://scripts/radio.gd")
	game.new_game()
	var sim := new_sim("lupi", 5, [true, false])
	var holder := Control.new()
	holder.theme = load("res://scripts/ui.gd").theme()
	root.add_child(holder)
	var r: Control = sc.new(sim)
	holder.add_child(r)
	var d := {"p": "Montgomery", "q": "Montgomery", "t": sim.names[1], "u": sim.names[1], "n": 10, "m": 88}
	var all: Dictionary = db.radio["idle"].duplicate()
	for k: String in db.radio:
		if db.radio[k] is Array:
			all[k] = db.radio[k]
	for k: String in all:
		check(all[k].size() >= 2, "varianti di " + k)
		for x: String in all[k]:
			r._say(k, [x], d)
			check(not "{" in r._l.text, "segnaposto rimasto: " + r._l.text)
			check(r.size.x <= 560, "riga troppo lunga (%d): %s" % [r.size.x, r._l.text])
	var heard := {}
	var n := 0
	while sim.phase != 3 and n < 40000:
		n += 1
		for e: Dictionary in sim.events:
			r.hear(e)
		sim.events.clear()
		if sim.phase == 2:
			sim.choose(sim.decision["options"].filter(func(o: Dictionary) -> bool: return o["enabled"])[0])
			continue
		sim.tick(1.0 / 30.0, Vector2.RIGHT)
		r.play(1.0 / 30.0)
		check(not "{" in r._l.text, "segnaposto in partita: " + r._l.text)
		heard[r._l.text] = 1
	check(sim.phase == 3, "partita finita")
	check(heard.size() > 12, "poche frasi: %d" % heard.size())
	print("  frasi diverse: ", heard.size(), " ", heard.keys().slice(0, 12))
	holder.free()
	return true


## Le immagini pesanti non si accumulano, e quella appena chiesta c'e' sempre.
func t_memory() -> bool:
	db.free_textures()
	for id: String in db.people:
		for e: String in ["normal", "happy", "shout"]:
			check(db.portrait(id, e).atlas != null, "ritratto %s %s" % [id, e])
		db.art("bodies/fall")
	var mb := 0.0
	for k: String in db._big:
		mb += db._big[k]
	check(mb <= db.HEAVY_MB and db._big.size() > 5, "%.0f MB in memoria" % mb)
	check(db._tex.has("bodies/fall"), "chi si usa spesso resta")
	db.free_textures()
	return true


## Nuova stagione: la squadra resta, la storia riparte, chi arriva dopo aspetta il suo capitolo.
func t_season() -> bool:
	game.new_game()
	game.flags["riccardo"] = 1
	game.flags["i_nico"] = 4
	game.flags["pan_ok"] = 1
	game.chapter = db.chapters.size()
	game.fx_apply(["!flag:toni", "!learn:tiro_cometa"])
	for id: String in game.roster:
		game.roster[id]["lv"] = 35
	game.coins = 700
	game.bag["frammento"] = 1
	game.wear("riccardo", "frammento")
	check(game.gear.has("riccardo"), "oggetto indossato")
	game.order[9] = "riccardo"
	game.new_season()
	check(game.season == 2 and game.chapter == 0 and game.step == 0 and game.roster.size() == 11, "si riparte in undici")
	check(game.order.size() == 11 and game.order.all(func(id: String) -> bool: return game.roster.has(id)), "titolari validi")
	check(game.bag.get("frammento", 0) == 1 and game.coins == 700, "gli oggetti tornano nella borsa")
	check(game.hearts("nico") == 4 and not game.flags.has("pan_ok") and "tiro_cometa" in game.roster["leo"]["techs"], "intesa e tecniche restano, gli incarichi no")
	check(game.rival_level(db.chapters[0]) == 35 and game.foe_boost("molo") > 1.0, "avversari all'altezza")
	check(game.from_dict(JSON.parse_string(JSON.stringify(game.to_dict()))) and game.season == 2 and game.vault.has("riccardo"), "stagione salvata")
	game.chapter = 5
	game.fx_apply(["!flag:riccardo"])
	check(game.roster["riccardo"]["lv"] == 35 and not game.vault.has("riccardo") and game.roster["sveva"]["lv"] == 35, "Riccardo torna com'era")
	game.new_game()
	check(game.season == 1 and game.vault.is_empty() and game.foe_boost("molo") == 1.0, "partita nuova da zero")
	return true


func t_weather() -> bool:
	var w: GDScript = load("res://scripts/weather.gd")
	var f: Font = load("res://assets/fonts/CometaSans.ttf")
	for k: String in db.weather:
		var tip: String = db.weather[k].get("tip", "")
		check(k == "sereno" or tip != "", "consiglio per " + k)
		check(f.get_multiline_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, 440, 22).y <= f.get_height(22) * 4 + 1, "consiglio lungo " + k)
	for ch: Dictionary in db.chapters:
		check(db.weather.has(w.pick(ch["opponent"], ch)), "meteo di " + ch["title"])
	game.new_game()
	var seen := {}
	for i in 60:
		game.wins = i
		seen[w.pick("tori")] = true
		check(w.pick("tori") == w.pick("tori"), "non cambia rientrando")
	check(seen.size() == db.weather.size(), "prima o poi capitano tutti")
	var m := new_sim("tigri", 3, [true, false])
	var leo: Object = m.by_id(0, "leo")
	var dry: float = m.val(leo, "dri")
	var fast: float = m.speed(leo)
	m.set_weather("pioggia")
	check(m.val(leo, "dri") < dry, "la pioggia frena il dribbling")
	m.set_weather("neve")
	check(m.speed(leo) < fast, "sulla neve si corre piano")
	m.set_weather("vento")
	m.wind = 0
	var good: float = m.val(leo, "tir")
	check(m.upwind() == 0, "vento a favore")
	m.half = 2
	check(m.upwind() == 1 and m.val(leo, "tir") < good, "all'intervallo gira")
	return true


## Rivedere una scena non cambia il salvataggio.
func t_album() -> bool:
	game.new_game()
	game.chapter = 6
	game.recruit()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await secs_(0.8)
	var was := JSON.stringify(game.to_dict())
	var album: GDScript = load("res://scripts/album_screen.gd")
	var played := 0
	for c in 6:
		main.remember(album.before(c), "")
		await secs_(0.7)
		var s: Control = main._screen
		while main._screen == s and not s._over:
			if s.stage:
				played += 1
				s.stage.game.points = 6
				s.stage.game.finish()
				while s.stage:
					await process_frame
			elif s.choosing():
				s.choose(0)
			s.advance()
			await process_frame
		await secs_(0.7)
		check(main._screen.get_script() == album, "si torna all'album dal capitolo %d" % (c + 1))
	check(played >= 5, "minigiochi rivisti %d" % played)
	check(JSON.stringify(game.to_dict()) == was, "il salvataggio non cambia")
	main._screen._set_tab(1)
	await process_frame
	main.queue_free()
	await process_frame
	return true


## Un rosso costa la partita dopo.
func t_bans() -> bool:
	var setup: GDScript = load("res://scripts/match_setup.gd")
	game.new_game()
	game.banned = ["bruno"]
	check("bruno" in setup.ours()["players"].map(func(p: Dictionary) -> String: return p["id"]), "senza riserve gioca lo stesso")
	game.chapter = 5
	game.recruit()
	game.banned = ["bruno", "ivo"]
	var o: Dictionary = setup.ours()
	var ids: Array = (o["players"] + o["bench"]).map(func(p: Dictionary) -> String: return p["id"])
	check(o["players"].size() == 11 and not "bruno" in ids and not "ivo" in ids, "gli squalificati non ci sono")
	check(o["out"].size() == 1 and o["out"][0][0] == "bruno", "il mister lo dice")
	check(game.from_dict(JSON.parse_string(JSON.stringify(game.to_dict()))) and game.banned == ["bruno", "ivo"], "squalifica salvata")
	var m := new_sim("tigri", 3, [true, false])
	var tino: Object = m.by_id(0, "tino")
	m.teams[0].erase(tino)
	m.sent[0].append(tino)
	m.score = [2, 1]
	m.phase = 3
	var r: Control = load("res://scripts/result_screen.gd").new()
	r.setup(m, 5, true)
	check(game.banned == ["tino"], "scontata la vecchia, arriva la nuova %s" % [game.banned])
	r.free()
	game.new_game()
	check(game.banned.is_empty(), "nuova partita senza squalifiche")
	return true


## La partita sognata: si apre dopo il mondiale, il premio arriva una volta sola.
func t_dream() -> bool:
	var beds := func() -> Array:
		return db.world["things"].filter(func(o: Dictionary) -> bool: return o["area"] == "casa" and o["x"] == 392 and game.cond(o.get("if", ""))).map(func(o: Dictionary) -> String: return o["label"])
	game.new_game()
	game.chapter = db.chapters.size() - 1
	check(beds.call() == ["GUARDA"], "prima del finale il letto si guarda soltanto")
	game.chapter = db.chapters.size()
	check(beds.call() == ["DORMI"], "dopo il finale si dorme")
	check(not db.dream["team"] in load("res://scripts/cup.gd").pool(), "la squadra segreta non sta nella Coppa")
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await secs_(0.8)
	for run: Array in [[0, 1, "lose"], [2, 0, "win"], [1, 0, "rewin"]]:
		main.play_dream()
		await secs_(0.8)
		var v: Control = main._screen
		check(v.sim.names[1] == "LA FOTO" and v.sim.knockout, "si gioca contro la foto")
		var before: int = game.coins
		v.sim.score = [run[0], run[1]]
		v.finished.emit(v.sim)
		await secs_(0.8)
		var r: Control = main._screen
		check(r.get_script() == load("res://scripts/result_screen.gd"), "risultato " + run[2])
		check(game.coins - before - r._coins - r._pack["coins"] == (1000 if run[2] == "win" else 0), "premio " + run[2])
		check(game.flags.has("sogno") == (run[2] != "lose") and ("prima_cometa" in game.roster["leo"]["techs"]) == (run[2] != "lose"), "tecnica " + run[2])
		r.done.emit()
		await secs_(0.8)
		check(main._screen.get_script() == load("res://scripts/story_screen.gd"), "scena " + run[2])
	main.queue_free()
	await process_frame
	return true


func secs_(t: float) -> void:
	await create_timer(t).timeout


func t_national() -> bool:
	var setup: GDScript = load("res://scripts/match_setup.gd")
	game.new_game()
	game.flags["riccardo"] = 1
	game.chapter = 9
	check(game.away() and not game.national() and game.club()["short"] == "COMETE" and game.at_stake("molo").is_empty(), "prima della nazionale")
	# un salvataggio finito con la 0.8.0 continua con la nazionale
	var d: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	d["chapter"] = 10
	d["step"] = 0
	check(game.from_dict(d) and game.national() and not game.finished() and not game.away(), "chi aveva finito va avanti")
	check(game.club()["short"] == "DUE MARI" and game.num("fine") == 1 and game.num("fine2") == 0, "nome della nazionale")
	check(game.rival_level(db.chapters[10]) == 28 and game.rival_level(db.chapters[11]) == 30, "livello degli avversari")
	check(not game.roster.has("toni") and game.at_stake("lago").size() == 1 and game.at_stake("volpi").size() == 2 and game.at_stake("eclissi").is_empty(), "chi e' in palio")
	game.fx_apply(["!flag:toni", "!flag:tancredi", "!flag:edda", "!flag:lara", "!flag:saverio"])
	check(game.roster.has("toni") and game.roster.has("saverio") and not game.roster.has("nevio"), "convocati della storia")
	for k: String in db.joins:
		game.flags["rec_" + k] = 1
		check(game.at_stake(k).is_empty(), "gia' convinti " + k)
	game.recruit()
	check(game.roster.size() == 27, "rosa completa %d" % game.roster.size())
	for id: String in game.roster:
		check(db.sheet(id, true) and db.sheet(id, true) != db.sheet(id), "divisa della nazionale per " + id)
		check(not db.people[id].has("art") or not game.roster[id]["techs"].is_empty(), "tecniche di " + id)
	# contro la vecchia squadra i convocati giocano dall'altra parte
	game.order[8] = "toni"
	game.order[0] = "nevio"
	for team in ["molo", "lago", "eclissi"]:
		var o: Dictionary = setup.ours(team)
		var ids: Array = (o["players"] + o["bench"]).map(func(p: Dictionary) -> String: return p["id"])
		var uniq := {}
		for i: String in ids:
			uniq[i] = 1
		check(o["players"].size() == 11 and uniq.size() == ids.size(), "undici diversi contro " + team)
		check(db.people[ids[0]]["role"] == "GK", "portiere contro " + team)
		check(("toni" in ids) == (team != "molo") and ("nevio" in ids) == (team != "lago"), "convocati contro " + team)
	var d2: Variant = JSON.parse_string(JSON.stringify(game.to_dict()))
	check(game.from_dict(d2) and game.roster.size() == 27 and game.order[8] == "toni", "nazionale salvata")
	# la panchina lunga sta nel pannello dei cambi
	var m: Object = load("res://scripts/match_sim.gd").new()
	m.setup(setup.ours("eclissi"), setup.enemy("corallo", 30), 1)
	var sp: Control = load("res://scripts/subs_panel.gd").new(m)
	sp.size = Vector2(640, 360)
	root.add_child(sp)
	sp._out = m.teams[0][9]
	sp._in = m.bench[0][0]
	sp._refresh()
	await process_frame
	await process_frame
	check(sp._box.get_combined_minimum_size().y <= 348, "cambi dentro lo schermo %d" % sp._box.get_combined_minimum_size().y)
	sp.queue_free()
	game.new_game()
	return true


## Coppa della Cometa: tabellone, aiuti, premi, salvataggio e schermate.
func t_cup() -> bool:
	var cup: GDScript = load("res://scripts/cup.gd")
	var setup: GDScript = load("res://scripts/match_setup.gd")
	game.new_game()
	game.chapter = 4
	check(not cup.open(), "coppa chiusa all'inizio")
	game.chapter = 5
	check(cup.open() and cup.pool().size() == 5, "coppa aperta con cinque squadre")
	game.chapter = 15
	for id: String in game.roster:          # a fine storia nessuno e' al livello 1
		game.roster[id]["lv"] = 20
	check(cup.pool().size() == 14, "quattordici squadre diverse %d" % cup.pool().size())
	var rng := RandomNumberGenerator.new()
	for i in 40:
		rng.seed = i
		cup.start(1 + i % 5, rng)
		var ts: Array = game.cup["teams"]
		check(ts[0] != ts[1] and ts[1] != ts[2] and ts[0] != ts[2], "tre squadre diverse")
		check(cup.level(0) < cup.level(2), "la finale e' piu' dura")
	for team: String in cup.pool():
		var s := 0.0
		for p: Dictionary in setup.enemy(team, 20, cup.even(team))["players"]:
			for k: String in p["stats"]:
				s += p["stats"][k] if k != "gri" else 0
		s /= db.styles[team]["k"] * cup.power("eclissi")
		check(absf(s / 2.38 - 1.0) < 0.05, "forza pareggiata %s %.2f" % [team, s])
	# aiuti
	cup.start(2, rng)
	var plain: Dictionary = setup.ours()
	game.cup["perks"] = ["fuoco", "capitano"]
	var strong: Dictionary = cup.boost(setup.ours())
	for i in 11:
		var a: Dictionary = plain["players"][i]["stats"]
		var b: Dictionary = strong["players"][i]["stats"]
		var leo: bool = plain["players"][i]["id"] == "leo"
		check(b["tir"] == roundi(a["tir"] * (1.27 if leo else 1.12)) and b["pas"] == roundi(a["pas"] * (1.15 if leo else 1.0)), "aiuti a " + plain["players"][i]["id"])
	# una coppa intera, salvata e riletta a ogni passo
	cup.start(3, rng)
	game.coins = 0
	game.sessions = 0
	for r in 3:
		check(game.from_dict(JSON.parse_string(JSON.stringify(game.to_dict()))) and int(game.cup["round"]) == r and game.cup["perks"].size() == r, "coppa salvata al turno %d" % r)
		var res: String = cup.played(true, rng)
		check(res == ("coppa" if r == 2 else "avanti"), "esito del turno %d" % r)
		if r < 2:
			var of: Array = game.cup["offer"]
			check(of.size() == 3 and not game.cup["perks"].any(func(k: String) -> bool: return k in of), "tre aiuti nuovi")
			check(game.from_dict(JSON.parse_string(JSON.stringify(game.to_dict()))) and game.cup["offer"].size() == 3, "scelta salvata")
			cup.take("oro" if "oro" in of else of[0])
	check(game.stars == 3 and game.sessions == 2 and game.coins in [1000, 2000] and not cup.active(), "premio %d" % game.coins)
	cup.start(4, rng)
	check(cup.played(false, rng) == "fuori" and not cup.active() and game.stars == 3, "eliminati")
	for junk: Variant in [null, 3, {}, {"star": 1, "round": 0, "teams": ["x", "y", "z"], "perks": [], "offer": []}, {"star": 1, "round": 3, "teams": ["molo", "lago", "tori"], "perks": [], "offer": []}]:
		check(not cup.valid(junk), "coppa rovinata %s" % [junk])
	# si gioca davvero: dal tabellone alla partita, al risultato, alla scelta
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.8, true, false, true).timeout
	cup.start(1, rng)
	main.cup()
	var t0 := Time.get_ticks_msec()
	var fixed := {}
	var turns := 0
	while cup.active() and Time.get_ticks_msec() - t0 < 100000:
		Engine.time_scale = 60.0
		await process_frame
		if main._busy or not is_instance_valid(main._screen):
			continue
		var s: Control = main._screen
		match s.get_script().get_global_name():
			"CupScreen":
				if not game.cup["offer"].is_empty():
					cup.take(game.cup["offer"][0])
				turns += 1
				main.play_cup()
			"ResultScreen": s.back()
			"MatchView":
				s.autoplay = true
				if not fixed.has(s.get_instance_id()):
					fixed[s.get_instance_id()] = true
					s.sim.half_seconds = 14.0
				if s.sim.half == 2 and s.sim.score[0] <= s.sim.score[1]:
					s.sim.score[0] = s.sim.score[1] + 1
	Engine.time_scale = 1.0
	check(turns == 3 and game.stars == 3, "coppa giocata dal vivo in %d partite" % turns)
	main.queue_free()
	await process_frame
	game.new_game()
	return true
