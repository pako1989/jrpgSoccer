## Memoria delle immagini, nodi e disegni di ogni schermata: xvfb-run godot --path . --script res://tests/perf.gd
extends SceneTree
func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	var db: Node = root.get_node("DB")
	game.save_path = "user://perf.json"
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	await rep("titolo")
	game.new_game()
	game.chapter = db.chapters.size()
	game.tutorial_done = true
	for n in ["map_screen", "hub_screen", "squad_screen", "shop_screen", "invite_screen", "album_screen", "training_screen"]:
		main.show_screen(load("res://scripts/%s.gd" % n).new())
		await rep(n)
	main.play_match("auravia", 38, true)
	await rep("partita")
	var v: Control = main._screen
	v.autoplay = true
	for i in 14:
		await create_timer(5.0).timeout
		await rep("partita +%d" % (i * 5 + 5), false)
	var by := {}
	for p: String in db._tex:
		var x: Texture2D = db._tex[p]
		if x:
			var d := p.get_slice("/", 0)
			by[d] = by.get(d, Vector2()) + Vector2(1, x.get_width() * x.get_height() * 4 / 1048576.0)
	print(by)
	quit()
func rep(n: String, w := true) -> void:
	var t := Time.get_ticks_usec()
	var worst := 0.0
	var k := 0
	var c := 0.0
	var end := Time.get_ticks_msec() + (1500 if w else 1000)
	while Time.get_ticks_msec() < end:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - t) / 1000.0)
		t = now
		k += 1
		c += Performance.get_monitor(Performance.TIME_PROCESS) * 1000
	print("%-18s tex %4d MB  nodi %4d  draw %3d  script medio %.2f ms  peggiore %.0f ms" % [n, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), c / k, worst])
