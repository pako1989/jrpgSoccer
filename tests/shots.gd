extends SceneTree
## Cattura le schermate: xvfb-run godot --path . --script res://tests/shots.gd -- cartella [nomi...]

var out := "/tmp/shots"
var game: Node
var db: Node


func snap(n: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])


func secs(t: float) -> void:
	await create_timer(t).timeout


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	var want := a.slice(1)
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	game = root.get_node("Game")
	db = root.get_node("DB")
	game.save_path = "user://shots.json"
	game.options["music"] = 0.0
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await secs(1.4)
	for t in ["title", "options", "difficulty", "story", "hub", "squad", "formation", "training", "shop", "scout", "match", "subs", "duo", "rules", "scenes", "duel", "shot", "save", "aerial", "pen", "result", "map", "choice", "world", "national", "cup", "cards", "quests", "surge", "tactics", "storydrill", "grades", "hearts", "dream", "bans", "album", "weather", "season", "mapdrill", "guide", "slots", "radio", "packs", "stadium", "versus", "daily", "held", "timing", "dash", "banter", "life", "quick", "run"]:
		if want.is_empty() or t in want:
			cls("versus").skip = t != "versus"
			await call("s_" + t, main)
	quit()


func go(main: Control, s: Control) -> Control:
	main.show_screen(s)
	await secs(0.8)
	return s


func cls(n: String) -> GDScript:
	return load("res://scripts/%s.gd" % n)


func s_title(_m: Control) -> void:
	await secs(1.2)
	await snap("title")


func s_options(m: Control) -> void:
	var p: Control = cls("options_panel").new()
	m._screen.add_child(p)
	await snap("options")
	p.queue_free()


func s_difficulty(m: Control) -> void:
	var p: Control = cls("difficulty_panel").new()
	m._screen.add_child(p)
	await snap("difficulty")
	p.queue_free()


func s_subs(m: Control) -> void:
	game.new_game()
	game.chapter = 2
	var v := await mk(m, "tigri")
	await secs(1.6)
	for p: Object in v.sim.teams[0]:
		p.fresh = randf_range(0.35, 1.0)
	v._on_pause()
	await secs(0.2)
	await snap("subs_pause")
	for b: Button in v.find_children("*", "Button", true, false):
		if b.text.begins_with("Cambi"):
			b.pressed.emit()
	await secs(0.2)
	var s: Control = v._panel
	s._out = v.sim.teams[0][8]
	s._in = v.sim.bench[0].filter(func(p: Object) -> bool: return p.id == "febo")[0]
	s._refresh()
	await snap("subs_pick")
	s._swap()
	s.close()
	await secs(0.5)
	await snap("subs_done")
	v._quit = true


func s_duo(m: Control) -> void:
	game.new_game()
	game.chapter = 2
	var x := await scene(m, "tigri")
	var s: Object = x[1]
	var leo: Object = s.by_id(0, "leo")
	s.carrier = leo
	s._begin_duel(leo, s.by_id(1, "tig2"))
	x[0]._decide()
	await secs(0.4)
	await snap("duo_far")
	s.by_id(0, "nico").pos = leo.pos + Vector2(0, 100)
	s._begin_duel(leo, s.by_id(1, "tig2"))
	x[0]._panel.queue_free()
	x[0]._decide()
	await secs(0.4)
	await snap("duo_near")


func s_rules(m: Control) -> void:
	game.new_game()
	game.chapter = 2
	var x := await scene(m, "tigri")
	var v: Control = x[0]
	var s: Object = x[1]
	v._quit = false
	var leo: Object = s.by_id(0, "leo")
	var def: Object = s.by_id(1, "tig3")
	leo.pos = Vector2(1230, 400)
	s._foul(leo, def)
	v._play(s.events.pop_back())
	await secs(0.6)
	await snap("rules_foul")
	await secs(1.6)
	for c in v.get_children():
		if c is Button:
			c.pressed.emit()
	v._decide()
	v._sync(0.0)
	await secs(0.6)
	await snap("rules_freekick")
	v._panel.queue_free()
	s._corner(0, 0.0)
	v._snap()
	v._sync(0.0)
	v._decide()
	await secs(0.6)
	await snap("rules_corner")
	v._panel.find_children("*", "Button", true, false)[0].pressed.emit()
	await secs(0.5)
	await snap("rules_cross")
	v._panel.queue_free()
	leo.pos = Vector2(900, 480)
	s.by_id(0, "nico").pos = Vector2(1500, 500)
	v._pick_target(leo, s.opt(leo, "pass"), null, true)
	await secs(0.4)
	await snap("rules_offside")
	v._panel.queue_free()
	var z: Object = s.by_id(1, "tig10")
	z.pos = Vector2(120, 480)
	s.carrier = z
	s._begin_duel(z, s.by_id(0, "bruno"))
	v._decide()
	await secs(0.5)
	await snap("rules_defend")
	v._quit = true


