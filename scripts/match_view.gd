class_name MatchView
extends Control
## Schermata della partita: campo, comandi touch, menu dei duelli, scene d'azione.

signal finished(sim: MatchSim)

const SPRINT := "SCATTO fa correre molto più forte per un attimo, con il pallone o in difesa. Costa energia, poi bisogna riprendere fiato."
const M := 120.0          # margine del campo nella texture
const TYPE_COL := {"dribble": Color("3f8fe0"), "pass": Color("35a86a"), "onetwo": Color("2f9aa8"), "shot": Color("e0503a"),
	"tackle": Color("e0503a"), "intercept": Color("3f8fe0"), "block": Color("b07a3a"), "save": Color("35a86a"), "cancel": Color("5a648c"), "pen": Color("f07a20")}

var sim := MatchSim.new()
var chapter: Dictionary = {}
var night := false
var scout := ""               # squadra avversaria di cui spiegare lo stile
var tutorial := false
var autoplay := false         # per i test: sceglie da solo
var story_halftime := Callable()

var _badge: Weather            # simbolo del meteo
var _out: Array = []          # squalificati e chi li sostituisce
var _world: Node2D
var _actors: Node2D
var _marks: Node2D
var _fx: FieldFx
var _spr := {}
var _anim := {}
var _slip := {}               # scarto da recuperare dopo un duello di corsa, per non far saltare le figure
var _ball: Sprite2D
var _shadow: Node2D
var _hud: Control
var _score: Label
var _clock: Label
var _radar: Control
var _edges: Control           # compagni liberi fuori dallo schermo
var _name: Label
var _gp: ProgressBar
var _cmd: Button
var _swap: Button            # CAMBIA difensore
var _go: Button              # SLANCIO!
var _run: Button             # SCATTO
var _flowbar: Control
var _pause: Button
var _radio: Radio
var _talk: Banter             # battute in campo
var _stands: Stadium
var _colors: Array = []       # maglia e finiture delle due squadre, per i tifosi
var _crowd := 10.0            # piu' la squadra e' forte, piu' gente c'e'
var _cut: Cutscene
var _panel: Control
var _busy := true
var _joy_id := -99
var _joy_from := Vector2.ZERO
var _joy := Vector2.ZERO
var _joy_node: Control
var _joy_at := 0.0            # quando e quanto si e' mosso il dito: un colpetto e' un passaggio
var _joy_far := 0.0
var _mates: Array = []        # compagni a cui passare al volo: p, risk, off, edge (solo se fuori schermo)
var _mates_at := 0.0
var _cam := Vector2(800, 480)
var _seen := {}
var _t := 0.0
var _quit := false
var goals: Array = []         # obiettivi facoltativi, vedi MatchGoals
var _told := {}
var ticket := {}              # che partita e', per riprenderla se l'app viene chiusa: vedi Held
var _last := {}               # ultimo momento buono da cui riprendere
var _last_t := 0.0
var _break := false           # intervallo in corso
var _again := false           # partita ripresa


func setup(t0: Dictionary, t1: Dictionary, opts: Dictionary) -> void:
	ticket.merge({"t0": t0, "t1": t1, "opts": opts})
	sim.half_seconds = [60.0, 80.0, 110.0][Game.options["half"]]
	sim.hint_truth = MatchSetup.difficulty()["hint"]
	sim.ai_tech = MatchSetup.difficulty()["tech"]
	sim.knockout = opts.get("knockout", false)
	scout = opts.get("scout", "")
	goals = opts.get("goals", [])
	night = opts.get("night", false)
	tutorial = opts.get("tutorial", false)
	_out = t0.get("out", [])
	var foe: Dictionary = DB.teams[DB.people[t1["players"][0]["id"]]["team"]]
	for c: Dictionary in [Game.club(), foe]:
		_colors.append([Color(c["shirt"]), Color(c["trim"])])
	_crowd = float(foe["level"])
	sim.setup(t0, t1, opts.get("seed", 0))
	sim.set_weather(opts.get("weather", "sereno"))
	if opts.has("rule"):
		sim.play_by(opts["rule"])


## Rimette la partita com'era quando si e' interrotta. Dopo setup.
func resume(state: Dictionary) -> void:
	sim.thaw(state)
	_seen = state["seen"]
	_again = true
	_last = state
	for g: Dictionary in goals:
		if MatchGoals.met(g, sim):
			_told[g["k"]] = true


func _photo() -> void:
	if _break or sim.events.any(func(e: Dictionary) -> bool: return e["type"] == "halftime"):
		return
	var s := sim.freeze()
	if not s.is_empty():
		s["seen"] = _seen.duplicate()
		_last = s


## Scrive la partita su file: l'app sta per andare in secondo piano e il telefono potrebbe chiuderla.
func keep() -> void:
	if _quit or not ticket.has("kind"):
		return
	if sim.phase == MatchSim.Phase.RUN:
		_photo()
	if not _last.is_empty():
		Held.write(ticket.merged({"state": _last, "day": Daily.today()}))


func _ready() -> void:
	UI.full(self)
	clip_contents = true
	_world = Node2D.new()
	add_child(_world)
	var pitch := Sprite2D.new()
	pitch.texture = DB.tex("bg/pitch")
	pitch.centered = false
	pitch.position = Vector2(-M, -M)
	pitch.scale = Vector2.ONE * 1840.0 / pitch.texture.get_width()
	pitch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_world.add_child(pitch)
	_stands = Stadium.new(sim, _colors, clampf(0.45 + _crowd / 40.0, 0.5, 0.97))
	_world.add_child(_stands)
	_stands.modulate = Color(0.9, 0.9, 0.95)          # un po' in ombra: si devono vedere prima i giocatori
	if night:
		pitch.modulate = Color(0.72, 0.76, 0.98)
		_stands.modulate = Color(0.7, 0.72, 0.92)
	_marks = Node2D.new()
	_marks.draw.connect(_draw_marks)
	_world.add_child(_marks)
	_fx = FieldFx.new(sim)
	_world.add_child(_fx)
	_actors = Node2D.new()
	_actors.y_sort_enabled = true
	_world.add_child(_actors)
	for t in 2:
		for p: MatchSim.Player in sim.teams[t]:
			_add_sprite(p)
	_ball = Sprite2D.new()
	_ball.texture = DB.art("ui_hd/ball12")
	_ball.hframes = 8
	_ball.scale = Vector2.ONE * 12.0 / _ball.texture.get_height()
	_ball.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_actors.add_child(_ball)
	_world.add_child(_fx.air)
	if sim.weather != "sereno":
		add_child(UI.full(Weather.make(sim)))
	_build_hud()
	_cut = Cutscene.new()
	_cut.night = night
	add_child(_cut)
	_cam = sim.ball
	_sync(0.0)
	resized.connect(_layout)
	_layout()
	Snd.crowd(true)
	_intro.call_deferred()


func _add_sprite(p: MatchSim.Player) -> void:
	var s := Sprite2D.new()
	DB.dress(s, p.id, Vector2(0, -18), true)
	_actors.add_child(s)
	_spr[p] = s
	_anim[p] = randf() * 4


## Apre i cambi e poi aggiorna le figure in campo.
func _subs(title := "Sostituzioni") -> void:
	var before := sim.off[0].size() as int
	var p := SubsPanel.new(sim, title)
	add_child(p)
	_panel = p
	await p.closed
	_panel = null
	for o: MatchSim.Player in sim.off[0]:
		_drop(o)
	for q: MatchSim.Player in sim.teams[0]:
		if not _spr.has(q):
			_add_sprite(q)
	if sim.off[0].size() > before:
		_sync(0.0)
		var names: Array = []
		for o: MatchSim.Player in sim.off[0].slice(before):
			names.append("%s per %s" % [sim.teams[0][o.idx].short, o.short])
		await _cut.banner("Cambio!", ", ".join(names))


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Snd.crowd(false)


