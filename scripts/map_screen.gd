class_name MapScreen
extends Control
## La mappa: Leo cammina tra paese, scuola, porto e isola, parla con le persone e segue la storia.

const ZOOM := 1.4
const SPEED := 165.0
const REACH := 44.0
const CELL := Vector2(40, 44)
const TINT := {"day": Color.WHITE, "sunset": Color(1.0, 0.84, 0.74), "night": Color(0.56, 0.6, 0.92)}


class Walker extends Node2D:
	var id := ""
	var spr: Sprite2D
	var dir := "down"
	var t := 0.0
	var home := Vector2.ZERO
	var goal := Vector2.ZERO
	var patrol := false
	var wait := 0.0
	var rest := "down"          # dove guarda quando non succede niente
	var idle := randf_range(1.0, 6.0)
	var story := false          # e' la prossima tappa della storia

	func _init(who: String, at: Vector2, facing: String) -> void:
		id = who
		position = at
		home = at
		rest = facing
		spr = Sprite2D.new()
		DB.dress(spr, who, Vector2(0, -CELL.y / 2 + 3))
		add_child(spr)
		face(facing)

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, 10, Color(0.05, 0.1, 0.2, 0.3))

	func face(d: String) -> void:
		dir = d
		spr.flip_h = d == "left"
		_frame(0)

	func _frame(c: int) -> void:
		spr.frame = {"down": 1, "up": 2}.get(dir, 0) * 8 + c

	func step(v: Vector2, dt: float) -> void:
		if v == Vector2.ZERO:
			t = 0.0
			_frame(0)
			return
		if absf(v.x) > absf(v.y) * 0.9:
			dir = "right" if v.x > 0 else "left"
		else:
			dir = "down" if v.y > 0 else "up"
		spr.flip_h = dir == "left"
		t += dt * v.length() / 15.0
		_frame(1 + int(t) % 4)

	func look_at_point(p: Vector2) -> void:
		var d := p - position
		face(("right" if d.x > 0 else "left") if absf(d.x) > absf(d.y) else ("down" if d.y > 0 else "up"))

	func body() -> Rect2:
		return Rect2(position - Vector2(9, 8), Vector2(18, 11))


var world: Node2D             # tutto cio' che si muove con la telecamera
var _sorted: Node2D
var _marks: Node2D
var _water: Node2D
var life: MapLife              # uccelli, foglie, lucciole; null al chiuso
var me: Walker
var people: Array[Walker] = []
var _solids: Array[Rect2] = []
var _things: Array = []
var _figs: Dictionary = {}    # chiave -> nodo
var _map: Dictionary = {}
var _asks: Array = []          # persone e cose con qualcosa di nuovo per un incarico
var _target: Dictionary = {}  # {pos, exit} dove porta la storia in questa zona
var _near: Variant = null     # Walker o cosa con cui si puo' interagire
var _busy := false
var _time := 0.0
var _joy_id := -99
var _joy_from := Vector2.ZERO
var _joy := Vector2.ZERO
var _hud: Control
var _goal: Label
var _act: PanelContainer
var _act_l: Label
var _fade: ColorRect
var _toast: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	world = Node2D.new()
	world.scale = Vector2(ZOOM, ZOOM)
	add_child(world)
	_build_hud()
	load_area(Game.area, Game.pos, "down")
	resized.connect(_layout)
	if not Game.flags.has("sa_camminare"):
		Game.flags["sa_camminare"] = 1
		_say_toast("Trascina il dito a sinistra per camminare", 4.5)