func s_scenes(m: Control) -> void:
	var x := await scene(m, "tigri")
	var v: Control = x[0]
	v._scene("specials/arbitro", "Fallo!", "Lamiera su Leo")
	await secs(0.6)
	await snap("scene_foul")
	await secs(1.2)
	v._scene("ui_hd/bandierina", "Calcio d'angolo", "COMETE")
	await secs(0.6)
	await snap("scene_corner")


func s_story(m: Control) -> void:
	var s: Control = cls("story_screen").new()
	s.setup(db.chapters[0]["outro"])
	await go(m, s)
	for i in 7:
		s.advance()
		await process_frame
	s.advance()
	await secs(0.3)
	await snap("story")


func s_hub(m: Control) -> void:
	game.chapter = 1
	game.stage = "match"
	game.sessions = 3
	await go(m, cls("hub_screen").new())
	await snap("hub")


func s_squad(m: Control) -> void:
	game.roster["leo"]["lv"] = 7
	game.learn("tiro_cometa")
	await go(m, cls("squad_screen").new())
	await snap("squad")


func s_formation(m: Control) -> void:
	game.chapter = 2
	var s := await go(m, cls("squad_screen").new())
	s._set_tab(1)
	await secs(0.2)
	await snap("formation")


func s_training(m: Control) -> void:
	game.sessions = 3
	var s := await go(m, cls("training_screen").new())
	await snap("training_menu")
	for i in 6:
		game.sessions = 3
		s._drill = i
		s._who = "dario" if i == 5 else ["leo", "mira", "gemma", "bruno", "tino"][i]
		s._start()
		s._game.rng.seed = 5
		await secs(0.2)
		if i == 0:
			await snap("training_rules")
		s._body.get_child(-1).queue_free()
		s._game.turn = 3 if i in [2, 3, 5] else 0
		s._game.start()
		await secs([0.2, 1.9, 0.8, 1.0, 2.2, 1.0][i])
		if i in [0, 5]:
			s._game.tap(Vector2(180, 130) if i == 0 else s._game.to)
			await secs(0.25)
		await snap("training_%d" % i)
		s._game.running = false
	s._result(5)
	await secs(0.2)
	await snap("training_result")


func s_shop(m: Control) -> void:
	game.new_game()
	game.chapter = 6
	game.coins = 1450
	for i in ["fango", "conchiglia", "ferro", "cannone", "pantera"]:
		game.bag[i] = 1
	game.wear("leo", "cannone")
	game.wear("mira", "pantera")
	m._from_menu = true
	var s := await go(m, cls("shop_screen").new())
	s._item = "vulcano"
	s._refresh()
	await snap("shop")
	s._open("difesa")
	await snap("shop_difesa")
	s._open("vendi")
	await snap("shop_vendi")
	s = await go(m, cls("squad_screen").new())
	s._set_tab(2)
	await snap("gear")
	await go(m, cls("hub_screen").new())
	await snap("shop_hub")
	game.away()
	game.place("isola", 490, 690)
	await go(m, cls("map_screen").new())
	await secs(0.5)
	await snap("shop_isola")
	game.new_game()


func mk(m: Control, team := "falco", tut := false) -> Control:
	var setup := cls("match_setup")
	for id: String in game.roster:
		game.roster[id]["lv"] = 10
		game.roster[id]["techs"] = db.techs_at(id, 10)
	game.learn("tiro_cometa")
	game.learn("cometa_gemella")
	game.learn("supernova")
	var v: Control = cls("match_view").new()
	v.setup(setup.ours(), setup.enemy(team, 12), {"night": team == "falco", "tutorial": tut, "seed": 5})
	await go(m, v)
	return v


func s_scout(m: Control) -> void:
	game.new_game()
	game.chapter = 7
	game.stage = "match"
	m._from_menu = true
	await go(m, cls("hub_screen").new())
	await snap("scout_hub")
	game.tutorial_done = true
	m.play_match("draghi", 21, false)
	await secs(4.5)
	await snap("scout_tip")
	for c in m._screen.get_children():
		if c is Button:
			c.pressed.emit()
	await secs(0.6)
	await snap("scout_goals")
	m._screen._busy = false
	m._screen._on_pause()
	await snap("scout_pause")
	m._screen._quit = true
	var x := await scene(m, "falco")
	var s: Object = x[1]
	s.style[1] = db.styles["falco"]
	for i in 6:
		s._note_move("dribble")
	s._begin_duel(s.teams[0][7], s.teams[1][2])
	x[0]._decide()
	await secs(0.4)
	await snap("scout_expected")
	game.new_game()


func s_match(m: Control) -> void:
	var v := await mk(m, "tigri", true)
	await secs(1.2)
	await snap("match_tip")
	for c in v.get_children():
		if c is Button:
			c.pressed.emit()
	await secs(0.3)
	for c in v.get_children():
		if c is Button:
			c.pressed.emit()
	await secs(0.9)
	await snap("match_run")
	v._on_command()
	await secs(0.3)
	for c in v.get_children():
		if c is Button:
			c.pressed.emit()
	await secs(0.5)
	await snap("match_command")
	var btn: Button = v._panel.find_children("*", "Button", true, false)[0]
	btn.pressed.emit()
	await secs(0.5)
	await snap("match_target")
	v._quit = true