func _intro() -> void:
	if _again:
		_talk._queue.clear()
		await _cut.banner("Si riprende!", "%s %d - %d %s" % [sim.names[0], sim.score[0], sim.score[1], sim.names[1]])
		_cut.end()
		_busy = false
		return
	if not autoplay and not Versus.skip:
		await _versus()
	Snd.play("whistle")
	await _cut.banner("%s  -  %s" % [sim.names[0], sim.names[1]], Daily.RULES[sim.rule]["name"] + "!" if sim.rule != "" else ("Primo tempo: calcio d'inizio!" if sim.weather == "sereno" else DB.weather[sim.weather]["name"] + ": calcio d'inizio!"))
	sim.events = sim.events.filter(func(e: Dictionary) -> bool: return e["type"] != "kickoff")
	if tutorial:
		await tip("mister", "La palla è nostra! Trascina il dito sulla metà sinistra dello schermo per guidare chi ha il pallone. Se non tocchi nulla, corre da solo verso la porta.")
		await tip("mister", "Con COMANDI fermi l'azione quando vuoi, per passare o tirare. Quando un avversario ti raggiunge, si apre il duello.")
		await _tip_once("scatto", SPRINT)
	elif scout != "" and not Game.flags.has("stile_" + scout):      # la prima volta Elia spiega come giocano
		Game.flags["stile_" + scout] = 1
		await tip("elia", DB.styles[scout]["tip"])
	if sim.weather != "sereno" and not Game.flags.has("meteo_" + sim.weather):
		Game.flags["meteo_" + sim.weather] = 1
		await tip("gemma", DB.weather[sim.weather]["tip"])
	if not tutorial:
		await _tip_once("scatto", SPRINT)
	for x: Array in _out:
		await tip("mister", "%s è squalificato per il rosso dell'altra volta. Al suo posto gioca %s." % [DB.people[x[0]]["short"], DB.people[x[1]]["short"]])
	_show_goals()
	_busy = false


## I due capitani si guardano negli occhi prima del fischio.
func _versus() -> void:
	var id: String = DB.people[sim.teams[1][0].id]["team"]
	var foe: Dictionary = DB.teams[id]
	var star: String = foe.get("star", foe["players"][9]["id"])
	var us := Game.club()
	var v := Versus.new()
	v.ours = {"name": us["name"], "col": _colors[0][0], "trim": _colors[0][1], "who": "leo" if sim.by_id(0, "leo") else sim.teams[0][9].id, "line": "Livello medio %d" % roundi(Game.avg_level())}
	v.theirs = {"name": foe["name"], "col": _colors[1][0], "trim": _colors[1][1], "who": star, "line": "%s, %s" % [DB.people[star]["short"], DB.styles[id]["name"].to_lower()] if DB.styles.has(id) else DB.people[star]["short"]}
	if sim.rule != "":
		v.note = "Sfida del giorno: " + Daily.RULES[sim.rule]["name"].to_lower()
	else:
		v.note = ("Eliminazione diretta" if sim.knockout else "") + (", " if sim.knockout and sim.weather != "sereno" else "") + ("" if sim.weather == "sereno" else DB.weather[sim.weather]["name"].to_lower() if sim.knockout else DB.weather[sim.weather]["name"])
	add_child(v)
	await v.done


## All'inizio gli obiettivi restano qualche secondo a sinistra, senza fermare il gioco.
func _show_goals() -> void:
	if goals.is_empty():
		return
	var pc := PanelContainer.new()
	pc.name = "Obiettivi"
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UI.vbox(1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(v)
	v.add_child(UI.label("Obiettivi (monete)", 17, UI.GOLD))
	for g: Dictionary in goals:
		v.add_child(MatchGoals.row(g, sim))
	_hud.add_child(pc)
	_radio.under = pc
	_talk.under = pc
	pc.position = Vector2(10 + UI.safe(self).x, 46)
	var t := pc.create_tween()
	t.tween_interval(6.0)
	t.tween_property(pc, "modulate:a", 0.0, 0.5)
	t.tween_callback(pc.queue_free)


## Avvisa quando un obiettivo e' appena stato raggiunto.
func _check_goals() -> void:
	for g: Dictionary in goals:
		if not _told.has(g["k"]) and sim.phase != MatchSim.Phase.DONE and MatchGoals.met(g, sim):
			_told[g["k"]] = true
			var l := UI.label("Obiettivo: %s! +%d" % [MatchGoals.text(g), g["coins"]], 22, UI.GREEN, 7)
			_hud.add_child(l)
			_radio.under = l
			l.reset_size()
			l.position = Vector2((size.x - l.size.x) / 2, 46 + 26 * (_told.size() - 1))
			Snd.play("perfect")
			var t := l.create_tween()
			t.tween_interval(3.0)
			t.tween_property(l, "modulate:a", 0.0, 0.5)
			t.tween_callback(l.queue_free)


# ---------------------------------------------------------------- interfaccia

func _build_hud() -> void:
	_hud = Control.new()
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full(_hud))
	var top := PanelContainer.new()
	top.name = "Top"
	top.add_theme_stylebox_override("panel", UI.box(Color("101840e0"), UI.CREAM, 2, 4, 10))
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UI.hbox(10)
	_clock = UI.label("0'", 20, UI.GOLD)
	_clock.custom_minimum_size.x = 70
	_score = UI.label("", 22)
	h.add_child(_clock)
	h.add_child(_score)
	top.add_child(h)
	_hud.add_child(top)
	_radar = Control.new()
	_radar.custom_minimum_size = Vector2(128, 77)
	_radar.size = Vector2(128, 77)
	_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar.draw.connect(_draw_radar)
	_hud.add_child(_radar)
	_edges = Control.new()
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edges.draw.connect(_draw_edges)
	_hud.add_child(_edges)
	_name = UI.label("", 20, Color.WHITE, 6)
	_hud.add_child(_name)
	_gp = UI.bar(100, 100, UI.GOLD, Vector2(110, 8))
	_gp.size = Vector2(110, 8)
	_hud.add_child(_gp)
	_cmd = UI.button("COMANDI", _on_command, Vector2(118, 58))
	_cmd.add_theme_font_size_override("font_size", 26)
	_cmd.size = Vector2(118, 58)
	_hud.add_child(_cmd)
	_swap = UI.button("CAMBIA", _on_swap, Vector2(118, 58), Color("7a52c8"))
	_swap.add_theme_font_size_override("font_size", 24)
	_swap.size = Vector2(118, 58)
	_hud.add_child(_swap)
	_go = UI.button("SLANCIO!", _on_surge, Vector2(118, 48), Color("c89a10"))
	_go.add_theme_font_size_override("font_size", 24)
	_go.size = Vector2(118, 48)
	_go.pivot_offset = _go.size / 2
	_go.hide()
	_hud.add_child(_go)
	_run = UI.button("SCATTO", _on_dash, Vector2(84, 58), Color("2f8fc0"))
	_run.add_theme_font_size_override("font_size", 20)
	_run.size = Vector2(84, 58)
	_run.draw.connect(func() -> void:             # si riempie mentre riprende fiato
		var k: float = 1.0 - sim.dash_cd[0] / MatchSim.DASH_CD
		if k < 1.0:
			_run.draw_rect(Rect2(8, 48, 68 * k, 4), UI.GOLD))
	_hud.add_child(_run)
	_flowbar = Control.new()
	_flowbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flowbar.draw.connect(_draw_flow)
	_hud.add_child(_flowbar)
	_pause = UI.button("II", _on_pause, Vector2(40, 34), Color("5a648c"))
	_pause.size = Vector2(40, 34)
	_hud.add_child(_pause)
	if sim.weather != "sereno":
		_badge = Weather.make(sim, true)
		_badge.size = Vector2(34, 34)
		_hud.add_child(_badge)
	_radio = Radio.new(sim)
	_radio.visible = Game.options["radio"] and not tutorial
	_hud.add_child(_radio)
	var foe: Dictionary = DB.teams[DB.people[sim.teams[1][0].id]["team"]]
	_talk = Banter.new(sim, foe.get("star", foe["players"][9]["id"]))
	_talk.visible = Game.options["talk"] and not tutorial
	_hud.add_child(_talk)
	_joy_node = Control.new()
	_joy_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_node.draw.connect(_draw_joy)
	_hud.add_child(_joy_node)