func _build_hud() -> void:
	_hud = Control.new()
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	add_child(UI.full(_hud))
	var g := PanelContainer.new()
	g.name = "Goal"
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_theme_stylebox_override("panel", UI.box(Color("16224fd8"), UI.GOLD, 2, 5, 10))
	_goal = UI.label("", 20)
	g.add_child(_goal)
	_hud.add_child(g)
	var h := UI.hbox(8)
	h.name = "Buttons"
	h.add_child(UI.button("Diario", _diary, Vector2(76, 38), Color("3f6fc0")))
	h.add_child(UI.button("Menu", back, Vector2(76, 38), Color("5a648c")))
	_hud.add_child(h)
	# non e' un pulsante vero: cosi' risponde anche mentre l'altro pollice cammina
	_act = PanelContainer.new()
	_act.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UI.box(UI.ORANGE, Color("a8480c"), 2, 8, 20)
	sb.border_width_bottom = 5
	_act.add_theme_stylebox_override("panel", sb)
	_act_l = UI.label("PARLA", 28, Color.WHITE, 5)
	_act_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_act.custom_minimum_size = Vector2(130, 56)
	_act.add_child(_act_l)
	_act.hide()
	_hud.add_child(_act)
	_fade = ColorRect.new()
	_fade.color = Color("0c1230")
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full(_fade))
	_layout()


func _layout() -> void:
	var sf := UI.safe(self)
	(_hud.get_node("Goal") as Control).position = Vector2(12 + sf.x, 8)
	var h: Control = _hud.get_node("Buttons")
	h.reset_size()
	h.position = Vector2(size.x - 12 - sf.y - h.get_combined_minimum_size().x, 8)
	_act.reset_size()
	_act.position = size - _act.get_combined_minimum_size() - Vector2(22 + sf.y, 26)


# --- costruzione della zona -------------------------------------------------

func load_area(area: String, at: Vector2, dir: String) -> void:
	for c in world.get_children():
		c.free()
	people.clear()
	_figs.clear()
	_near = null
	_map = DB.map[area]
	Game.area = area
	var ground := Sprite2D.new()
	var fine := DB.art("map_hd/g_" + area)
	ground.texture = fine if fine else DB.tex("map/g_" + area)
	ground.scale = Vector2(_map["w"], _map["h"]) / ground.texture.get_size()
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ground.centered = false
	world.add_child(ground)
	_water = Node2D.new()
	_water.draw.connect(_draw_water)
	world.add_child(_water)
	life = null
	if MapLife.outdoors(area):
		life = MapLife.new(self, _map)
		world.add_child(life)
		world.add_child(life.low)
	_sorted = Node2D.new()
	_sorted.y_sort_enabled = true
	world.add_child(_sorted)
	for p: Array in _map["props"]:
		_prop(p[0], Vector2(p[1], p[2]))
	var i := 0
	for f: Array in DB.world["figurine"]:
		var key := "f_%d" % i
		i += 1
		if f[0] == area and not Game.flags.has(key):
			_figs[key] = _prop("figurina", Vector2(f[1], f[2]))
	me = Walker.new("leo", at, dir)
	_sorted.add_child(me)
	_marks = Node2D.new()
	_marks.draw.connect(_draw_marks)
	if life:
		world.add_child(life.high)
	world.add_child(_marks)
	refresh()
	me.position = _free_spot(at)
	Game.pos = me.position
	if life:
		life.settle(_solids, _map["water"])
	Snd.music(_map["music"])
	_camera()
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, 0.25)