func scene(m: Control, team: String) -> Array:
	var v := await mk(m, team)
	v._quit = true
	for k in ["scatto", "tempismo", "slancio", "passaggio", "cambia"]:
		game.flags["regola_" + k] = 1
	await secs(1.5)
	return [v, v.sim, v._cut]


func s_duel(m: Control) -> void:
	var x := await scene(m, "tigri")
	var s: Object = x[1]
	var mira: Object = s.by_id(0, "mira")
	var o: Object = s.by_id(1, "tig2")
	s.carrier = mira
	s._begin_duel(mira, o)
	x[0]._decide()
	await secs(0.4)
	await snap("duel_panel")
	x[0]._panel.queue_free()
	x[2].duel({"att": mira, "def": o, "ao": s.opt(mira, "dribble", "passo_fantasma"), "dop": s.opt(o, "tackle"), "win": true, "target": null})
	await secs(0.9)
	await snap("duel_cutin")
	await secs(1.0)
	await snap("duel_win")


func s_shot(m: Control) -> void:
	var x := await scene(m, "falco")
	var s: Object = x[1]
	var leo: Object = s.by_id(0, "leo")
	x[2].shot({"p": leo, "o": s.opt(leo, "shot", "cometa_gemella"), "aerial": false, "blockers": [{"p": s.by_id(1, "fal3"), "stop": false}], "stopped": null, "dist": 300.0})
	await secs(0.7)
	await snap("shot_1")
	await secs(1.02)
	await snap("shot_2")
	await secs(0.5)
	await snap("shot_3")
	await secs(0.35)
	await snap("shot_4")
	await secs(0.35)
	await snap("shot_5")


func s_save(m: Control) -> void:
	var x := await scene(m, "falco")
	var s: Object = x[1]
	var c: Object = s.by_id(1, "fal10")
	var d: Object = s.by_id(0, "dario")
	x[2].shot({"p": c, "o": s.opt(c, "shot", "artiglio_falco"), "aerial": false, "blockers": [], "stopped": null, "dist": 300.0})
	await secs(3.2)
	await snap("save_0")
	x[2].save({"p": c, "o": s.opt(c, "shot", "artiglio_falco"), "gk": d, "ko": s.opt(d, "save", "mani_ferro"), "result": "catch"})
	await secs(1.55)
	await snap("save_1")
	await secs(0.5)
	await snap("save_2")
	await secs(1.0)
	var leo: Object = s.by_id(0, "leo")
	x[2].shot({"p": leo, "o": s.opt(leo, "shot"), "aerial": false, "blockers": [], "stopped": null, "dist": 300.0})
	await secs(1.5)
	x[2].save({"p": leo, "o": s.opt(leo, "shot"), "gk": s.keeper(1), "ko": s.opt(s.keeper(1), "save"), "result": "goal"})
	await secs(0.85)
	await snap("goal_1")
	await secs(1.2)
	leo.goals = 2
	x[2].goal({"p": leo, "team": 0, "minute": 23, "assist": s.by_id(0, "nico"), "mates": [s.by_id(0, "nico"), s.by_id(0, "mira"), s.by_id(0, "omar")]}, "COMETE 2 - 0 FALCO NERO")
	await secs(1.3)
	await snap("goal_2")
	await secs(1.5)
	x[2].goal({"p": c, "team": 1, "minute": 41, "assist": null, "mates": []}, "COMETE 2 - 1 FALCO NERO")
	await secs(0.7)
	await snap("goal_3")


func s_aerial(m: Control) -> void:
	var x := await scene(m, "lago")
	var s: Object = x[1]
	var n: Object = s.by_id(0, "nico")
	x[2].shot({"p": n, "o": s.opt(n, "shot", "rovesciata_sole"), "aerial": true, "blockers": [], "stopped": null, "dist": 300.0})
	await secs(1.72)
	await snap("aerial_1")
	await secs(0.35)
	await snap("aerial_2")
	await secs(0.4)
	await snap("aerial_3")


func s_pen(m: Control) -> void:
	var x := await scene(m, "volpi")
	var s: Object = x[1]
	x[2].penalty({"p": s.by_id(0, "leo"), "gk": s.keeper(1), "ok": false, "team": 0, "shot_dir": 2, "gk_dir": 2})
	await secs(1.05)
	await snap("pen")


func s_result(m: Control) -> void:
	game.new_game()
	var x := await scene(m, "tigri")
	x[1].score = [3, 1]
	x[1].by_id(0, "leo").goals = 2
	var r: Control = cls("result_screen").new()
	x[1].phase = 3
	x[1].feats["tech"] = 2
	r.setup(x[1], 5, false, [{"k": "tech", "coins": 80}, {"k": "who", "who": "nico", "coins": 100}, {"k": "margin", "coins": 90}])
	await go(m, r)
	await snap("result")


func at(m: Control, ch: int, st: int, area: String, x: float, y: float) -> Control:
	if m._screen.has_method("walk"):
		m._screen._busy = true
	game.chapter = ch
	game.step = st
	game.place(area, x, y)
	return await go(m, cls("map_screen").new())