func _layout() -> void:
	var sf := UI.safe(self)
	var top: Control = _hud.get_node("Top")
	top.reset_size()
	top.position = Vector2((size.x - top.get_combined_minimum_size().x) / 2, 6)
	_flowbar.position = top.position + Vector2(0, top.size.y + 3)
	_flowbar.size = Vector2(top.size.x, 6)
	_go.position = Vector2(size.x - 130 - sf.y, size.y - 128)
	_radar.position = Vector2((size.x - 128) / 2, size.y - 84)
	_name.position = Vector2(10 + sf.x, 4)
	_gp.position = Vector2(10 + sf.x, 28)
	_talk.position = Vector2(10 + sf.x, 44)
	_cmd.position = Vector2(size.x - 130 - sf.y, size.y - 72)
	_swap.position = _cmd.position
	_run.position = _cmd.position - Vector2(92, 0)
	_pause.position = Vector2(size.x - 50 - sf.y, 8)
	if _badge:
		_badge.position = _pause.position - Vector2(42, 0)


func _draw_marks() -> void:
	for p: MatchSim.Player in _spr:
		if p.dash > 0.0:                             # scia dello scatto
			_marks.draw_set_transform(Vector2.ZERO)
			for i in 4:
				var side := p.face.orthogonal() * (i * 7.0 - 10.5) + Vector2(0, -12)
				var from := p.pos + side - p.face * (14.0 + 6.0 * (i % 2))
				_marks.draw_line(from, from - p.face * (26.0 + 14.0 * sin(_t * 30.0 + i * 2.0)), Color(1, 1, 1, 0.75 * p.dash / MatchSim.DASH), 3)
		_marks.draw_set_transform(p.pos + Vector2(0, 2), 0, Vector2(1, 0.45))
		_marks.draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.28))
		if sim.surge[p.team] > 0.0:                  # aura dello slancio
			var a := 0.35 + 0.2 * sin(_t * 10.0 + p.idx)
			_marks.draw_circle(Vector2.ZERO, 20, Color(UI.GOLD if p.team == 0 else UI.RED, a))
		if p == _focus():
			_marks.draw_arc(Vector2.ZERO, 17 + sin(_t * 8) * 1.5, 0, TAU, 20, UI.GOLD, 4)
		elif p == sim.carrier:
			_marks.draw_arc(Vector2.ZERO, 16, 0, TAU, 20, UI.RED, 3)
	for m: Dictionary in _mates:                     # a chi si puo' passare con un tocco
		_marks.draw_set_transform(m["p"].pos + Vector2(0, 2), 0, Vector2(1, 0.45))
		if m["off"]:
			for a: float in [PI / 4, 3 * PI / 4]:
				_marks.draw_line(Vector2.from_angle(a) * 14, -Vector2.from_angle(a) * 14, Color(UI.RED, 0.8), 3)
		else:
			_marks.draw_arc(Vector2.ZERO, 16, 0, TAU, 20, Color(risk_color(m["risk"]), 0.85), 3)
	_marks.draw_set_transform(sim.ball + Vector2(0, 2), 0, Vector2(1, 0.5))
	_marks.draw_circle(Vector2.ZERO, 6, Color(0, 0, 0, 0.3))
	_marks.draw_set_transform(Vector2.ZERO)


static func risk_color(r: float) -> Color:
	return UI.GREEN if r < 0.15 else (UI.GOLD if r < 0.35 else UI.RED)


## Rilegge ogni tanto chi e' libero; sui bordi mostra solo i tre fuori schermo messi meglio.
func _find_mates() -> void:
	if _busy or not sim.can_command():
		_mates.clear()
		return
	if _t < _mates_at and not _mates.is_empty():
		_aim_edges()
		return
	_mates_at = _t + 0.2
	_mates.clear()
	var far: Array = []
	var from := sim.carrier
	for p: MatchSim.Player in sim.teams[0]:
		if p == from or p.role == "GK":
			continue
		var m := {"p": p, "risk": sim.pass_risk(from, p, sim.quick_mult()), "off": sim.is_offside(from, p)}
		if _view().has_point(p.pos + Vector2(0, -18)):
			_mates.append(m)
		elif not m["off"] and m["risk"] < 0.5:
			m["edge"] = Vector2.ZERO
			m["good"] = (p.pos.x - from.pos.x) * 0.45 - m["risk"] * 420.0 - absf(p.pos.distance_to(from.pos) - 220.0) * 0.45
			far.append(m)
	far.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["good"] > b["good"])
	_mates.append_array(far.slice(0, 3))
	_aim_edges()


func _view() -> Rect2:
	return Rect2(-_world.position, size)


## Mette i segnalini sul bordo, lontano dai pulsanti e uno dall'altro.
func _aim_edges() -> void:
	var sf := UI.safe(self)
	var room := Rect2(24 + sf.x, 80, size.x - 48 - sf.x - sf.y, size.y - 104)
	var busy: Array = [_radar, _run, _cmd]
	if _go.visible:
		busy.append(_go)
	if _talk.visible and _talk.modulate.a > 0.0:
		busy.append(_talk)
	busy = busy.map(func(c: Control) -> Rect2: return Rect2(c.position, c.size).grow(23))
	for m: Dictionary in _mates:
		if not m.has("edge"):
			continue
		var want: Vector2 = m["p"].pos + _world.position
		var at := want.clamp(room.position, room.end)
		var flat := want.x == at.x                    # sopra o sotto: ci si sposta di lato
		var way := 1.0 if at.distance_to(room.position) < at.distance_to(room.end) else -1.0
		for k in 40:
			var free := true
			for r: Rect2 in busy:
				free = free and not r.has_point(at)
			if free:
				break
			at += Vector2(12 * way, 0) if flat else Vector2(0, 12 * way)
			if not room.grow(1).has_point(at):        # in fondo si torna indietro sull'altro asse
				at = at.clamp(room.position, room.end)
				flat = not flat
		busy.append(Rect2(at - Vector2(42, 42), Vector2(84, 84)))
		m["edge"] = at


func _draw_edges() -> void:
	for m: Dictionary in _mates:
		if not m.has("edge"):
			continue
		var at: Vector2 = m["edge"]
		var col := risk_color(m["risk"])
		var to: Vector2 = (m["p"].pos + _world.position - at).normalized()
		var n := to.orthogonal()
		_edges.draw_colored_polygon(PackedVector2Array([at + to * 27, at + to * 17 + n * 9, at + to * 17 - n * 9]), col)
		_edges.draw_circle(at, 19, Color("101840d0"))
		_edges.draw_texture_rect(DB.portrait(m["p"].id, "normal"), Rect2(at - Vector2(15, 16), Vector2(30, 30)), false)
		_edges.draw_arc(at, 19, 0, TAU, 28, col, 3)