func _prop(n: String, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	var low := DB.tex("map/" + n)
	var fine := DB.art("map_hd/" + n)
	s.texture = fine if fine else low
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	if fine:  # i disegni nuovi hanno 12 pixel di margine a sinistra, a destra e sopra
		s.scale = (low.get_size() + Vector2(24, 12)) / fine.get_size()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position = at
	_sorted.add_child(s)
	return s


## Rimette persone, cose e obiettivo secondo lo stato della storia.
func refresh() -> void:
	for w in people:
		w.queue_free()
	people.clear()
	for t: Dictionary in _things:
		if t.has("node") and is_instance_valid(t["node"]):
			t["node"].queue_free()
	_things.clear()
	_near = null
	var now := Game.now()
	if now.get("area", "") == Game.area:
		var w := _person(now["who"], Vector2(now["x"], now["y"]), "down")
		w.story = true
	for p: Dictionary in DB.world["people"]:
		if p["id"] == now.get("who", ""):
			continue
		for a: Dictionary in p["at"]:
			if Game.cond(a.get("if", "")):
				if a["area"] == Game.area:
					var w := _person(p["id"], Vector2(a["x"], a["y"]), a["dir"])
					if a.has("to"):
						w.patrol = true
						w.goal = Vector2(a["to"][0], a["to"][1])
				break
	for t: Dictionary in DB.world["things"]:
		if t["area"] == Game.area and Game.cond(t.get("if", "")):
			var o := t.duplicate()
			o["pos"] = Vector2(t["x"], t["y"])
			if t.has("img"):
				o["node"] = _prop(t["img"], o["pos"])
			_things.append(o)
	_asks = people.filter(func(w: Walker) -> bool: return not w.story and tells_new(lines_for(w.id)))
	_asks += _things.filter(func(o: Dictionary) -> bool: return tells_new(o.get("lines", [])) or o.get("open", "") == "invite" and Game.can_invite() or o.get("open", "") == "dream" and not Game.flags.has("sogno"))
	_solids.clear()
	for r: Array in _map["solids"]:
		_solids.append(Rect2(r[0], r[1], r[2], r[3]))
	_goal.text = now["goal"] if now.has("goal") else "Il mondo è tuo: esplora, allenati, sfida chi vuoi"
	(_hud.get_node("Goal") as Control).reset_size()
	_find_target(now)


func _person(id: String, at: Vector2, dir: String) -> Walker:
	var w := Walker.new(id, at, dir)
	_sorted.add_child(w)
	people.append(w)
	return w


## Dove andare: la persona della storia se e' qui, altrimenti l'uscita giusta.
func _find_target(now: Dictionary) -> void:
	_target = {}
	if not now.has("area"):
		return
	if now["area"] == Game.area:
		_target = {"pos": Vector2(now["x"], now["y"] - 46)}
		return
	var first := route(Game.area, now["area"])
	if not first.is_empty():
		var r := _rect(first["r"])
		_target = {"pos": r.get_center().clamp(Vector2(20, 34), Vector2(_map["w"] - 20, _map["h"] - 12)), "exit": true}


## Prima uscita da prendere per andare da una zona all'altra (ricerca in ampiezza).
static func route(from: String, to: String) -> Dictionary:
	var queue: Array = [[from, {}]]
	var seen := {from: true}
	while not queue.is_empty():
		var q: Array = queue.pop_front()
		for e: Dictionary in DB.map[q[0]]["exits"]:
			if seen.has(e["to"]) or not Game.cond(e["need"]):
				continue
			var first: Dictionary = e if q[1].is_empty() else q[1]
			if e["to"] == to:
				return first
			seen[e["to"]] = true
			queue.append([e["to"], first])
	return {}


static func _rect(r: Array) -> Rect2:
	return Rect2(r[0], r[1], r[2], r[3])


# --- movimento --------------------------------------------------------------

func _feet(p: Vector2) -> Rect2:
	return Rect2(p - Vector2(7, 6), Vector2(14, 7))


func _blocked(p: Vector2, from: Vector2) -> bool:
	var f := _feet(p)
	var was := _feet(from)
	if f.position.x < 0 or f.end.x > _map["w"] or f.position.y < -20 or f.end.y > _map["h"] + 20:
		return true
	for r in _solids:
		if r.intersects(f) and not r.intersects(was):      # chi e' gia' dentro puo' uscire
			return true
	for w in people:
		if w.body().intersects(f) and not w.body().intersects(was):
			return true
	return false


## Punto libero piu' vicino: serve dopo le scene, se qualcuno occupa il posto di Leo.
func _free_spot(p: Vector2) -> Vector2:
	for r in [0, 20, 36, 54, 76, 100]:
		for a in 8:
			var q: Vector2 = p + Vector2.from_angle(PI / 2 + a * TAU / 8) * r
			var f := _feet(q)
			if q.x > 20 and q.y > 20 and q.x < _map["w"] - 20 and q.y < _map["h"] - 5 \
					and not _solids.any(func(s: Rect2) -> bool: return s.intersects(f)) \
					and not people.any(func(w: Walker) -> bool: return w.body().grow(3).intersects(f)):
				return q
	return p


func _keys() -> Vector2:
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")


func _process(dt: float) -> void:
	_time += dt
	_water.queue_redraw()
	_marks.queue_redraw()
	if not _busy:
		walk(_joy if _joy.length() > 0.2 else _keys(), dt)
		_people_walk(dt)
	_hud.queue_redraw()


func walk(v: Vector2, dt: float) -> void:
	v = v.limit_length(1.0)
	var from := me.position
	var d := v * SPEED * minf(dt, 0.05)
	if d != Vector2.ZERO:
		if not _blocked(me.position + Vector2(d.x, 0), me.position):
			me.position.x += d.x
		if not _blocked(me.position + Vector2(0, d.y), me.position):
			me.position.y += d.y
	me.step(v * SPEED if v != Vector2.ZERO else Vector2.ZERO, dt)
	Game.pos = me.position
	_camera()
	_pick_up()
	_find_near()
	if me.position != from:
		_check_exits(from)


func _people_walk(dt: float) -> void:
	for w in people:
		if not w.patrol:
			_look_around(w, dt)
			continue
		if w.wait > 0.0 or w.position.distance_to(me.position) < 46.0:
			w.wait = maxf(0.0, w.wait - dt)
			w.step(Vector2.ZERO, dt)
			continue
		var d := w.goal - w.position
		var mv := d.limit_length(62.0 * dt)
		w.position += mv
		w.step(d.normalized() * 90.0, dt)
		if d.length() < 2.0:
			var h := w.home
			w.home = w.goal
			w.goal = h
			w.wait = randf_range(0.4, 1.6)


## Chi sta fermo si guarda intorno, e si gira verso Leo quando passa.
func _look_around(w: Walker, dt: float) -> void:
	w.idle -= dt
	if w.idle > 0.0:
		return
	if w.position.distance_to(me.position) < 72.0:
		w.look_at_point(me.position)
		w.idle = 0.5
	elif w.dir != w.rest:
		w.face(w.rest)
		w.idle = randf_range(2.5, 7.0)
	else:
		w.face(["left", "right", "down"].pick_random())
		w.idle = randf_range(0.8, 1.8)


func _camera() -> void:
	var view := size / ZOOM
	var c := Vector2(me.position.x, me.position.y - 14) - view / 2
	var m := Vector2(_map["w"], _map["h"]) - view
	c.x = clampf(c.x, 0, m.x) if m.x > 0 else m.x / 2
	c.y = clampf(c.y, 0, m.y) if m.y > 0 else m.y / 2
	world.position = (-c * ZOOM).round()


func _pick_up() -> void:
	for k: String in _figs.keys():
		var n: Sprite2D = _figs[k]
		if n.position.distance_to(me.position) < 20.0:
			n.queue_free()
			_figs.erase(k)
			Game.flags[k] = 1
			Game.flags["figurine"] = Game.num("figurine") + 1
			Snd.play("levelup")
			_say_toast("Figurina %d di %d" % [Game.num("figurine"), DB.world["figurine"].size()])


func _find_near() -> void:
	_near = null
	var best := REACH
	for w in people:
		var d := w.position.distance_to(me.position)
		if d < best:
			best = d
			_near = w
	if _near == null:
		for t: Dictionary in _things:
			var d: float = t["pos"].distance_to(me.position)
			if d < best:
				best = d
				_near = t
	_act.visible = _near != null
	if _near is Dictionary:
		_act_l.text = _near["label"]
	elif _near:
		_act_l.text = "GIOCA" if _near.story and Game.now().has("match") else "PARLA"


func _check_exits(from: Vector2) -> void:
	for e: Dictionary in _map["exits"]:
		if not _rect(e["r"]).has_point(me.position):
			continue
		if not Game.cond(e["need"]):
			me.position = from
			_say_toast("Il traghetto non è ancora pronto a partire.")
			return
		_leave(e)
		return


func _leave(e: Dictionary) -> void:
	_busy = true
	_release_joy()
	Snd.play("swoosh")
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.2)
	await t.finished
	load_area(e["to"], Vector2(e["x"], e["y"]), e["dir"])
	_busy = false
	Game.save_game()
	_say_toast(_map["name"])