func s_map(m: Control) -> void:
	game.new_game()
	var s := await at(m, 0, 1, "paese", 350, 460)
	await snap("map_paese")
	await at(m, 0, 1, "scuola", 600, 580)
	await snap("map_scuola")
	s = await at(m, 1, 0, "casa", 165, 195)
	await snap("map_casa")
	s.act()
	await secs(1.2)
	s.get_children().back().advance()
	await secs(0.5)
	s.get_children().back().advance()
	await secs(1.5)
	await snap("map_dialogo")


func s_choice(m: Control) -> void:
	game.new_game()
	game.chapter = 6
	var s: Control = cls("story_screen").new()
	s.setup(db.chapters[6]["steps"][1]["lines"].slice(4))
	await go(m, s)
	s.skip()
	await secs(0.5)
	await snap("choice")
	s.choose(0)
	await secs(0.2)
	for i in 3:
		s.advance()
		await process_frame
	await secs(0.3)
	await snap("choice_fx")


func s_world(m: Control) -> void:
	game.new_game()
	game.flags["riccardo"] = 1
	game.flags["zoe1"] = 1
	game.flags["pan1"] = 1
	game.flags["i_nico"] = 2
	var s := await at(m, 6, 0, "isola", 600, 520)
	await snap("map_isola")
	s._diary()
	await secs(0.2)
	await snap("map_diario")
	await at(m, 7, 0, "isola", 1000, 330)
	await snap("map_notte")
	await at(m, 4, 0, "porto", 1000, 350)
	await snap("map_faro")
	await at(m, 2, 2, "paese", 800, 480)
	await snap("map_pullman")
	await at(m, 2, 1, "spogliatoio", 240, 200)
	await snap("map_spogliatoio")
	await at(m, 10, 0, "scuola", 300, 560)
	await snap("map_fine")
	game.chapter = 7
	game.step = 9
	await go(m, cls("hub_screen").new())
	await snap("hub_new")


## La nazionale: menu, amichevoli, formazione, mappa, partita e cambi.
func s_slots(m: Control) -> void:
	for i in 2:
		game.use_slot(i)
		game.new_game()
		game.chapter = [7, 15][i]
		game.season = i + 1
		game.wins = 9 + i * 14
		game.save_game()
	var t := await go(m, cls("title_screen").new())
	await snap("slots_titolo")
	t._slots()
	await secs(0.3)
	await snap("slots")
	for i in 2:
		game.erase(i)
	game.use_slot(0)


func s_radio(m: Control) -> void:
	game.new_game()
	game.chapter = 5
	game.tutorial_done = true
	game.flags["stile_tigri"] = 1
	game.flags["regola_scatto"] = 1
	game.flags["regola_passaggio"] = 1
	game.flags["regola_cambia"] = 1
	m.play_match("tigri", 5, true)
	await secs(0.5)
	var v: Control = m._screen
	v.autoplay = true
	for i in 200:
		if v._radio.modulate.a > 0.9 and not v._busy:
			break
		await secs(0.1)
	await snap("radio_1")
	await secs(4.0)
	for i in 300:
		if v._radio.modulate.a > 0.9 and not v._busy:
			break
		await secs(0.1)
	await snap("radio_2")
	v.add_child(cls("options_panel").new())
	await secs(0.2)
	await snap("radio_opzioni")


func s_stadium(m: Control) -> void:
	game.new_game()
	game.chapter = 5
	game.tutorial_done = true
	var i := 0
	for t in ["tigri", "lupi", "auravia"]:
		i += 1
		game.flags["stile_" + t] = 1
		game.flags["regola_scatto"] = 1
		game.flags["regola_passaggio"] = 1
		game.flags["regola_cambia"] = 1
		game.flags["meteo_neve"] = 1
		m.play_match(t, 5 * i, true)
		await secs(0.6)
		var v: Control = m._screen
		v.autoplay = true
		await secs(1.5)
		v._quit = true
		root.get_node("Snd").heat([0.0, 0.7, 1.0][i - 1])
		if i > 1:
			v._stands.cheer(0)
		v.sim.ball = Vector2([500, 900, 1300][i - 1], 30 if i != 2 else 940)
		v.sim.carrier.pos = v.sim.ball
		v.sim.carrier = null
		await secs(1.6)
		await snap("stadio_%d" % i)


func s_versus(m: Control) -> void:
	game.new_game()
	for x: Array in [["lupi", 7], ["auravia", 14]]:
		game.chapter = x[1]
		game.recruit()
		game.tutorial_done = true
		m.play_match(x[0], 30, false)
		await secs(2.0)
		await snap("versus_" + x[0])
		m._screen._quit = true
		await secs(3.0)


func s_quick(m: Control) -> void:
	var v: Control = (await scene(m, "tigri"))[0]
	v._quit = false
	v.sim._duel_cd = 99.0
	while v._busy:
		await process_frame
	for i in 3:
		for k in 40:
			v.sim._duel_cd = 9.0
			await process_frame
			if v.sim.can_command() and k > 25:
				break
		await snap("quick_%d" % i)
		var to: Object = v.sim._best_target(v.sim.carrier) if v.sim.carrier else null
		v.sim.quick_pass(to)
		await secs(0.4)
		await snap("quick_volo%d" % i)
		await secs(0.7)
	v.sim._give(v.sim.teams[1][9])
	v.sim._duel_cd = 9.0
	await secs(0.5)
	await snap("quick_dif")
	v._quit = true