## Un colpetto su un compagno (o sul suo segnalino) gli passa il pallone; in difesa si prende il suo posto.
func _tap(at: Vector2) -> bool:
	if _busy:
		return false
	if sim.can_switch(0):
		var near: MatchSim.Player
		for p: MatchSim.Player in sim.teams[0]:
			if at.distance_to(p.pos + _world.position + Vector2(0, -16)) < (42.0 if near == null else at.distance_to(near.pos + _world.position + Vector2(0, -16))):
				near = p
		if near and sim.switch_def(0, near):
			Snd.play("click")
			return true
		return false
	if not sim.can_command():
		return false
	var best: Dictionary = {}
	var bd := 42.0
	for m: Dictionary in _mates:
		var d: float = at.distance_to(m["edge"] if m.has("edge") else m["p"].pos + _world.position + Vector2(0, -16))
		if d < bd:
			bd = d
			best = m
	if best.is_empty():
		return false
	if not sim.quick_pass(best["p"]):
		Snd.play("click", 0.6)
		return false
	_mates.clear()
	return true


func _focus() -> MatchSim.Player:
	if sim.carrier and sim.carrier.team == 0:
		return sim.carrier
	return sim.active_def if sim.carrier else null


## Le due barre dello slancio, sotto il tabellone: la nostra a sinistra, la loro a destra.
func _draw_flow() -> void:
	var w := _flowbar.size.x / 2 - 3
	for t in 2:
		var on: bool = sim.surge[t] > 0.0
		var k: float = sim.surge[t] / MatchSim.SURGE if on else sim.flow[t] / 100.0
		var x := 0.0 if t == 0 else w + 6
		_flowbar.draw_rect(Rect2(x, 0, w, 6), Color("101840e0"))
		var c := UI.GOLD if t == 0 else UI.RED
		if on or k >= 1.0:
			c = c.lerp(Color.WHITE, 0.5 + 0.5 * sin(_t * 9.0))
		_flowbar.draw_rect(Rect2(x + 1 if t == 0 else x + w - 1 - (w - 2) * k, 1, (w - 2) * k, 4), c)


func _on_dash() -> void:
	if _busy or not sim.can_dash(0):
		return
	Snd.play("swoosh")
	sim.start_dash(0)


func _on_swap() -> void:
	if not _busy and sim.switch_def(0):
		Snd.play("click")


func _on_surge() -> void:
	if _busy or not sim.can_surge(0):
		return
	Snd.play("click")
	sim.start_surge(0)


func _draw_radar() -> void:
	var r := Rect2(Vector2.ZERO, _radar.size)
	_radar.draw_rect(r, Color(0.06, 0.2, 0.1, 0.78))
	_radar.draw_rect(r, Color(1, 1, 1, 0.7), false, 1.0)
	_radar.draw_line(Vector2(64, 0), Vector2(64, 77), Color(1, 1, 1, 0.4))
	_radar.draw_rect(Rect2(0, 17, 20, 43), Color(1, 1, 1, 0.4), false, 1.0)
	_radar.draw_rect(Rect2(108, 17, 20, 43), Color(1, 1, 1, 0.4), false, 1.0)
	for t in 2:
		var col := UI.ORANGE if t == 0 else Color("7ac0ff")
		for p: MatchSim.Player in sim.teams[t]:
			_radar.draw_rect(Rect2((p.pos * 0.08).round() - Vector2(2, 2), Vector2(4, 4)), col)
	_radar.draw_rect(Rect2((sim.ball * 0.08).round() - Vector2(2, 2), Vector2(4, 4)), Color.WHITE)


func _draw_joy() -> void:
	if _joy_id == -99:
		return
	_joy_node.draw_circle(_joy_from, 44, Color(1, 1, 1, 0.14))
	_joy_node.draw_arc(_joy_from, 44, 0, TAU, 28, Color(1, 1, 1, 0.5), 2)
	_joy_node.draw_circle(_joy_from + _joy * 34, 17, Color(1, 0.7, 0.3, 0.75))


func _gui_input(e: InputEvent) -> void:
	if _busy:
		return
	if e is InputEventScreenTouch:
		if e.pressed and e.position.x < size.x * 0.62 and _joy_id == -99:
			_grab_joy(e.index, e.position)
		elif e.pressed:
			_tap(e.position)
	elif e is InputEventScreenDrag and _joy_id == -99 and e.position.x < size.x * 0.62:
		_grab_joy(e.index, e.position)          # il pollice era rimasto giu' dopo un duello
		_joy_far = 99.0
	elif e is InputEventScreenDrag and e.index == _joy_id:
		_joy_far = maxf(_joy_far, e.position.distance_to(_joy_from))
		var d: Vector2 = (e.position - _joy_from) / 44.0
		_joy = d.limit_length(1.0)
	_joy_node.queue_redraw()


func _grab_joy(id: int, at: Vector2) -> void:
	_joy_id = id
	_joy_from = at
	_joy = Vector2.ZERO
	_joy_at = _t
	_joy_far = 0.0


func _release_joy() -> void:
	_joy_id = -99
	_joy = Vector2.ZERO
	_joy_node.queue_redraw()


func _input(e: InputEvent) -> void:       # il rilascio puo' avvenire sopra un altro controllo
	if e is InputEventScreenTouch and e.pressed and not _busy and _joy_id != -99 and e.index != _joy_id:
		for x: Array in [[_run, _on_dash], [_go, _on_surge], [_cmd, _on_command], [_swap, _on_swap], [_pause, _on_pause]]:      # con il pollice sulla levetta Godot non passa il secondo dito ai pulsanti
			if x[0].is_visible_in_tree() and x[0].get_global_rect().has_point(e.position):
				x[1].call()
				get_viewport().set_input_as_handled()
				return
	if e is InputEventScreenTouch and not e.pressed and e.index == _joy_id:
		var quick := _t - _joy_at < 0.28 and _joy_far < 12.0
		_release_joy()
		if quick:
			_tap(e.position)


func _on_command() -> void:
	if not _busy and sim.can_command():
		sim.open_command()


func _on_pause() -> void:
	if _busy or _panel:
		return
	_busy = true
	_release_joy()
	var box := UI.vbox(10)
	var pc := _modal(box)
	var ttl := UI.label("PAUSA", 36, UI.GOLD)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(ttl)
	for g: Dictionary in goals:
		box.add_child(MatchGoals.row(g, sim, 18))
	box.add_child(UI.button("Riprendi", func() -> void:
		pc.queue_free()
		_busy = false, Vector2(220, 44)))
	var two := UI.hbox(10)
	box.add_child(two)
	if sim.subs_left(0) > 0:
		two.add_child(UI.button("Cambi (%d)" % sim.subs_left(0), func() -> void:
			pc.queue_free()
			await _subs()
			_busy = false, Vector2(140, 44), Color("35a86a")))
	two.add_child(UI.button("Tattica", func() -> void:
		pc.queue_free()
		await _tactics()
		_busy = false, Vector2(140, 44), Color("7a52c8")))
	for b: Button in two.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sp := UI.button("", func() -> void: pass, Vector2(220, 44), Color("3f8fe0"))
	var upd := func() -> void: sp.text = "Scene: " + ("rapide" if Game.options["fast"] else "complete")
	upd.call()
	sp.pressed.connect(func() -> void:
		Game.options["fast"] = not Game.options["fast"]
		Game.save_options()
		upd.call())
	var low := UI.hbox(10)
	box.add_child(low)
	low.add_child(sp)
	low.add_child(UI.button("Guida", func() -> void: add_child(GuidePanel.new()), Vector2(90, 44), Color("8a5bd0")))
	box.add_child(UI.button("Abbandona partita", func() -> void:
		pc.queue_free()
		_quit = true
		finished.emit(null), Vector2(220, 44), Color("a83a3a")))


