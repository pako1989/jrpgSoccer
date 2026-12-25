extends Control
## Cambia le schermate e segue il filo della storia.

static var I: Control
var _screen: Control
var _fade: ColorRect
var _busy := false
var _from_menu := false
var _held := {}              # partita da riprendere, usata dalla prossima _prepare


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
			Game.save_game()
			_screen.keep()
			_screen.back()
		elif not _screen is TitleScreen:
			Game.save_game()


func title() -> void:
	_from_menu = false
	show_screen(TitleScreen.new())


## Torna alla mappa, o al menu se si era partiti da li'.
func hub() -> void:
	Game.save_game()
	show_screen(HubScreen.new() if _from_menu else MapScreen.new())


func menu() -> void:
	_from_menu = true
	hub()


func to_map() -> void:
	_from_menu = false
	hub()


## Prosegue la storia: la prossima tappa oppure la partita.
func story() -> void:
	_from_menu = false
	if Game.finished():
		hub()
		return
	var ch: Dictionary = DB.chapters[Game.chapter]
	var st := Game.now()
	var s := StoryScreen.new()
	if st.has("match"):
		var seen := "pre_%d" % Game.chapter
		var go := play_match.bind(ch["opponent"], Game.rival_level(ch), false)
		if ch["pre"].is_empty() or Game.flags.has(seen):
			go.call()
			return
		s.setup(ch["pre"])
		s.done.connect(func() -> void:
			Game.flags[seen] = 1
			go.call())
	else:
		if Game.step == 0:
			s.setup(st["lines"], "Capitolo %d" % (Game.chapter + 1), ch["title"])
		else:
			s.setup(st["lines"])
		s.done.connect(func() -> void:
			if st.has("go"):
				Game.place(st["go"][0], st["go"][1], st["go"][2])
			Game.step += 1
			hub())
	show_screen(s)


## Prepara la partita e il biglietto per ritrovarla se l'app viene chiusa.
func _prepare(v: MatchView, kind: String, args: Array, t0: Dictionary, t1: Dictionary, opts: Dictionary) -> void:
	v.ticket = {"kind": kind, "args": args}
	if _held.is_empty():
		v.setup(t0, t1, opts)
	else:
		v.setup(_held["t0"], _held["t1"], _held["opts"])
		v.resume(_held["state"])
		_held = {}
	v.finished.connect(func(_s: MatchSim) -> void: Held.drop())


## Riprende la partita interrotta, letta da Held.
func resume(d: Dictionary) -> void:
	_held = d
	callv({"match": "play_match", "dream": "play_dream", "cup": "play_cup", "daily": "play_daily"}[d["kind"]], d["args"])


func play_match(team: String, level: int, friendly: bool) -> void:
	var v := MatchView.new()
	var ch: Dictionary = {} if friendly else DB.chapters[Game.chapter]
	var night: bool = ch.get("stadium", "day") == "night"
	_prepare(v, "match", [team, level, friendly], MatchSetup.ours(team), MatchSetup.enemy(team, level, 1.0 if friendly else Game.foe_boost(team)), {"knockout": ch.get("knockout", false), "night": night, "weather": Weather.pick(team, ch), "tutorial": not Game.tutorial_done, "scout": team, "goals": MatchGoals.pick(team, friendly)})
	if not friendly:
		v.story_halftime = func(sim: MatchSim) -> void: await _halftime(v, sim, ch)
	v.finished.connect(func(sim: MatchSim) -> void:
		if sim == null:
			hub()
			return
		Game.tutorial_done = true
		_after(sim, team, level, friendly, v.goals))
	var big: bool = team in ["falco", "lago", "lupi", "giaguari", "eclissi", "albione", "auravia"] and not friendly
	Snd.music("world" if Game.chapter >= Game.NATIONAL and team != "auravia" else ("boss" if big else "match"))
	show_screen(v)


## Una scena breve che poi torna da dove si era.
func scene(lines: Array, place: String) -> void:
	var s := StoryScreen.new()
	s.setup(["@bg:" + place] + lines)
	s.done.connect(hub)
	show_screen(s)


## Una scena gia' vista, dall'album: si torna li' e non cambia niente.
func remember(lines: Array, title: String) -> void:
	var s := StoryScreen.new()
	s.memory = true
	s.setup(lines, "Ricordi" if title != "" else "", title)
	s.done.connect(func() -> void: show_screen(AlbumScreen.new()))
	show_screen(s)


## La partita sognata contro la squadra del nonno, dopo il finale. Si puo' rifare ogni notte.
func dream() -> void:
	var s := StoryScreen.new()
	s.setup(DB.dream["again" if Game.flags.has("sogno_visto") else "pre"])
	s.done.connect(func() -> void:
		Game.flags["sogno_visto"] = 1
		play_dream())
	show_screen(s)