## Duello di corsa in campo, spiegazione compresa.
func s_run(m: Control) -> void:
	var v: Control = (await scene(m, "tigri"))[0]
	v._quit = false
	v.sim._duel_cd = 99.0
	while v._busy:
		await process_frame
	for i in 3:
		game.flags["regola_corsa"] = 1
		if i == 2:
			game.flags.erase("regola_corsa")
		var a: Object = v.sim.teams[i % 2][9]
		var d: Object = v.sim.teams[1 - i % 2][5]
		a.stun = 0.0
		d.stun = 0.0
		v.sim._give(a)
		a.pos = Vector2(800, 480)
		d.pos = a.pos + Vector2(10 if i % 2 == 0 else -10, 0)
		v.sim._duel_cd = 0.0
		await secs(0.35)
		await snap("run_%d" % i)
		v.sim._duel_cd = 9.0
		await secs(0.9)
	v._quit = true


func s_life(m: Control) -> void:
	game.new_game()
	game.flags["sa_camminare"] = 1
	var s := await at(m, 2, 2, "paese", 760, 500)
	var l: Object = s.life
	for i in l.birds.size():
		l.birds[i].home = s.me.position + Vector2(-90 + (i % 4) * 24, 40 + (i / 4) * 22)
		l.birds[i].pos = l.birds[i].home
		l.birds[i].left = i % 3 == 0
	l._gull = 5.2
	l._gull_dir = 1.0
	l._gull_y = s.me.position.y - 60
	s.set_process(false)
	await snap("viva_1")
	s.me.position += Vector2(-60, 20)
	await secs(0.35)
	await snap("viva_2")


func s_banter(m: Control) -> void:
	game.new_game()
	game.chapter = 8
	game.tutorial_done = true
	game.flags["regola_scatto"] = 1
	game.flags["regola_passaggio"] = 1
	game.flags["regola_cambia"] = 1
	game.flags["stile_lupi"] = 1
	for w: String in db.weather:
		game.flags["meteo_" + w] = 1
	m.play_match("lupi", 12, true)
	await secs(0.8)
	var v: Object = m._screen
	while v._busy:
		await process_frame
	v._hud.get_node("Obiettivi").free()
	v.sim._duel_cd = 9.0
	v._talk._show("lup4", "goal")
	await secs(0.3)
	await snap("battuta")
	await go(m, cls("title_screen").new())
	m._screen._open(cls("options_panel").new())
	await secs(0.3)
	await snap("battuta_opzioni")


func s_dash(m: Control) -> void:
	game.new_game()
	game.chapter = 8
	game.recruit()
	game.tutorial_done = true
	game.flags["regola_scatto"] = 1
	game.flags["regola_passaggio"] = 1
	game.flags["regola_cambia"] = 1
	for w: String in db.weather:
		game.flags["meteo_" + w] = 1
	game.flags["stile_lupi"] = 1
	game.flags["regola_scatto"] = 1
	game.flags["regola_passaggio"] = 1
	game.flags["regola_cambia"] = 1
	m.play_match("lupi", 12, true)
	await secs(0.8)
	var v: Object = m._screen
	while v._busy:
		await process_frame
	v.sim._duel_cd = 9.0
	v._joy_id = 0
	v._joy_from = Vector2(110, 250)
	v._joy = Vector2(1, 0.2)
	v.sim.start_dash(0)
	await secs(0.4)
	await snap("scatto")


func s_timing(m: Control) -> void:
	for x: Array in [["leo", false, 0.6, 9.0], ["dario", true, 1.13, 1.0]]:
		var r: Control = cls("timing_ring").new()
		r.who = x[0]
		r.keeper = x[1]
		m._screen.add_child(r)
		r.set_process(false)
		r._t = x[2]
		if x[3] == 1.0:
			r._judge("perfect")
			r._pop = 0.6
		r._ring.queue_redraw()
		await snap("tempo_" + x[0])
		r.queue_free()
	await go(m, cls("title_screen").new())
	m._screen._open(cls("options_panel").new())
	await secs(0.3)
	await snap("tempo_opzioni")


func s_held(m: Control) -> void:
	game.new_game()
	game.chapter = 8
	game.recruit()
	game.tutorial_done = true
	cls("versus").skip = true
	m.play_match("lupi", 12, true)
	await secs(2.5)
	var s: Object = m._screen.sim
	s.score = [2, 1]
	s.half = 2
	s.clock = 63.0
	s.events.clear()
	game.save_game()
	m._screen.keep()
	m.title()
	await secs(1.0)
	m._screen._continue()
	await secs(0.3)
	await snap("ripresa_chiede")
	m._screen._panel.yes.emit()
	await secs(1.3)
	await snap("ripresa_banner")
	await secs(2.5)
	await snap("ripresa_campo")