## Scelta della tattica; quella presa qui resta anche per le partite dopo.
func _tactics() -> void:
	var pk := TacticPicker.new()
	var pc := _modal(pk)
	var id: String = await pk.picked
	pc.queue_free()
	Game.tactic = id
	sim.set_tactic(0, id)


func _modal(content: Control) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.6)
	add_child(UI.full(dim))
	var c := CenterContainer.new()
	dim.add_child(UI.full(c))
	var p := PanelContainer.new()
	c.add_child(p)
	p.add_child(content)
	return dim


func back() -> void:
	_on_pause()


## Suggerimento del mister; si chiude con un tocco.
func tip(who: String, text: String) -> void:
	if autoplay:
		return
	var dim := Button.new()
	dim.flat = true
	dim.focus_mode = Control.FOCUS_NONE
	dim.add_theme_stylebox_override("normal", UI.box(Color(0.02, 0.03, 0.1, 0.45), Color.TRANSPARENT, 0, 0, 0))
	add_child(UI.full(dim))
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(p)
	var h := UI.hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	h.add_child(UI.pic(DB.portrait(who, "happy"), Vector2(84, 84)))
	var l := UI.label(text, 22)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 440
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	p.reset_size()
	p.position = Vector2((size.x - 560) / 2, 60)
	await dim.pressed
	Snd.play("click")
	dim.queue_free()


# ---------------------------------------------------------------- ciclo di gioco

func _process(d: float) -> void:
	_t += d
	if not _busy and not _quit:
		_last_t += d
		if _last_t > 2.0 and sim.events.is_empty():
			_last_t = 0.0
			_photo()
		_talk.play(d)
		if _talk.visible and _talk.modulate.a > 0.0:      # una voce per volta
			_radio.hush()
		else:
			_radio.play(d)
		_radio.position = Vector2((size.x - _radio.size.x) / 2, _flowbar.position.y + 10)
		var left := minf(d, 0.1)
		sim.on_run = Game.options["run_duels"] and not tutorial
		_flow_on()
		while left > 0.0 and sim.events.is_empty() and sim.phase != MatchSim.Phase.DECIDE and sim.phase != MatchSim.Phase.DONE:
			var st := minf(left, 1.0 / 60.0)
			sim.tick(st, _joy if _joy.length() > 0.25 else _keys())
			left -= st
			_flow_on()
		if not sim.events.is_empty() or sim.phase == MatchSim.Phase.DECIDE or sim.phase == MatchSim.Phase.DONE:
			_drain()
	_sync(d)


## Passaggi normali e duelli di corsa non fermano niente: il pollice resta sulla levetta.
func _flow_on() -> void:
	while not sim.events.is_empty():
		var e: Dictionary = sim.events[0]
		var duel: bool = e["type"] == "duel" and e.get("run", false) and (autoplay or Game.flags.has("regola_corsa"))      # il primo passa da _drain, che lo spiega
		if not duel and not (e["type"] == "pass" and e["opt"]["tech"] == "" and sim.phase == MatchSim.Phase.FLIGHT):
			return
		sim.events.pop_front()
		_radio.hear(e)
		_talk.hear(e)
		if duel:
			_run_duel(e)
		else:
			Snd.play("pass")


## Duello lontano dalle porte: si vede in campo, senza scena.
func _run_duel(e: Dictionary) -> void:
	var a: MatchSim.Player = e["att"]
	var d: MatchSim.Player = e["def"]
	for p: MatchSim.Player in [a, d]:
		if _spr.has(p):
			_slip[p] = _spr[p].position - p.pos
	var good: bool = e["win"] == (a.team == 0)
	var text: String = {"dribble": "Superato!", "pass": "Passata!", "onetwo": "Triangolo!"}[e["ao"]["type"]]
	if not e["win"]:
		text = "Contrasto!" if e["dop"]["type"] == "tackle" else "Intercettato!"
	var at := d.pos if e["win"] else a.pos
	_fx.burst(at, 12)
	if e["win"]:
		Snd.play("dribble")
	else:
		Snd.play("tackle")
	var l := UI.label(text, 24, UI.GREEN if good else Color("ff8a78"), 7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", get_theme_font("font", "Label"))      # sotto un Node2D il tema non arriva
	_world.add_child(l)
	l.reset_size()
	l.position = at - Vector2(l.size.x / 2, 74)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 16, 0.8).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.6)
	t.tween_callback(l.queue_free)


func _keys() -> Vector2:
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")


## Quanto e' caldo il momento: pallone vicino a una porta, slancio, ultimi minuti in bilico.
func _heat() -> float:
	var near := absf(sim.ball.x / MatchSim.W - 0.5) * 2.0
	var h := smoothstep(0.35, 0.85, near) * 0.75
	if sim.surge[0] > 0.0 or sim.surge[1] > 0.0:
		h = maxf(h, 0.8)
	if sim.clock > 78.0 and absi(sim.score[0] - sim.score[1]) <= 1:
		h = maxf(h, 0.55) + 0.2
	return h


func _sync(d: float) -> void:
	Snd.heat(_heat())
	for p: MatchSim.Player in _spr:
		var s: Sprite2D = _spr[p]
		if _slip.has(p):
			_slip[p] = _slip[p].move_toward(Vector2.ZERO, d * 420.0)
			if _slip[p] == Vector2.ZERO:
				_slip.erase(p)
		s.position = p.pos + _slip.get(p, Vector2.ZERO)
		if absf(p.face.x) >= absf(p.face.y) * 0.8:
			s.frame_coords.y = 0
			s.flip_h = p.face.x < 0
		else:
			s.frame_coords.y = 1 if p.face.y > 0 else 2
			s.flip_h = false
		var f := 0
		if p.stun > 0.7:
			f = 7 if p.stun < 1.4 else 6
		elif p.stun > 0.0 and p.role != "GK":
			f = 0
		elif p.moving and not _busy:
			_anim[p] += d * 9.0
			f = 1 + int(_anim[p]) % 4
		s.frame_coords.x = f
	_ball.position = sim.ball + Vector2(0, 0.5) + _slip.get(sim.carrier, Vector2.ZERO)
	_ball.offset = Vector2(0, -5 - sim.ball_h) / _ball.scale
	if not _busy:
		_ball.frame = int(_t * 20) % 8
	_cam = _cam.lerp(sim.ball + (sim.carrier.face * 50 if sim.carrier else Vector2.ZERO), minf(1.0, d * 5) if d > 0 else 1.0)
	var hs := size / 2
	var c := Vector2(clampf(_cam.x, hs.x - M, MatchSim.W + M - hs.x), clampf(_cam.y, hs.y - Stadium.TOP, MatchSim.H + M - hs.y))
	_world.position = hs - c
	_stands.view = Rect2(c - hs, size)
	_fx.view = _stands.view
	if not _busy:
		_fx.step(d)
	_find_mates()
	_edges.queue_redraw()
	_marks.queue_redraw()
	_radar.queue_redraw()
	_clock.text = "%d° T  %d'" % [sim.half, int(sim.clock)]
	_score.text = "%s  %d - %d  %s" % [sim.names[0], sim.score[0], sim.score[1], sim.names[1]]
	var fo := _focus()
	_name.visible = fo != null
	_gp.visible = fo != null
	if fo:
		_name.text = fo.short
		_gp.max_value = fo.gp_max
		_gp.value = fo.gp
	_cmd.visible = not _busy and sim.can_command()
	_swap.visible = not _busy and sim.can_switch(0)
	_run.visible = not _busy and sim.carrier != null and sim.carrier.role != "GK" and sim.dasher(0) != null
	_run.disabled = not sim.can_dash(0)
	_run.queue_redraw()
	_go.visible = not _busy and sim.can_surge(0)
	_go.scale = Vector2.ONE * (1.0 + 0.04 * sin(_t * 7.0))
	_flowbar.queue_redraw()
	if autoplay and _go.visible:
		_on_surge()