# --- dialoghi ---------------------------------------------------------------

func act() -> void:
	if _busy or _near == null:
		return
	_release_joy()
	me.step(Vector2.ZERO, 0)
	if _near is Dictionary:
		Snd.play("click")
		match _near.get("open", ""):
			"training": get_parent().show_screen(TrainingScreen.new())
			"squad": get_parent().show_screen(SquadScreen.new())
			"cup": get_parent().cup()
			"dream": get_parent().dream()
			"invite": get_parent().show_screen(InviteScreen.new())
			"shop": get_parent().show_screen(ShopScreen.new())
			_: talk(_near["lines"])
		return
	var w: Walker = _near
	Snd.play("click")
	me.look_at_point(w.position)
	w.look_at_point(me.position)
	if w.story:
		_busy = true
		get_parent().story()
		return
	talk(lines_for(w.id))


## La prima battuta che vale adesso.
static func lines_for(id: String) -> Array:
	for p: Dictionary in DB.world["people"]:
		if p["id"] == id:
			for s: Dictionary in p["say"]:
				if Game.cond(s["if"]):
					return s["lines"]
	return []


## Vero se queste battute possono cominciare o portare avanti un incarico.
static func tells_new(lines: Array) -> bool:
	for l: Variant in lines:
		if l is String:
			if l.begins_with("!flag:") and Game.num(l.substr(6)) == 0:
				return true
		elif l.has("opts"):
			for o: Dictionary in l["opts"]:
				if tells_new(o["then"]):
					return true
		elif l.has("drill"):
			if tells_new(l["good"] + l["ok"]):
				return true
		elif tells_new(l["then"] if Game.cond(l["if"]) else l["else"]):
			return true
	return false