func s_daily(m: Control) -> void:
	game.new_game()
	game.chapter = 8
	game.stage = "match"
	game.daily = {"day": "", "team": "lupi", "won": Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400), "streak": 3}
	var h := await go(m, cls("hub_screen").new())
	await snap("sfida_menu")
	h._daily()
	await secs(0.3)
	await snap("sfida")


func s_packs(m: Control) -> void:
	game.new_game()
	seed(4)
	var x := await scene(m, "lupi")
	x[1].score = [3, 1]
	x[1].phase = 3
	game.cards = {"lup1": 1, "lup2": 1, "lup4": 1, "lup7": 1, "lup9": 2, "vol3": 1, "vol5": 1}
	var r: Control = cls("result_screen").new()
	r.setup(x[1], 19, true)
	await go(m, r)
	r.back()
	await secs(2.4)
	await snap("carte_bustina")
	var a := await go(m, cls("album_screen").new())
	a._team = 6
	a._set_tab(2)
	await secs(0.3)
	await snap("carte_album")
	a._detail("lup4")
	await secs(0.3)
	await snap("carte_scheda")
	a._tab = 0
	a._team = 0


func s_guide(m: Control) -> void:
	game.new_game()
	game.chapter = 5
	game.tutorial_done = true
	game.flags["stile_tigri"] = 1
	game.flags["regola_scatto"] = 1
	game.flags["regola_passaggio"] = 1
	game.flags["regola_cambia"] = 1
	await go(m, cls("hub_screen").new())
	var o: Control = cls("options_panel").new()
	m._screen.add_child(o)
	await secs(0.3)
	await snap("guida_opzioni")
	m.play_match("tigri", 5, true)
	await secs(3.0)
	m._screen._busy = false
	m._screen._on_pause()
	await secs(0.3)
	await snap("guida_pausa")
	m._screen.add_child(cls("guide_panel").new())
	await secs(0.3)
	await snap("guida_partita")
	var s := await at(m, 5, 0, "paese", 800, 480)
	s._diary()
	await secs(0.3)
	await snap("guida_diario")


func s_mapdrill(m: Control) -> void:
	game.new_game()
	game.flags["sa_camminare"] = 1
	game.chapter = 12
	game.fx_apply(["!flag:toni", "!flag:edda", "!flag:lara", "!flag:saverio", "!flag:pic1", "!flag:pic_c", "!flag:pic_r", "!flag:pic_s", "!flag:zoe1"])
	for x: Array in [["zoe", "paese", 500, 590], ["faro", "porto", 1090, 330]]:
		var s := await at(m, 12, 0, x[1], x[2], x[3])
		await snap("md_mappa_" + x[0])
		s.talk(cls("map_screen").lines_for(x[0]))
		await secs(0.4)
		var st: Control = s.get_child(-1)
		while st.stage == null:
			if st.choosing():
				st.choose(0)
			st.advance()
			await process_frame
		await snap("md_carta_" + x[0])
		st.stage.get_node("Card").queue_free()
		st.stage.game.start()
		await secs(1.5)
		await snap("md_gioco_" + x[0])
		st.stage.game.points = 6
		st.stage.game.finish()
		await secs(1.4)
		await snap("md_dopo_" + x[0])


func s_season(m: Control) -> void:
	game.new_game()
	game.chapter = db.chapters.size()
	var h := await go(m, cls("hub_screen").new())
	await snap("stagione_menu")
	h._season()
	await secs(0.3)
	await snap("stagione_conferma")


func s_weather(m: Control) -> void:
	game.new_game()
	game.tutorial_done = true
	for k: String in ["pioggia", "vento", "neve", "nebbia", "caldo"]:
		game.flags["meteo_" + k] = 1
		var v: Control = cls("match_view").new()
		var su: GDScript = cls("match_setup")
		v.setup(su.ours(), su.enemy("tigri", 5), {"weather": k, "seed": 4})
		await go(m, v)
		await secs(3.2)
		await snap("meteo_" + k)


func s_album(m: Control) -> void:
	game.new_game()
	game.chapter = db.chapters.size()
	game.recruit()
	game.flags["sogno"] = 1
	game.stars = 3
	game.wins = 31
	game.losses = 6
	game.goals = {"leo": 28, "nico": 19, "riccardo": 11, "pietro": 7, "mira": 5, "omar": 2}
	game.roster["leo"]["uses"] = {"tiro_cometa": 41}
	await at(m, 15, 0, "paese", 800, 480)
	m._screen._diary()
	await secs(0.3)
	await snap("album_diario")
	var s := await go(m, cls("album_screen").new())
	await snap("album_ricordi")
	s._set_tab(1)
	await secs(0.3)
	await snap("album_primati")
	s._sc.scroll_vertical = 999
	await secs(0.2)
	await snap("album_primati2")
	game.tally = {"saves": 44, "duels": 212, "assists": 21, "tech": 38, "clean": 9, "hat": 4, "big": 16, "perfect": 31}
	game.awards = {"wins": 1, "goals": 2, "saves": 1}
	s._set_tab(3)
	await secs(0.3)
	await snap("album_traguardi")
	s._set_tab(0)