func _drain() -> void:
	_busy = true
	_release_joy()
	while not sim.events.is_empty():
		var e: Dictionary = sim.events.pop_front()
		_radio.hear(e)
		_talk.hear(e)
		if e["type"] in ["goal", "surge"]:
			_stands.cheer(e["team"])
		await _play(e)
		if _quit or not is_inside_tree():
			return
	if sim.phase == MatchSim.Phase.DONE:
		_cut.end()
		finished.emit(sim)
		return
	if sim.phase == MatchSim.Phase.DECIDE:
		await _decide()
		if _quit or not is_inside_tree():
			return
		if not sim.events.is_empty() or sim.phase == MatchSim.Phase.DECIDE:
			_drain()
			return
	_cut.end()
	_check_goals()
	if sim.can_surge(0):
		await _tip_once("slancio", "La barra dello slancio è piena! Tocca SLANCIO! quando vuoi: per un po' tutta la squadra corre e gioca meglio, e le tecniche costano metà grinta.")
	elif sim.can_command():
		await _tip_once("passaggio", "Per passare al volo tocca un compagno: in campo, o il suo volto sul bordo. Verde è sicuro, giallo così così, rosso rischioso.")
	elif sim.can_switch(0) and Game.flags.has("regola_passaggio"):
		await _tip_once("cambia", "In difesa guidi chi ha il cerchio giallo. Tocca un altro dei nostri, oppure CAMBIA, per prendere il suo posto: mettilo sulla linea del passaggio!")
	_busy = false


func _play(e: Dictionary) -> void:
	match e["type"]:
		"duel":
			if e.get("run", false):
				_run_duel(e)
				await _tip_once("corsa", "Lontano dalle porte i duelli si giocano di corsa: scegliamo noi la mossa. Passa prima del contatto, o usa SCATTO! Vicino alle porte decidi tu. Si cambia dalle Opzioni.")
			elif not e["shot"]:
				await _cut.duel(e)
		"shot":
			await _cut.shot(e)
		"save":
			await _cut.save(e)
		"goal":
			var ours: bool = e["team"] == 0
			var near: Array = sim.teams[e["team"]].slice(1).filter(func(p: MatchSim.Player) -> bool: return p != e["p"])
			near.sort_custom(func(a: MatchSim.Player, b: MatchSim.Player) -> bool: return a.home.distance_to(e["p"].home) < b.home.distance_to(e["p"].home))
			if e.get("assist") in near:          # chi ha fatto l'assist arriva per primo
				near.erase(e["assist"])
				near.push_front(e["assist"])
			e["mates"] = near.slice(0, 3)
			await _cut.goal(e, "%s %d - %d %s" % [sim.names[0], sim.score[0], sim.score[1], sim.names[1]])
			if ours:
				Game.vibrate(120)
			_cam = Vector2(800, 480)
		"pass":
			Snd.play("pass")
			if e["opt"]["tech"] != "":
				_cut.begin(1.0 if e["from"].team == 0 else -1.0)
				await _cut.cutin(e["from"].id, e["opt"]["tech"], e["from"].team == 1)
				_cut.end()
		"halftime":
			_break = true
			Snd.play("whistle")
			await _cut.banner("Fine primo tempo", "%d - %d" % [sim.score[0], sim.score[1]])
			if story_halftime.is_valid():
				await story_halftime.call(sim)
				_refresh_techs()
			if not autoplay and sim.subs_left(0) > 0:
				await _subs("Intervallo")
			_break = false
			Snd.play("whistle")
			await _cut.banner("Secondo tempo", "%s %d - %d %s" % [sim.names[0], sim.score[0], sim.score[1], sim.names[1]])
			_cam = Vector2(800, 480)
		"foul":
			Snd.play("whistle")
			var line := "%s su %s" % [e["def"].short, e["att"].short]
			var card: int = e["card"]
			if card > 0:
				line += ": " + ("secondo giallo, è fuori!" if e["second"] else ["ammonito", "espulso!"][card - 1])
			if e["pen"]:
				await _scene("specials/arbitro", "Rigore!", "Fallo in area di " + line, 1.8, card)
				await _tip_once("rigore", "Rigore! Scegli l'angolo. L'indizio sull'avversario è giusto più spesso di quanto sbagli.")
			else:
				await _scene("specials/arbitro", ["Fallo!", "Cartellino giallo!", "Cartellino rosso!"][card], line, 1.4 if card == 0 else 1.9, card)
				if e["att"].team == 0:
					await _tip_once("punizione", "Punizione per noi! Vicino alla porta puoi tirare sopra la barriera, da lontano conviene passare.")
				else:
					await _tip_once("fallo", "Il contrasto può diventare fallo, soprattutto se chi lo fa è stanco. In area costa un rigore: lì meglio Blocco o Intercetto.")
			if card == 2:
				_drop(e["def"])
			if card > 0:
				await _tip_once("cartellino", "Cartellini: due gialli fanno un rosso, e chi viene espulso non si può sostituire. Se un tuo giocatore è ammonito, cambialo o evita il Contrasto.")
			_snap()
		"surge":
			var ours: bool = e["team"] == 0
			Snd.play("levelup")
			if ours:
				Snd.play("clap")
			await _face("leo" if ours and sim.by_id(0, "leo") else e["p"].id, "SLANCIO!", "%s: tecniche a metà grinta!" % sim.names[e["team"]])
			if not ours:
				await _tip_once("slancio_loro", "Anche gli avversari hanno il loro slancio. Dura poco: difendi la porta e aspetta che passi.")
		"tactic":
			if e["id"] != "equilibrio":
				await _cut.banner(DB.tactics[e["id"]]["name"] + "!", "%s cambia tattica" % sim.names[e["team"]], 1.0)
				await _tip_once("tattica", "Gli avversari cambiano tattica quando il risultato lo chiede. Puoi farlo anche tu: Pausa, poi Tattica.")
		"throwin":
			Snd.play("whistle")
			await _cut.banner("Rimessa laterale", sim.names[e["team"]], 0.8)
			_snap()
		"corner":
			Snd.play("whistle")
			await _scene("ui_hd/bandierina", "Calcio d'angolo", sim.names[e["team"]])
			if e["team"] == 0:
				await _tip_once("angolo", "Angolo! Scegli un compagno in area: se la palla arriva, può tirare al volo o di testa.")
			_snap()
		"offside":
			Snd.play("whistle")
			await _cut.banner("Fuorigioco!", "%s era oltre la difesa" % e["p"].short)
			if e["p"].team == 0:
				await _tip_once("fuorigioco", "Fuorigioco: chi riceve non può stare oltre l'ultimo difensore quando parte il passaggio. Nella mappa dei passaggi la linea gialla te lo mostra.")
			_snap()
		"penalties":
			Snd.play("whistle3")
			await _cut.banner("Calci di rigore!", "%d - %d al novantesimo" % [sim.score[0], sim.score[1]], 1.8)
			if tutorial or not _seen.has("pen"):
				_seen["pen"] = true
				await tip("mister", "Scegli l'angolo. L'indizio sull'avversario è giusto più spesso di quanto sbagli!")
		"pen":
			await _cut.penalty(e)
		"end":
			Snd.play("whistle3")
			await _cut.banner("Fischio finale!", _final_text(), 1.8)


## Le tecniche imparate nell'intervallo valgono subito, anche per chi e' in panchina.
func _refresh_techs() -> void:
	for p: MatchSim.Player in sim.teams[0] + sim.bench[0]:
		p.techs = Game.roster[p.id]["techs"].duplicate()