func talk(lines: Array) -> void:
	if lines.is_empty():
		return
	_busy = true
	_hud.hide()
	var s := StoryScreen.new()
	s.overlay = true
	s.setup(lines)
	add_child(s)
	await s.done
	s.queue_free()
	_hud.show()
	refresh()
	_find_near()
	_busy = false
	Game.save_game()


func _say_toast(t: String, secs := 1.8) -> void:
	if is_instance_valid(_toast):
		_toast.queue_free()
	_toast = PanelContainer.new()
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_child(UI.label(t, 24, UI.GOLD))
	_hud.add_child(_toast)
	_toast.reset_size()
	_toast.position = Vector2((size.x - _toast.size.x) / 2, 58)
	var w := _toast.create_tween()
	w.tween_interval(secs)
	w.tween_property(_toast, "modulate:a", 0.0, 0.4)
	w.tween_callback(_toast.queue_free)


func _diary() -> void:
	if _busy:
		return
	_busy = true
	_release_joy()
	var dim := ColorRect.new()
	dim.name = "Diary"
	dim.color = Color(0.02, 0.03, 0.1, 0.75)
	add_child(UI.full(dim))
	var c := CenterContainer.new()
	dim.add_child(UI.full(c))
	var p := PanelContainer.new()
	c.add_child(p)
	var v := UI.vbox(5)
	p.add_child(v)
	var title := "Storia completata" if Game.finished() else "Capitolo %d di %d: %s" % [Game.chapter + 1, DB.chapters.size(), DB.chapters[Game.chapter]["title"]]
	v.add_child(UI.label(title + ("" if Game.season == 1 else "  (stagione %d)" % Game.season), 26, UI.GOLD))
	var sc := UI.scroll()
	sc.custom_minimum_size = Vector2(520, 200)
	v.add_child(sc)
	var l := UI.vbox(4)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(l)
	var row := func(t: String, col: Color) -> void:
		var x := UI.label(t, 20, col)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_child(x)
	row.call(_goal.text, UI.CREAM)
	row.call("Monete: %d" % Game.coins, UI.GOLD)
	row.call("Figurine: %d di %d" % [Game.num("figurine"), DB.world["figurine"].size()], Color("7ac0ff"))
	for q: Dictionary in DB.world["quests"]:
		if Game.cond(q["done"]):
			row.call("%s: fatto!" % q["name"], UI.GREEN)
		elif Game.cond(q["if"]):
			row.call("%s: %s" % [q["name"], q["text"]], UI.CREAM)
	for id: String in InviteScreen.mates():
		if Game.hearts(id) > 0:
			var hb := UI.hbox(8)
			var nm := UI.label(DB.people[id]["short"], 20, Color("ffb0c8"))
			nm.custom_minimum_size.x = 90
			hb.add_child(nm)
			hb.add_child(Hearts.make(Game.hearts(id), 16))
			l.add_child(hb)
	var foot := UI.hbox(8)
	v.add_child(foot)
	foot.add_child(UI.button("Album" if Awards.waiting() == 0 else "Album (%d)" % Awards.waiting(), func() -> void:
		Game.save_game()
		get_parent().show_screen(AlbumScreen.new()), Vector2(150, 42), Color("8a5bd0")))
	foot.add_child(UI.button("Guida", func() -> void: add_child(GuidePanel.new()), Vector2(150, 42), Color("3f6fc0")))
	foot.add_child(UI.button("Chiudi", _close_diary, Vector2(200, 42), Color("5a648c")))
	for b: Button in foot.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _close_diary() -> void:
	get_node("Diary").queue_free()
	_busy = false


