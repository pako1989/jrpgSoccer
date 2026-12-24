extends SceneTree
## Simula molte partite IA contro IA e stampa le medie: godot --headless --path . --script res://tests/balance.gd

func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	var db: Node = root.get_node("DB")
	var setup: GDScript = load("res://scripts/match_setup.gd")
	var sim_s: GDScript = load("res://scripts/match_sim.gd")
	var n := 24
	var t0 := Time.get_ticks_msec()
	var only := OS.get_cmdline_user_args()
	for row: Array in [["molo", 1, 1, []], ["tigri", 4, 4, ["tiro_cometa"]], ["lago", 7, 7, ["tiro_cometa", "cometa_gemella"]], ["volpi", 9, 10, ["tiro_cometa", "cometa_gemella"]], ["falco", 12, 13, ["tiro_cometa", "cometa_gemella", "supernova"]], ["falco", 12, 11, ["tiro_cometa", "cometa_gemella"]]]:
		if not only.is_empty() and not row[0] in only:
			continue
		game.new_game()
		for id: String in game.roster:
			game.roster[id]["lv"] = row[2]
			game.roster[id]["techs"] = db.techs_at(id, row[2])
		for t: String in row[3]:
			game.learn(t)
		var g := [0, 0]
		var s := [0, 0]
		var w := [0, 0, 0]
		var duels := 0
		for i in n:
			var m: Object = sim_s.new()
			m.human = [false, false]
			m.setup(setup.ours(), setup.enemy(row[0], row[1]), i + 1)
			while m.phase != 3:
				m.tick(1.0 / 20.0)
				for e: Dictionary in m.events:
					if e["type"] == "duel":
						duels += 1
				m.events.clear()
			for k in 2:
				g[k] += m.score[k]
				s[k] += m.shots[k]
			w[m.winner() if m.winner() >= 0 else 2] += 1
		print("%-6s lv%d vs noi lv%d: gol %.1f-%.1f tiri %.1f-%.1f duelli %.1f  V/S/P %s" % [row[0], row[1], row[2], g[0] / float(n), g[1] / float(n), s[0] / float(n), s[1] / float(n), duels / float(n), w])
	print("ms ", Time.get_ticks_msec() - t0)
	quit()
