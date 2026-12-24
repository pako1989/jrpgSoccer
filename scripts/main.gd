extends Control
## Cambia le schermate e segue il filo della storia.

static var I: Control
var _screen: Control
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	I = self
	theme = UI.theme()
	RenderingServer.set_default_clear_color(Color("0c1230"))
	_fade = ColorRect.new()
	_fade.color = Color("0c1230")
	_fade.z_index = 100
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full(_fade))
	get_tree().auto_accept_quit = true
	show_screen(TitleScreen.new())


func show_screen(s: Control) -> void:
	if _busy:
		s.queue_free()
		return
	_busy = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.18 if _screen else 0.0)
	await t.finished
	if _screen:
		_screen.queue_free()
		await get_tree().process_frame
		DB.free_textures()
	_screen = s
	add_child(UI.full(s))
	move_child(_fade, -1)
	t = create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.22)
	_busy = false
	await t.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _screen and _screen.has_method("back"):
			_screen.back()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		if _screen is MatchView:
			_screen.back()
		elif not _screen is TitleScreen:
			Game.save_game()


func title() -> void:
	show_screen(TitleScreen.new())


func hub() -> void:
	Game.save_game()
	show_screen(HubScreen.new())


## Prosegue la storia dal punto salvato.
func story() -> void:
	if Game.finished():
		hub()
		return
	var ch: Dictionary = DB.chapters[Game.chapter]
	if Game.stage == "intro":
		var s := StoryScreen.new()
		s.setup(ch["intro"], "Capitolo %d" % (Game.chapter + 1), ch["title"])
		s.done.connect(func() -> void:
			for t: String in ch.get("learn_intro", []):
				Game.learn(t)
			Game.stage = "match"
			hub())
		show_screen(s)
	else:
		play_match(ch["opponent"], int(DB.teams[ch["opponent"]]["level"]), false)


func play_match(team: String, level: int, friendly: bool) -> void:
	var v := MatchView.new()
	var ch: Dictionary = {} if friendly else DB.chapters[Game.chapter]
	var night: bool = ch.get("stadium", "day") == "night"
	v.setup(MatchSetup.ours(), MatchSetup.enemy(team, level), {"knockout": ch.get("knockout", false), "night": night, "tutorial": not Game.tutorial_done})
	if not friendly:
		v.story_halftime = func(sim: MatchSim) -> void: await _halftime(v, sim, ch)
	v.finished.connect(func(sim: MatchSim) -> void:
		if sim == null:
			hub()
			return
		Game.tutorial_done = true
		_after(sim, team, level, friendly))
	Snd.music("boss" if team in ["falco", "lago"] and not friendly else "match")
	show_screen(v)


func _halftime(v: MatchView, sim: MatchSim, ch: Dictionary) -> void:
	for t: String in ch.get("learn_half", []):
		Game.learn(t)
		for p: MatchSim.Player in sim.teams[0]:       # la tecnica vale gia' nel secondo tempo
			if DB.techs[t]["who"].has(p.id) and not t in p.techs:
				p.techs.append(t)
	if v.autoplay:
		return
	var s := StoryScreen.new()
	s.embedded = true
	s.setup(["@bg:locker"] + (ch["half_win"] if sim.score[0] > sim.score[1] else ch["half_lose"]))
	v.add_child(s)
	await s.done
	s.queue_free()


func _after(sim: MatchSim, team: String, level: int, friendly: bool) -> void:
	var won := sim.winner() == 0
	var r := ResultScreen.new()
	r.setup(sim, level, friendly)
	if won:
		Game.wins += 1
	elif sim.winner() == 1:
		Game.losses += 1
	if won and not friendly:
		Game.sessions += 3
		var ch: Dictionary = DB.chapters[Game.chapter]
		Game.chapter += 1
		Game.stage = "intro"
		r.done.connect(func() -> void:
			var s := StoryScreen.new()
			s.setup(ch["outro"])
			s.done.connect(hub)
			show_screen(s))
	else:
		Game.sessions += 1
		r.done.connect(hub)
	Game.save_game()
	show_screen(r)