func s_bans(m: Control) -> void:
	game.new_game()
	game.chapter = 5
	game.recruit()
	game.banned = ["bruno"]
	game.flags["stile_tigri"] = 1
	game.flags["regola_scatto"] = 1
	game.flags["regola_passaggio"] = 1
	game.flags["regola_cambia"] = 1
	await go(m, cls("squad_screen").new())
	m._screen._sel = "bruno"
	m._screen._refresh()
	await secs(0.3)
	await snap("squal_squadra")
	m._screen._set_tab(1)
	await secs(0.3)
	await snap("squal_modulo")
	game.tutorial_done = true
	m.play_match("tigri", 5, true)
	await secs(2.5)
	await snap("squal_partita")
	var s: Object = m._screen.sim
	s.score = [2, 1]
	s.phase = 3
	s.sent[0].append(s.teams[0].pop_at(3))
	var r: Control = cls("result_screen").new()
	r.setup(s, 5, true)
	await go(m, r)
	await snap("squal_risultato")


func s_dream(m: Control) -> void:
	game.new_game()
	game.flags["sa_camminare"] = 1
	game.chapter = db.chapters.size()
	for id: String in game.roster:
		game.roster[id]["lv"] = 38
	await go(m, cls("map_screen").new())
	m._screen.load_area("casa", Vector2(380, 230), "up")
	await secs(0.8)
	await snap("sogno_letto")
	for l: String in ["old10|happy|Oh, finalmente! Siamo in undici da un'ora e ci mancavano gli avversari.", "old8|determined|E io sono Ada. Se dici che le ragazze stanno a guardare, ti faccio un tunnel.", "old1|normal|Era dentro. Si vedeva benissimo."]:
		var s: Control = cls("story_screen").new()
		s.setup(["@bg:stadium_night", l])
		await go(m, s)
		await secs(1.6)
		await snap("sogno_" + l.get_slice("|", 0))
	m.play_dream()
	await secs(2.5)
	await snap("sogno_partita")


func s_national(m: Control) -> void:
	game.new_game()
	game.flags["riccardo"] = 1
	game.flags["sa_camminare"] = 1
	game.chapter = 10
	game.fx_apply(["!flag:toni", "!flag:tancredi", "!flag:edda", "!flag:lara", "!flag:saverio"])
	for i: Array in [[6, "lara"], [8, "edda"], [10, "tancredi"], [4, "saverio"]]:
		game.order[i[0]] = i[1]
	m._from_menu = true
	game.chapter = 11
	game.stage = "match"
	var s := await go(m, cls("hub_screen").new())
	await snap("naz_hub")
	s._friendly()
	await secs(0.2)
	await snap("naz_amichevoli")
	s = await go(m, cls("squad_screen").new())
	s._set_tab(1)
	await secs(0.2)
	await snap("naz_formazione")
	await at(m, 11, 1, "scuola", 300, 600)
	await secs(0.4)
	await snap("naz_scuola")
	await at(m, 11, 0, "porto", 600, 500)
	await secs(0.4)
	await snap("naz_porto")
	var st: Control = cls("story_screen").new()
	st.setup(db.chapters[10]["steps"][3]["lines"])
	await go(m, st)
	await secs(1.0)
	await snap("naz_dialogo")
	var v := await mk(m, "corallo")
	await secs(4.0)
	await snap("naz_partita")
	v._subs()
	await secs(0.3)
	v._panel._out = v.sim.teams[0][9]
	v._panel._refresh()
	await secs(0.2)
	await snap("naz_cambi")
	v._panel.close()
	var x := await scene(m, "corallo")
	x[2].goal({"p": x[1].teams[0][10], "team": 0, "minute": 23}, "DUE MARI 1 - 0 CORALLO")
	await secs(0.8)
	await snap("naz_gol")


func s_cup(m: Control) -> void:
	game.new_game()
	game.chapter = 15
	game.stars = 2
	m._from_menu = true
	await go(m, cls("hub_screen").new())
	await snap("cup_hub")
	m._screen._friendly()
	await secs(0.2)
	await snap("cup_amichevoli")
	await go(m, cls("cup_screen").new())
	await snap("cup_nuova")
	game.cup = {"star": 3, "round": 1, "teams": ["tigri", "draghi", "auravia"], "perks": ["panini"], "offer": []}
	await go(m, cls("cup_screen").new())
	await snap("cup_tabellone")
	game.cup["offer"] = ["fuoco", "capitano", "scoglio"]
	await go(m, cls("cup_screen").new())
	await snap("cup_scelta")
	await at(m, 15, 0, "scuola", 520, 310)
	await secs(0.4)
	await snap("cup_mappa")
	game.new_game()