func back() -> void:
	for c in get_children():
		if c is StoryScreen:
			c.back()
			return
	if has_node("Diary"):
		if not get_node("Diary").is_queued_for_deletion():
			_close_diary()
	elif not _busy:
		_busy = true
		get_parent().menu()


# --- disegno ----------------------------------------------------------------

func _draw_water() -> void:
	var rs: Array = _map["water"]
	for r: Array in rs:
		for i in int(r[2] * r[3] / 3600):
			var x: float = fmod(i * 97.3 + _time * 5.0, r[2] - 20)
			var y: float = fmod(i * 61.7, r[3] - 6)
			var a := sin(_time * 1.6 + i * 1.9)
			if a > 0.1:
				_water.draw_rect(Rect2(r[0] + x, r[1] + y, 8 + a * 8, 1.5), Color(0.8, 0.95, 1.0, a * 0.6))


func _draw_marks() -> void:
	world.modulate = TINT[light()]
	for k: String in _figs:
		var p: Vector2 = _figs[k].position + Vector2(5, -17)
		var s := 2.0 + 3.0 * absf(sin(_time * 4.0))
		_marks.draw_line(p - Vector2(s, 0), p + Vector2(s, 0), Color.WHITE, 1.2)
		_marks.draw_line(p - Vector2(0, s), p + Vector2(0, s), Color.WHITE, 1.2)
	for t: Dictionary in _things:
		if t.has("stone"):
			var c := Color(t["stone"])
			for k: Array in [[Vector2(0, 1), 6.5, Color(0, 0, 0, 0.35)], [Vector2.ZERO, 6.0, c.darkened(0.35)], [Vector2(-0.8, -1), 4.6, c]]:
				_marks.draw_set_transform(t["pos"] + k[0], 0, Vector2(1, 0.7))
				_marks.draw_circle(Vector2.ZERO, k[1], k[2])
			_marks.draw_set_transform(Vector2.ZERO)
	for o: Variant in _asks:
		var p: Vector2 = o["pos"] + Vector2(0, -52 if o.has("img") else -22 if o.has("stone") else -34) if o is Dictionary else o.position + Vector2(0, -50)
		_exclaim(_marks, p + Vector2(0, sin(_time * 3.0) * 1.5))
	if light() == "night":
		for q: Array in _map["props"]:
			if q[0] == "lampione":
				for r in [34.0, 24.0, 14.0]:
					_marks.draw_circle(Vector2(q[1], q[2] - 60), r, Color(1.9, 1.6, 0.8, 0.13))
	if _target.is_empty():
		return
	_arrow(_marks, _target["pos"] + Vector2(0, sin(_time * 5.0) * 3.0), Vector2.DOWN, 9.0)