func play_dream() -> void:
	var team: String = DB.dream["team"]
	var level := maxi(int(DB.dream["level"]), int(Game.avg_level()))
	var v := MatchView.new()
	_prepare(v, "dream", [], MatchSetup.ours(team), MatchSetup.enemy(team, level), {"knockout": true, "night": true, "scout": team, "goals": MatchGoals.pick(team, true)})
	v.finished.connect(func(sim: MatchSim) -> void:
		if sim == null:
			hub()
			return
		var won := sim.winner() == 0
		var r := ResultScreen.new()
		r.setup(sim, level, true, v.goals)
		Game.sessions += 1
		var end := "lose"
		if won:
			Game.wins += 1
			end = "rewin"
			if not Game.flags.has("sogno"):
				end = "win"
				Game.flags["sogno"] = 1
				Game.coins += int(DB.dream["coins"])
				Game.learn("prima_cometa")       # subito: chi chiude il gioco durante la scena non la perde
		else:
			Game.losses += 1
		Game.save_game()
		r.done.connect(func() -> void:
			var s := StoryScreen.new()
			s.setup(DB.dream[end])
			s.done.connect(hub)
			show_screen(s))
		show_screen(r))
	Snd.music("dream")
	show_screen(v)


## Coppa della Cometa: il tabellone e la partita del turno.
func cup() -> void:
	Game.save_game()
	show_screen(CupScreen.new())


func play_cup() -> void:
	var team := Cup.rival()
	var level := Cup.level()
	var v := MatchView.new()
	_prepare(v, "cup", [], Cup.boost(MatchSetup.ours(team)), MatchSetup.enemy(team, level, Cup.even(team)),
		{"knockout": true, "night": int(Game.cup["round"]) == 2, "weather": Weather.pick(team), "scout": team, "goals": MatchGoals.pick(team, true)})
	v.finished.connect(func(sim: MatchSim) -> void:
		if sim == null:
			cup()
			return
		var won := sim.winner() == 0
		var r := ResultScreen.new()
		r.setup(sim, level, true, v.goals)
		Game.sessions += 1
		if won:
			Game.wins += 1
		else:
			Game.losses += 1
		var s := CupScreen.new()
		s.won_star = int(Game.cup["star"])
		s.won_coins = Cup.prize(s.won_star)
		s.news = Cup.played(won)
		Game.save_game()
		r.done.connect(show_screen.bind(s))
		show_screen(r))
	Snd.music("boss" if int(Game.cup["round"]) == 2 else "match")
	show_screen(v)


func play_daily() -> void:
	var team := Daily.rival()
	var level := Daily.level()
	var rule := Daily.rule()
	var v := MatchView.new()
	_prepare(v, "daily", [], MatchSetup.ours(team), MatchSetup.enemy(team, level, Daily.boost()),
		{"knockout": rule in ["golden", "rigori"], "weather": "sereno" if rule == "rigori" else Weather.pick(team), "scout": team, "rule": rule})
	v.finished.connect(func(sim: MatchSim) -> void:
		if sim == null:
			hub()
			return
		var r := ResultScreen.new()
		r.setup(sim, level, true)
		if Daily.beaten(sim):
			r._coins += Daily.win()
			var n := Daily.streak()
			r.extra = "Sfida vinta!" if n < 2 else "Sfida vinta, %d giorni di fila!" % n
			Game.sessions += 1
		else:
			r.extra = "Sfida persa: puoi riprovare fino a mezzanotte."
		if sim.winner() == 0:
			Game.wins += 1
		elif sim.winner() == 1:
			Game.losses += 1
		Game.save_game()
		r.done.connect(hub)
		show_screen(r))
	Snd.music("boss")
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


func _after(sim: MatchSim, team: String, level: int, friendly: bool, goals: Array) -> void:
	var won := sim.winner() == 0
	var r := ResultScreen.new()
	r.setup(sim, level, friendly, goals)
	if won:
		Game.wins += 1
	elif sim.winner() == 1:
		Game.losses += 1
	if won and not friendly:
		Game.sessions += 3
		var ch: Dictionary = DB.chapters[Game.chapter]
		Game.chapter += 1
		Game.step = 0
		if Game.finished() or Game.chapter == Game.NATIONAL:
			Game.place("paese", 640, 560)
		elif Game.away():
			Game.place("isola", 650, 380)
		elif Game.chapter > 1:
			Game.place("paese", 800, 480)
		r.done.connect(func() -> void:
			var s := StoryScreen.new()
			s.setup(ch["outro"])
			s.done.connect(hub)
			show_screen(s))
	else:
		Game.sessions += 1
		if won and not Game.at_stake(team).is_empty():       # chi era in palio entra in nazionale
			Game.flags["rec_" + team] = 1
			Game.recruit()
			r.done.connect(func() -> void:
				var s := StoryScreen.new()
				s.setup(DB.joins[team])
				s.done.connect(hub)
				show_screen(s))
		else:
			r.done.connect(hub)
	Game.save_game()
	show_screen(r)