func s_cards(m: Control) -> void:
	game.new_game()
	game.chapter = 3
	var x := await scene(m, "lupi")
	var v: Control = x[0]
	var sim: Object = x[1]
	for c in [1, 2]:
		v._scene("specials/arbitro", ["", "Cartellino giallo!", "Cartellino rosso!"][c], "Lamiera su Leo: ammonito", 1.9, c)
		await secs(0.8)
		await snap("card_%d" % c)
		await secs(2.0)
	sim.teams[1][3].yellow = 1
	sim.phase = 0
	sim._begin_duel(sim.by_id(0, "leo"), sim.teams[1][3])
	v._decide()
	await secs(0.5)
	await snap("card_duello")
	v = await mk(m, "lupi")
	v._quit = true
	await secs(1.0)
	v.sim.phase = 0
	v.sim._throw_in(0, Vector2(800, 30))
	v._decide()
	await secs(0.5)
	await snap("rimessa")


## Incarichi della nazionale: fumetti sulla mappa, targhe, pietre, foto e diario.
func s_quests(m: Control) -> void:
	game.new_game()
	for f in ["riccardo", "foto", "toni", "tancredi", "edda", "lara", "saverio", "tar1", "let1", "pie1"]:
		game.flags[f] = 1
	await at(m, 12, 0, "porto", 330, 600)
	await snap("quest_porto")
	await at(m, 12, 0, "scuola", 200, 600)
	await snap("quest_scuola")
	await at(m, 12, 0, "scuola", 960, 650)
	await snap("quest_targa")
	var s := await at(m, 12, 0, "paese", 860, 640)
	await snap("quest_paese")
	s._diary()
	await secs(0.3)
	await snap("quest_diario")
	game.flags["fot2"] = 1
	await at(m, 14, 0, "casa", 240, 150)
	await snap("quest_casa")


func s_surge(m: Control) -> void:
	game.new_game()
	game.chapter = 3
	var v := await mk(m, "lupi")
	game.flags["regola_slancio"] = 1
	while v._busy:
		await secs(0.05)
	v.sim.flow = [100.0, 60.0]
	v.sim._duel_cd = 9.0
	await secs(0.4)
	await snap("surge_pronto")
	v._on_surge()
	await secs(0.7)
	await snap("surge_annuncio")
	await secs(1.3)
	await snap("surge_corsa")
	v.sim.open_command()
	await secs(0.6)
	await snap("surge_comandi")


func s_tactics(m: Control) -> void:
	game.new_game()
	game.chapter = 11
	game.stage = "match"
	await go(m, cls("hub_screen").new())
	await snap("tact_hub")
	var q: Control = cls("squad_screen").new()
	q._tab = 1
	await go(m, q)
	await snap("tact_squadra")
	q._tactic()
	await secs(0.3)
	await snap("tact_scelta")
	var v := await mk(m, "lupi")
	while v._busy:
		await secs(0.05)
	v.goals = cls("match_goals").pick("lupi", false)
	v._on_pause()
	await secs(0.3)
	await snap("tact_pausa")


## Minigiochi dentro la storia.
func s_storydrill(m: Control) -> void:
	game.new_game()
	for x: Array in [[0, 1, 2.0], [1, 1, 1.0], [12, 0, 3.0], [11, 2, 0.3], [4, 1, 1.3], [5, 2, 1.5], [6, 1, 0.3], [7, 2, 0.4], [9, 2, 1.0], [10, 4, 1.5], [13, 1, 1.0], [14, 2, 0.3]]:
		var s: Control = cls("story_screen").new()
		s.setup(db.chapters[x[0]]["steps"][x[1]]["lines"])
		await go(m, s)
		while s.stage == null:
			if s.choosing():
				s.choose(0)
			s.advance()
			await process_frame
		if x[0] == 0:
			await snap("sd_carta")
		s.stage.game.rng.seed = 5
		s.stage.get_node("Card").queue_free()
		s.stage.game.start()
		await secs(x[2])
		await snap("sd_%d" % x[0])


func s_grades(m: Control) -> void:
	game.new_game()
	game.chapter = 5
	for id: String in game.roster:
		game.roster[id]["uses"] = {"tiro_cometa": 12, "scatto_cometa": 5, "supernova": 30}
	var x := await scene(m, "tigri")
	x[1]._begin_duel(x[1].by_id(0, "leo"), x[1].by_id(1, "tig2"))
	x[0]._decide()
	await secs(0.4)
	await snap("grade_duello")
	await go(m, cls("squad_screen").new())
	await snap("grade_squadra")
	x[1].by_id(0, "leo").used = {"tiro_cometa": 14}
	x[1].score = [2, 1]
	x[1].clock = 90.0
	var r: Control = cls("result_screen").new()
	r.setup(x[1], 10, false)
	await go(m, r)
	await snap("grade_risultato")


func s_hearts(m: Control) -> void:
	game.new_game()
	game.wins = 3
	game.coins = 400
	for x: Array in [["nico", 3], ["bruno", 5], ["mira", 1]]:
		game.flags["i_" + x[0]] = x[1]
	var s := await at(m, 5, 0, "paese", 1060, 420)
	await snap("cuori_mappa")
	s._diary()
	await secs(0.3)
	await snap("cuori_diario")
	var q: Control = cls("invite_screen").new()
	q._sel = "nico"
	await go(m, q)
	await snap("cuori_invito")