## Fumetto con il punto esclamativo: qui c'e' un incarico.
func _exclaim(c: CanvasItem, p: Vector2) -> void:
	for k: Array in [[8.5, Color("1e1628")], [7.0, UI.CREAM]]:
		var r: float = k[0]
		c.draw_circle(p, r, k[1])
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.45, r * 0.8), p + Vector2(r * 0.45, r * 0.8), p + Vector2(0, r * 1.5)]), k[1])
	c.draw_line(p + Vector2(0, -4.5), p + Vector2(0, 1), Color("e0503a"), 2.4)
	c.draw_circle(p + Vector2(0, 4), 1.4, Color("e0503a"))


func _arrow(c: CanvasItem, p: Vector2, d: Vector2, s: float) -> void:
	var n := d.orthogonal()
	for k: Array in [[1.28, Color("1e1628")], [1.0, UI.GOLD]]:       # contorno e punta di freccia
		var z: float = s * k[0]
		c.draw_colored_polygon(PackedVector2Array([p + d * z * 1.3, p - d * z + n * z * 0.8, p - d * z * 0.5, p - d * z - n * z * 0.8]), k[1])


## Ora del giorno, presa dalla scena che sta per cominciare.
func light() -> String:
	var now := Game.now()
	if now.has("match"):
		return "night" if DB.chapters[Game.chapter]["stadium"] == "night" else "day"
	for l: Variant in now.get("lines", []):
		if l is String and l.begins_with("@bg:"):
			for k in ["night", "sunset"]:
				if l.ends_with(k):
					return k
			break
	return "day"


func _draw_hud() -> void:
	if _joy_id != -99:
		_hud.draw_circle(_joy_from, 44, Color(1, 1, 1, 0.14))
		_hud.draw_arc(_joy_from, 44, 0, TAU, 28, Color(1, 1, 1, 0.5), 2)
		_hud.draw_circle(_joy_from + _joy * 34, 17, Color(1, 0.7, 0.3, 0.75))
	if _target.is_empty():
		return
	var p: Vector2 = world.position + _target["pos"] * ZOOM
	var safe := Rect2(Vector2(26, 62), size - Vector2(52, 92))
	if not safe.grow(14).has_point(p):        # obiettivo fuori dallo schermo: freccia sul bordo
		var c := size / 2
		_arrow(_hud, p.clamp(safe.position, safe.end), (p - c).normalized(), 12.0)


# --- tocchi -----------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if _busy:
		return
	if e is InputEventScreenTouch:
		if e.pressed and e.position.x < size.x * 0.62 and _joy_id == -99:
			_joy_id = e.index
			_joy_from = e.position
			_joy = Vector2.ZERO
		elif e.pressed and e.position.x >= size.x * 0.62:
			act()
		elif not e.pressed and e.index == _joy_id:
			_release_joy()
	elif e is InputEventScreenDrag and e.index == _joy_id:
		_joy = ((e.position - _joy_from) / 40.0).limit_length(1.0)


func _input(e: InputEvent) -> void:       # il rilascio puo' avvenire sopra un altro controllo
	if e is InputEventScreenTouch and not e.pressed and e.index == _joy_id:
		_release_joy()
	elif e.is_action_pressed("ui_accept") and not _busy:
		act()


func _release_joy() -> void:
	_joy_id = -99
	_joy = Vector2.ZERO