## Annuncio con un'immagine: a tutto schermo se e' orizzontale, appoggiata a sinistra se e' una figura.
func _scene(art: String, text: String, sub: String, t := 1.4, card := 0) -> void:
	var pic := TextureRect.new()
	pic.texture = DB.art(art)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pic.texture and pic.texture.get_width() > pic.texture.get_height():
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		UI.full(pic)
		_cut._text.position.y = size.y * 0.24            # le scritte lasciano libero il volto
	else:
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.size = Vector2(size.y * 0.45, size.y * 0.9)
		pic.position = Vector2(size.x * 0.02, size.y * 0.08)
	_cut.add_child(pic)
	_cut.move_child(pic, _cut._text.get_index())      # sotto le scritte
	var sign := Panel.new()                          # il cartellino, alzato accanto al volto
	sign.add_theme_stylebox_override("panel", UI.box(card_color(card), Color.WHITE, 2, 5, 0))
	sign.visible = card > 0
	sign.size = Vector2(size.y * 0.2, size.y * 0.28)
	sign.pivot_offset = sign.size / 2
	sign.rotation_degrees = 9
	sign.position = Vector2(size.x * 0.74, size.y * 0.7)
	pic.add_child(sign)
	var up := sign.create_tween()
	up.tween_property(sign, "position:y", size.y * 0.12, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _cut.banner(text, sub, t)
	_cut._text.position.y = 0.0
	pic.queue_free()


## Annuncio con il volto di un giocatore.
func _face(id: String, text: String, sub: String) -> void:
	var pic := UI.pic(DB.portrait(id, "determined"), Vector2(size.y * 0.62, size.y * 0.62))
	_cut.add_child(pic)
	_cut.move_child(pic, _cut._text.get_index())
	pic.position = Vector2(-pic.size.x, size.y * 0.38)
	pic.create_tween().tween_property(pic, "position:x", size.x * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _cut.banner(text, sub, 1.2)
	pic.queue_free()


static func card_color(card: int) -> Color:
	return Color("f2d21f") if card == 1 else Color("d8262c")


## Toglie dal campo la figura di chi e' uscito.
func _drop(p: MatchSim.Player) -> void:
	if _spr.has(p):
		_spr[p].queue_free()
		_spr.erase(p)
		_anim.erase(p)


## Spiega una regola la prima volta che capita, anche in partite diverse.
func _tip_once(key: String, text: String) -> void:
	if autoplay or Game.flags.has("regola_" + key):
		return
	Game.flags["regola_" + key] = 1
	await tip("mister", text)


## Dopo un calcio piazzato i giocatori hanno cambiato posto: la telecamera li segue subito.
func _snap() -> void:
	_cam = sim.ball


func _final_text() -> String:
	var s := "%s %d - %d %s" % [sim.names[0], sim.score[0], sim.score[1], sim.names[1]]
	if not sim.pens.is_empty():
		s += "  (%d - %d ai rigori)" % [sim.pens["s"][0], sim.pens["s"][1]]
	return s


# ---------------------------------------------------------------- decisioni

func _decide() -> void:
	var d := sim.decision
	if autoplay:
		var en: Array = d["options"].filter(func(o: Dictionary) -> bool: return o["enabled"])
		await get_tree().create_timer(0.05).timeout
		sim.choose(en[randi() % en.size()])
		return
	if tutorial and not _seen.has(d["kind"]):
		_seen[d["kind"]] = true
		match d["kind"]:
			"duel_att":
				await tip("mister", "Duello! Guarda l'indizio sull'avversario: se si lancia, passa. Se copre i passaggi, dribbla. La percentuale stima la riuscita, ma l'indizio a volte inganna.")
			"duel_def":
				await tip("mister", "Adesso difendi: Contrasto contro il dribbling, Intercetto contro il passaggio, Blocco contro il tiro.")
			"keeper":
				await tip("mister", "Tocca a Dario! La Presa tiene la palla, la Respinta è più sicura ma la lascia vagante. Le tecniche costano GRINTA.")
			"aerial":
				await tip("mister", "Palla in area! Un tiro al volo è più potente. Certe tecniche si possono usare solo così.")
	var picked := {}
	while picked.is_empty():
		picked = await _choose_panel(d) if d["kind"] != "throwin" else d["options"][0]      # con le mani si puo' solo passare
		if picked["type"] == "pass":
			var target := await _pick_target(d["actor"], picked, d["foe"], not d["kind"] in ["gk_ball", "throwin"], d["kind"] == "corner", d["kind"] == "throwin")
			if target == null:
				picked = {}
				continue
			sim.choose(picked, target)
			return
	if picked["type"] in ["shot", "save"] and not d["kind"] in ["pen_shoot", "pen_save"]:
		picked = await _timed(d["actor"], picked)
	sim.choose(picked)


## Il tocco a tempo: il giudizio cambia la forza del tiro o della parata.
func _timed(p: MatchSim.Player, o: Dictionary) -> Dictionary:
	o = o.duplicate()
	if not Game.options["timing"]:
		o["mult"] *= TimingRing.OFF
		return o
	await _tip_once("tempismo", "Tiri e parate vanno fatti a tempo! Il cerchio si stringe: tocca quando combacia con quello bianco. Se sbagli non perdi niente.")
	var r := TimingRing.new()
	r.who = p.id
	r.keeper = o["type"] == "save"
	r.close = [0.95, 0.8, 0.65][Game.options["difficulty"]]
	add_child(r)
	_panel = r
	var k: float = await r.done
	o["mult"] *= k
	sim.feats["perfect"] += int(k == TimingRing.GAIN["perfect"])
	_panel = null
	return o


func _side_card(p: MatchSim.Player, expr: String, flip: bool) -> Control:
	var v := UI.vbox(0)
	v.custom_minimum_size.x = 100
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := UI.pic(DB.portrait(p.id, expr), Vector2(100, 100))
	f.flip_h = flip
	v.add_child(f)
	if p.yellow > 0:
		var c := Panel.new()
		c.add_theme_stylebox_override("panel", UI.box(card_color(1), Color("16224f"), 1, 2, 0))
		c.size = Vector2(13, 18)
		c.position = Vector2(4, 4) if flip else Vector2(83, 4)
		f.add_child(c)
	var l := UI.label(p.short, 20, Color.WHITE, 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	v.add_child(UI.bar(p.gp, p.gp_max, UI.GOLD, Vector2(96, 8)))
	var g := UI.label("Grinta %d" % int(p.gp), 16, UI.GOLD)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(g)
	return v


func _choose_panel(d: Dictionary) -> Dictionary:
	var sf := UI.safe(self)
	var root := Control.new()
	root.name = "Decisione"
	add_child(UI.full(root))
	_panel = root
	var bgp := Panel.new()
	bgp.add_theme_stylebox_override("panel", UI.box(Color("101840ee"), UI.CREAM, 2, 0, 0))
	root.add_child(bgp)
	var opts: Array = d["options"]
	var cols := 3
	var rows := ceili(opts.size() / float(cols))
	var ph := maxf(168.0, 48.0 + rows * 50.0)
	bgp.position = Vector2(-4, size.y - ph)
	bgp.size = Vector2(size.x + 8, ph + 6)
	var h := UI.hbox(10)
	h.position = Vector2(8 + sf.x, size.y - ph + 6)
	h.size = Vector2(size.x - 16 - sf.x - sf.y, ph - 10)
	root.add_child(h)
	h.add_child(_side_card(d["actor"], "determined", false))
	var v := UI.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var hint := UI.label(d["hint"], 22, UI.GOLD)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.clip_text = true
	v.add_child(hint)
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 4)
	v.add_child(g)
	if d["foe"]:
		h.add_child(_side_card(d["foe"], "determined", true))
	var res := [{}]
	var done := [false]
	for o: Dictionary in opts:
		var b := UI.button("", func() -> void:
			res[0] = o
			done[0] = true, Vector2(100, 46), TYPE_COL.get(o["type"], UI.ORANGE))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not o["enabled"]
		if o["tech"] != "":
			var c := Color(DB.techs[o["tech"]]["color"])
			for k in ["normal", "hover"]:
				var sb: StyleBoxFlat = b.get_theme_stylebox(k).duplicate()
				sb.border_color = c
				sb.set_border_width_all(3)
				b.add_theme_stylebox_override(k, sb)
		var bv := UI.vbox(-6)
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(UI.full(bv))
		var l := UI.label(o["label"], 20, Color.WHITE if o["enabled"] else Color("a0a8c8"), 4)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		bv.add_child(l)
		var parts: Array = []
		if o.has("chance") and (o["enabled"] or o.get("note", "") == ""):      # se manca il compagno conta solo il motivo
			parts.append("%d%%" % int(o["chance"] * 100))
		if o["cost"] > 0:
			parts.append("G %d" % o["cost"])
		if o.get("grade", 1) > 1 and o.get("note", "") == "":      # con un compagno lo spazio serve per lui
			parts.append("V%d" % o["grade"])
		if o.has("warn"):
			parts.append(o["warn"])
		if o.get("note", "") != "":
			parts.append(o["note"])
		if not parts.is_empty():
			var c2 := UI.CREAM
			if o.has("chance") and o["enabled"]:
				c2 = Color("9dffa0") if o["chance"] > 0.6 else (UI.GOLD if o["chance"] > 0.33 else Color("ffb0a0"))
			var l2 := UI.label(("   " if parts.size() < 3 else "  ").join(parts), 17, c2, 4)
			l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l2.clip_text = true
			bv.add_child(l2)
		g.add_child(b)
	root.position.y = 60
	root.modulate.a = 0
	var t := create_tween().set_parallel()
	t.tween_property(root, "position:y", 0.0, 0.15).set_ease(Tween.EASE_OUT)
	t.tween_property(root, "modulate:a", 1.0, 0.12)
	while not done[0]:
		await get_tree().process_frame
	_panel = null
	root.queue_free()
	return res[0]


## Mappa tattica: tocca un compagno per scegliere, tocca di nuovo per passare.
func _pick_target(from: MatchSim.Player, o: Dictionary, foe: MatchSim.Player, can_cancel: bool, corner := false, hands := false) -> MatchSim.Player:
	var root := ColorRect.new()
	root.color = Color(0.03, 0.05, 0.15, 0.9)
	add_child(UI.full(root))
	_panel = root
	var field := Control.new()
	var fs := Vector2(minf(size.x - 40, 500), 0)
	fs.y = minf(fs.x * 0.6, size.y - 74)
	fs.x = fs.y / 0.6
	var k := fs.x / MatchSim.W
	field.size = fs
	field.position = Vector2((size.x - fs.x) / 2 - 62, 40)
	root.add_child(field)
	var ttl := UI.label("A chi la passi?", 24, UI.GOLD)
	ttl.position = Vector2(field.position.x, 6)
	root.add_child(ttl)
	var sel: Array = [null]
	var risk := {}
	for p: MatchSim.Player in sim.teams[0]:
		if p != from and p.role != "GK" and (not hands or p.pos.distance_to(from.pos) <= MatchSim.THROW):
			risk[p] = sim.pass_risk(from, p, o["mult"] * (1.5 if from.role == "GK" else 1.0), foe)
	sel[0] = sim._throw_target(from) if hands else sim._best_target(from, corner)
	corner = corner or hands            # in tutti e due i casi non c'e' fuorigioco
	var off := {}
	if not corner:
		for p: MatchSim.Player in risk:
			off[p] = sim.is_offside(from, p)
	var side := UI.vbox(6)
	side.position = Vector2(field.position.x + fs.x + 10, 40)
	root.add_child(side)
	var face := UI.pic(null, Vector2(112, 112))
	side.add_child(face)
	var nm := UI.label("", 22, Color.WHITE)
	side.add_child(nm)
	var rk := UI.label("", 18)
	side.add_child(rk)
	var done := [0]
	side.add_child(UI.button("PASSA", func() -> void: done[0] = 1, Vector2(114, 46), TYPE_COL["pass"]))
	if can_cancel:
		side.add_child(UI.button("Indietro", func() -> void: done[0] = 2, Vector2(114, 34), Color("5a648c")))
	var upd := func() -> void:
		var p: MatchSim.Player = sel[0]
		face.texture = DB.portrait(p.id, "happy")
		nm.text = p.short
		var r: float = risk[p]
		rk.text = "Fuorigioco!" if off.get(p, false) else "Rischio %d%%" % int(r * 100)
		rk.add_theme_color_override("font_color", UI.RED if off.get(p, false) else risk_color(r))
		field.queue_redraw()
	field.draw.connect(func() -> void:
		field.draw_rect(Rect2(Vector2.ZERO, fs), Color("2f7f3c"))
		for i in range(0, 16, 2):
			field.draw_rect(Rect2(i * fs.x / 16, 0, fs.x / 16, fs.y), Color("358a43"))
		var wh := Color(1, 1, 1, 0.75)
		field.draw_rect(Rect2(Vector2.ZERO, fs), wh, false, 2)
		field.draw_line(Vector2(fs.x / 2, 0), Vector2(fs.x / 2, fs.y), wh, 2)
		field.draw_arc(fs / 2, 130 * k, 0, TAU, 32, wh, 2)
		for x: float in [0.0, MatchSim.W - 250]:
			field.draw_rect(Rect2(x * k, 210 * k, 250 * k, 540 * k), wh, false, 2)
		var s: MatchSim.Player = sel[0]
		if not corner:
			var lx := maxf(sim.offside_line(0), from.pos.x) * k
			field.draw_dashed_line(Vector2(lx, 0), Vector2(lx, fs.y), UI.GOLD, 2, 8)
		field.draw_line(from.pos * k, s.pos * k, UI.RED if off.get(s, false) else risk_color(risk[s]), 4)
		for p: MatchSim.Player in sim.teams[1]:
			field.draw_circle(p.pos * k, 6, Color("16224f"))
			field.draw_circle(p.pos * k, 4.5, Color("7ac0ff") if p.stun <= 0 else Color("50607a"))
		for p: MatchSim.Player in risk:
			if p == s:
				field.draw_circle(p.pos * k, 14, Color.WHITE)
			field.draw_circle(p.pos * k, 11, Color("16224f"))
			field.draw_circle(p.pos * k, 9.5, UI.RED.darkened(0.3) if off.get(p, false) else UI.ORANGE)
			var num := str(int(DB.people[p.id]["num"]))
			field.draw_string(UI.theme().default_font, p.pos * k + Vector2(-9, 6), num, HORIZONTAL_ALIGNMENT_CENTER, 18, 18, Color.WHITE)
		field.draw_circle(from.pos * k, 8, Color.WHITE)
		field.draw_circle(from.pos * k, 5, Color("16224f")))
	field.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var best: MatchSim.Player
			var bd := 48.0
			for p: MatchSim.Player in risk:
				var dd: float = (p.pos * k).distance_to(e.position)
				if dd < bd:
					bd = dd
					best = p
			if best:
				Snd.play("click")
				if best == sel[0] and bd < 26.0:
					done[0] = 1
				sel[0] = best
				upd.call())
	upd.call()
	while done[0] == 0:
		await get_tree().process_frame
	_panel = null
	root.queue_free()
	return sel[0] if done[0] == 1 else null
