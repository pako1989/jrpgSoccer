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
	for t in ["data", "text", "save", "progress", "oldsave", "difficulty", "subs", "duo", "sim", "pens", "layout", "touch", "halftime", "story"]:
		if only.is_empty() or t in only:
			check(await call("t_" + t) == true, t + " interrotto")
	print("Risultati: %d ok, %d falliti" % [ok, bad])
	quit(1 if bad else 0)


func t_data() -> bool:
	for k: String in db.teams:
		var ps: Array = db.teams[k]["players"]
		for p: Dictionary in ps + db.teams[k].get("bench", []):
			check(ResourceLoader.exists("res://assets/portraits/%s.png" % p["id"]), "ritratto " + p["id"])
			if k[0] != "_":
				check(ResourceLoader.exists("res://assets/field/%s.png" % p["id"]) and ResourceLoader.exists("res://assets/action/%s.png" % p["id"]), "sprite " + p["id"])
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
					taught = taught or t in ch.get("learn_half", []) or t in ch.get("learn_intro", [])
				check(taught, "mai insegnata: " + t)
		check(not d.has("duo") or db.people.has(d["duo"]), "compagno " + t)
	for ch: Dictionary in db.chapters:
		check(db.teams.has(ch["opponent"]), "avversario")
		for part in ["intro", "half_win", "half_lose", "outro"]:
			for l: String in ch[part]:
				if l.begins_with("@bg:"):
					check(ResourceLoader.exists("res://assets/bg/%s.png" % l.substr(4)), l)
				elif l.begins_with("@mus:"):
					check(ResourceLoader.exists("res://assets/audio/mus_%s.ogg" % l.substr(5)), l)
				else:
					var s := l.split("|", true, 2)
					check(s.size() == 3 and (s[0] == "" or db.people.has(s[0])) and s[1] in db.EXPR, "riga: " + l)
	return true


func t_text() -> bool:
	var f: Font = load("res://assets/fonts/Jersey10-Regular.ttf")
	var all := ""
	for p in ["res://data/story.json", "res://data/techniques.json", "res://data/teams.json"]:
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
		check(not game.load_game(), "salvataggio rovinato rifiutato: " + junk)
	DirAccess.remove_absolute(game.save_path)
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
	nico.pos = Vector2(200, 480)
	var o: Dictionary = m._tech_opts(leo, "shot")[0]
	check(not o["enabled"] and o["note"] == "Nico lontano", "compagno lontano")
	m.teams[0].erase(nico)
	check(m._tech_opts(leo, "shot").is_empty(), "compagno fuori dal campo")
	return true


func new_sim(team: String, seed_: int, human: Array) -> Object:
	var setup: GDScript = load("res://scripts/match_setup.gd")
	var m: Object = load("res://scripts/match_sim.gd").new()
	m.human = human
	m.setup(setup.ours(), setup.enemy(team, 8), seed_)
	return m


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
	for sz: Vector2i in [Vector2i(640, 360), Vector2i(800, 360), Vector2i(640, 480)]:
		for n in ["title", "hub", "squad", "training"]:
			var vp := SubViewport.new()
			vp.size = sz
			root.add_child(vp)
			var holder := Control.new()
			holder.theme = load("res://scripts/ui.gd").theme()
			holder.size = sz
			vp.add_child(holder)
			var s: Control = load("res://scripts/%s_screen.gd" % n).new()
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
	await touch(Vector2(120, 150), false)
	check(v._joy == Vector2.ZERO, "levetta rilasciata")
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


## Intervallo senza scelte automatiche: storia, poi cambi, poi si riparte.
func t_halftime() -> bool:
	game.new_game()
	game.chapter = 4
	game.stage = "match"
	game.tutorial_done = true
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.6).timeout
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
	while not game.finished() and Time.get_ticks_msec() - t0 < 100000:
		Engine.time_scale = 60.0
		await process_frame
		if main._busy or not is_instance_valid(main._screen):
			continue
		var s: Control = main._screen
		var n: String = s.get_script().get_global_name()
		seen[n] = true
		if n == "StoryScreen":
			s.advance()
		elif n == "HubScreen":
			s._go()
		elif n == "ResultScreen":
			s.back()
		elif n == "MatchView":
			s.autoplay = true
			if not fixed.has(s.get_instance_id()):        # partita accorciata e vinta
				fixed[s.get_instance_id()] = true
				s.sim.half_seconds = 14.0
			if s.sim.half == 2 and s.sim.score[0] <= s.sim.score[1]:
				s.sim.score[0] = s.sim.score[1] + 1
	Engine.time_scale = 1.0
	check(game.finished(), "storia completata (capitolo %d)" % game.chapter)
	for t in ["tiro_cometa", "cometa_gemella", "supernova"]:
		check(t in game.roster["leo"]["techs"], "imparata " + t)
	check(seen.has("MatchView") and seen.has("ResultScreen") and seen.has("HubScreen"), "schermate viste %s" % [seen.keys()])
	print("  storia completa in %d s, vittorie %d" % [(Time.get_ticks_msec() - t0) / 1000, game.wins])
	main.queue_free()
	await process_frame
	return true
