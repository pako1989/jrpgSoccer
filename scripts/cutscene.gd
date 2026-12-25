class_name Cutscene
extends Control
## Scene d'azione a tutto schermo: duelli, tiri speciali, parate, gol, rigori.

const GROUND := 96.0
const SC := 1.5

var night := false
var _bg: TextureRect
var _dot_tex: GradientTexture2D
var _mat: ShaderMaterial
var _stage: Node2D
var _text: Control
var _flash: ColorRect
var _shake := 0.0
var _dir := 1.0
var _run: Array = []       # sprite che stanno correndo
var _t := 0.0
var _ball: FxBall
var _shooter: Sprite2D
var _speed := 1.0
var _spd_target := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	UI.full(self)
	clip_contents = true
	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/speed.gdshader")
	_bg.material = _mat
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(UI.full(_bg))
	_stage = Node2D.new()
	add_child(_stage)
	_text = Control.new()
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full(_text))
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full(_flash))


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		Engine.time_scale = 3.5      # un tocco accelera la scena
		accept_event()


func _process(d: float) -> void:
	if not visible:
		return
	_t += d
	_speed = lerpf(_speed, _spd_target, minf(1.0, d * 6))
	_mat.set_shader_parameter("clock", fmod(float(_mat.get_shader_parameter("clock")) + d * _speed * _dir, 600.0))
	_mat.set_shader_parameter("speed", _speed)
	_mat.set_shader_parameter("px", Vector2(roundf(size.x / 2), roundf(size.y / 2)))
	_shake = maxf(0.0, _shake - d * 2.4)
	var sh := _shake * _shake * (12.0 if Game.options["shake"] else 0.0)
	_stage.position = size / 2 + Vector2(sin(_t * 83), sin(_t * 71)) * sh
	for s: Sprite2D in _run:
		if is_instance_valid(s):
			_pose(s, "run%d" % (int(_t * 11 + s.get_meta("off", 0)) % 4))


func _pose(s: Sprite2D, pose: String) -> void:
	var id: String = s.get_meta("id")
	if AnimeBody.has(id):
		AnimeBody.pose(s, id, pose, s.offset)
	else:
		s.texture = DB.action(id, pose)


func _spr(id: String, pose: String, x: float, flip := false, y := GROUND) -> Sprite2D:
	var s := Sprite2D.new()
	s.set_meta("id", id)
	s.centered = true
	s.offset = Vector2(0, -66)
	s.scale = Vector2(-SC if flip else SC, SC)
	s.position = Vector2(x, y)
	_stage.add_child(s)
	_pose(s, pose)
	return s


func begin(dir: float) -> void:
	for c in _stage.get_children():
		c.queue_free()
	for c in _text.get_children():
		c.queue_free()
	_run.clear()
	_ball = null
	_shooter = null
	_dir = dir
	_stage.scale = Vector2(dir, 1)
	_bg.texture = DB.tex("bg/stadium_night" if night else "bg/stadium_day")
	_mat.set_shader_parameter("clock", 0.0)
	_energy(0.0)
	_spd_target = 1.0
	_speed = 1.0
	_shake = 0.0
	Engine.time_scale = 1.8 if Game.options["fast"] else 1.0
	visible = true


func end() -> void:
	visible = false
	Engine.time_scale = 1.0


func _energy(e: float, col := Color("1d2f6b"), glow := Color.WHITE, radial := 0.0) -> void:
	_mat.set_shader_parameter("energy", e)
	_mat.set_shader_parameter("tint", col)
	_mat.set_shader_parameter("glow", glow)
	_mat.set_shader_parameter("radial", radial)


func wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


## Attende un tween anche se e' gia' finito (con un fotogramma lento il segnale andrebbe perso).
func done(t: Tween) -> void:
	if t.is_valid() and t.is_running():
		await t.finished


func tw() -> Tween:
	return create_tween()


func flash(a := 0.8, t := 0.22, col := Color.WHITE) -> void:
	if not Game.options["flash"]:
		a *= 0.25
	_flash.color = Color(col, a)
	tw().tween_property(_flash, "color:a", 0.0, t)


func hit(power := 0.7) -> void:
	_shake = maxf(_shake, power)
	Game.vibrate(int(40 + power * 60))


func _mkball(at: Vector2) -> FxBall:
	_ball = FxBall.new()
	_ball.position = at
	_stage.add_child(_ball)
	return _ball


## Grande scritta con entrata elastica.
func shout(text: String, col := UI.GOLD, sz := 56, y := 0.0) -> Label:
	var l := UI.label(text, sz, col, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(size.x, 80)
	l.position = Vector2(0, size.y / 2 - 40 + y)
	l.pivot_offset = l.size / 2
	_text.add_child(l)
	l.scale = Vector2(2.2, 2.2)
	l.modulate.a = 0.0
	var t := tw().set_parallel()
	t.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 1.0, 0.1)
	return l


func info(text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color("0c1230d0"), Color.TRANSPARENT, 0, 4, 12))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(UI.label(text, 20))
	_text.add_child(p)
	p.reset_size()
	p.position = Vector2((size.x - p.get_combined_minimum_size().x) / 2, size.y - 44)


## Taglio in diagonale con il volto e il nome della tecnica.
func cutin(pid: String, tech: String, right := false) -> void:
	var t: Dictionary = DB.techs[tech]
	var col := Color(t["color"])
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = size
	root.clip_contents = true
	_text.add_child(root)
	var back := TextureRect.new()
	back.texture = DB.tex("bg/stadium_night")
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.size = size
	var m := ShaderMaterial.new()
	m.shader = _mat.shader
	m.set_shader_parameter("energy", 1.0)
	m.set_shader_parameter("tint", col.darkened(0.45))
	m.set_shader_parameter("glow", col.lightened(0.3))
	m.set_shader_parameter("px", size / 2)
	back.material = m
	back.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.add_child(back)
	var scene := DB.art("specials/" + tech)
	if scene:
		# Tecnica con illustrazione propria: riempie lo schermo e avanza verso chi guarda.
		var pic := TextureRect.new()
		pic.texture = scene
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.flip_h = right
		pic.size = size
		pic.pivot_offset = size * Vector2(0.4 if right else 0.6, 0.45)
		pic.scale = Vector2(1.35, 1.35)
		root.add_child(pic)
		var z := tw()
		z.tween_property(pic, "scale", Vector2(1.08, 1.08), 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		z.tween_property(pic, "scale", Vector2.ONE, 1.0)
	else:
		var ids: Array = [pid]
		if t.has("duo"):
			ids.append(t["duo"])
		for i in ids.size():
			var f := UI.pic(DB.portrait(ids[i], "shout" if i == 0 else "determined"), Vector2(448, 448))
			f.flip_h = right
			var side := right if i == 0 else not right
			if i == 1:
				f.flip_h = not right
			var x1 := (size.x - 400.0) if side else -48.0
			f.position = Vector2(size.x if side else -448.0, -62)
			root.add_child(f)
			tw().tween_property(f, "position:x", x1, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw().tween_property(f, "position:y", -76.0, 1.1)
	var strip := ColorRect.new()
	strip.color = Color(0.05, 0.05, 0.12, 0.85)
	strip.size = Vector2(size.x + 40, 74)
	strip.position = Vector2(-20, size.y - 104)
	strip.rotation = -0.03
	root.add_child(strip)
	var l := UI.label(t["name"].to_upper() + "!", 60, Color.WHITE, 16)
	l.add_theme_color_override("font_outline_color", col.darkened(0.6))
	l.size = Vector2(size.x, 74)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(-size.x if right else size.x, size.y - 108)
	l.rotation = -0.03
	root.add_child(l)
	tw().tween_property(l, "position:x", 0.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Snd.play("cutin")
	flash(0.7, 0.2, col.lightened(0.5))
	var clk := func(v: float) -> void: m.set_shader_parameter("clock", v)
	tw().tween_method(clk, 0.0, 1.2, 1.2)
	await wait(1.15)
	root.queue_free()
	flash(0.5, 0.15)


func _ghosts(s: Sprite2D, col: Color, n := 5) -> void:
	for i in n:
		if not is_instance_valid(s):
			return
		var g: Sprite2D = s.duplicate()
		g.modulate = Color(col, 0.5)
		_stage.add_child(g)
		_stage.move_child(g, 0)
		var t := tw()
		t.tween_property(g, "modulate:a", 0.0, 0.35)
		t.tween_callback(g.queue_free)
		await wait(0.05)


## Tondo morbido per le particelle.
func _dot() -> Texture2D:
	if not _dot_tex:
		var g := Gradient.new()
		g.colors = [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]
		g.offsets = [0.0, 0.7, 1.0]
		_dot_tex = GradientTexture2D.new()
		_dot_tex.gradient = g
		_dot_tex.width = 24
		_dot_tex.height = 24
		_dot_tex.fill = GradientTexture2D.FILL_RADIAL
		_dot_tex.fill_from = Vector2(0.5, 0.5)
		_dot_tex.fill_to = Vector2(1.0, 0.5)
	return _dot_tex


func _dust(at: Vector2, col := Color("e8e0c8"), n := 14, v := 130.0) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = n
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.55
	p.direction = Vector2(0, -1)
	p.spread = 85
	p.gravity = Vector2(0, 300)
	p.initial_velocity_min = v * 0.4
	p.initial_velocity_max = v
	p.texture = _dot()
	p.scale_amount_min = 0.2
	p.scale_amount_max = 0.5
	p.color = col
	_stage.add_child(p)
	p.emitting = true


func duel(e: Dictionary) -> void:
	var a: MatchSim.Player = e["att"]
	var d: MatchSim.Player = e["def"]
	var ao: Dictionary = e["ao"]
	var dop: Dictionary = e["dop"]
	var win: bool = e["win"]
	begin(1.0 if a.team == 0 else -1.0)
	var sa := _spr(a.id, "run0", -size.x * 0.42)
	var sd := _spr(d.id, "run0", size.x * 0.42, true)
	sd.set_meta("off", 2)
	_run = [sa, sd]
	var b := _mkball(Vector2(-size.x * 0.42 + 44, GROUND + 6))
	info("%s: %s   contro   %s: %s" % [a.short, MatchSim.title(ao), d.short, MatchSim.title(dop)])
	var t := tw().set_parallel()
	t.tween_property(sa, "position:x", -92.0, 0.42)
	t.tween_property(b, "position:x", -46.0, 0.42)
	t.tween_property(sd, "position:x", 96.0, 0.42)
	await done(t)
	var ac := Color.WHITE
	if ao["tech"] != "":
		await cutin(a.id, ao["tech"], a.team == 1)
		b.fx = DB.techs[ao["tech"]]["fx"]
		b.col = Color(DB.techs[ao["tech"]]["color"])
		ac = b.col
	if dop["tech"] != "":
		await cutin(d.id, dop["tech"], d.team == 1)
	var dc := Color(DB.techs[dop["tech"]]["color"]) if dop["tech"] != "" else Color("e8e0c8")
	_run = []
	var res := ""
	if ao["type"] == "dribble":
		_pose(sd, {"tackle": "slide", "intercept": "ready", "block": "block"}[dop["type"]])
		_dust(Vector2(80, GROUND), dc)
		_run = [sa]
		if win:
			Snd.play("dribble")
			b.power = 0.6
			_ghosts(sa, ac)
			t = tw().set_parallel()
			t.tween_property(sa, "position:x", size.x * 0.36, 0.42).set_trans(Tween.TRANS_QUAD)
			t.tween_property(sa, "position:y", GROUND - 34, 0.2)
			t.tween_property(sa, "position:y", GROUND, 0.2).set_delay(0.22)
			t.tween_property(b, "position", Vector2(size.x * 0.36 + 46, GROUND + 6), 0.42).set_trans(Tween.TRANS_QUAD)
			t.tween_property(sd, "position:x", -30.0, 0.35)
			await wait(0.3)
			_pose(sd, "fall")
			res = "SUPERATO!"
		else:
			Snd.play("tackle")
			hit(0.6)
			t = tw().set_parallel()
			t.tween_property(sd, "position:x", -40.0, 0.22)
			await wait(0.14)
			flash(0.5)
			_dust(Vector2(-50, GROUND), dc, 18)
			_run = []
			_pose(sa, "fall")
			t = tw().set_parallel()
			t.tween_property(sa, "position", Vector2(-170, GROUND), 0.35)
			t.tween_property(b, "position", Vector2(-size.x * 0.2, GROUND - 60), 0.35)
			await wait(0.2)
			_pose(sd, "stop")
			res = "PALLA PERSA!"
	else:
		_pose(sa, "kick1")
		_pose(sd, {"tackle": "slide", "intercept": "ready", "block": "block"}[dop["type"]])
		await wait(0.16)
		_pose(sa, "kick3")
		Snd.play("pass")
		b.power = 0.8
		b.rotation = -0.5
		if win:
			if dop["type"] == "tackle":
				tw().tween_property(sd, "position:x", 20.0, 0.3)
			t = tw()
			t.tween_property(b, "position", Vector2(size.x * 0.6, -120), 0.42)
			await done(t)
			if ao["type"] == "onetwo" and e.get("target"):
				var mate := _spr(e["target"].id, "kick3", size.x * 0.5, true, GROUND - 20)
				tw().tween_property(mate, "position:x", size.x * 0.3, 0.15)
				_run = [sa]
				b.position = Vector2(size.x * 0.3, 10)
				b.rotation = PI - 0.4
				_ghosts(sa, Color.WHITE)
				t = tw().set_parallel()
				t.tween_property(b, "position", Vector2(196, GROUND), 0.3)
				t.tween_property(sa, "position:x", 150.0, 0.32)
				Snd.play("pass", 1.2)
				await done(t)
				res = "TRIANGOLO!"
			else:
				res = "PASSATA!"
		else:
			t = tw()
			t.tween_property(b, "position", sd.position + Vector2(-22, -44), 0.16)
			await done(t)
			_pose(sd, "block" if dop["type"] != "tackle" else "stop")
			b.power = 0
			Snd.play("tackle")
			hit(0.5)
			flash(0.4)
			_dust(b.position, dc)
			t = tw()
			t.tween_property(b, "position", sd.position + Vector2(-30, 6), 0.2)
			res = "INTERCETTATO!"
	var good: bool = win == (a.team == 0)
	shout(res, UI.GOLD if good else UI.RED, 52, -92)
	Snd.play("good" if good else "fail", 1.0 if good else 1.3)
	await wait(0.62)
	end()


func shot(e: Dictionary) -> void:
	var p: MatchSim.Player = e["p"]
	var o: Dictionary = e["o"]
	begin(1.0 if p.team == 0 else -1.0)
	var fx := ""
	var col := Color.WHITE
	var tech: String = o["tech"]
	var head: bool = o.get("head", false)
	if tech != "":
		fx = DB.techs[tech]["fx"]
		col = Color(DB.techs[tech]["color"])
		head = DB.techs[tech].get("head", false)
		await cutin(p.id, tech, p.team == 1)
		_energy(0.75, col.darkened(0.6), col.lightened(0.4), 1.0)
	info("%s: %s" % [p.short, MatchSim.title(o)])
	var s := _spr(p.id, "aura", -70)
	_shooter = s
	_spd_target = 0.25
	var b := _mkball(Vector2(-14, GROUND + 6))
	b.fx = fx
	b.col = col
	var air: bool = e["aerial"]
	var fire := Vector2(6, GROUND - 4)
	if air:
		b.position = Vector2(-size.x * 0.5, -150)
		var jump := -46.0 if head else -30.0
		_run = [s]
		var t0 := tw()
		t0.tween_property(b, "position", Vector2(-10, -26 if head else -44), 0.5)
		await wait(0.22)
		_run = []
		_pose(s, "head0" if head else "over0")
		tw().tween_property(s, "position:y", GROUND + jump, 0.26).set_ease(Tween.EASE_OUT)
		await wait(0.27)
		fire = b.position
		_pose(s, "head1" if head else "over1")
	else:
		if tech != "":
			Snd.play("charge")
			var au := CPUParticles2D.new()
			au.position = Vector2(-70, GROUND)
			au.amount = 40
			au.lifetime = 0.6
			au.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			au.emission_rect_extents = Vector2(50, 6)
			au.direction = Vector2(0, -1)
			au.spread = 6
			au.gravity = Vector2(0, -260)
			au.initial_velocity_min = 90
			au.initial_velocity_max = 200
			au.texture = _dot()
			au.scale_amount_min = 0.2
			au.scale_amount_max = 0.4
			au.color = col.lightened(0.3)
			_stage.add_child(au)
			await wait(0.55)
			au.emitting = false
		_pose(s, "kick0")
		await wait(0.16)
		_pose(s, "kick1")
		await wait(0.2)
		_pose(s, "kick2")
		await wait(0.05)
		_pose(s, "kick3")
	# impatto
	b.position = fire
	flash(0.95 if tech != "" else 0.5, 0.25, col.lightened(0.6))
	Snd.play("power_kick" if tech != "" else "kick")
	hit(1.0 if tech != "" else 0.45)
	_dust(fire, col.lightened(0.2), 24 if tech != "" else 12, 230)
	b.power = 1.0 if tech != "" else 0.6
	await wait(0.09)
	_energy(1.0 if tech != "" else 0.0, col.darkened(0.55), col.lightened(0.5), 0.0)
	_spd_target = 3.2 if tech != "" else 2.0
	var t := tw().set_parallel()
	t.tween_property(s, "position:x", -size.x * 0.75, 0.3)
	t.tween_property(b, "position", Vector2(0, 10), 0.3)
	Snd.play("swoosh")
	await wait(0.42)
	for bl: Dictionary in e["blockers"]:
		var q: MatchSim.Player = bl["p"]
		var sb := _spr(q.id, "block", size.x * 0.7, true, GROUND - 6)
		t = tw()
		t.tween_property(sb, "position:x", 44.0, 0.2)
		await done(t)
		hit(0.6)
		flash(0.5, 0.15)
		_dust(Vector2(20, 10), col, 16, 200)
		Snd.play("tackle", 0.9)
		if bl["stop"]:
			b.power = 0
			b.fx = ""
			t = tw().set_parallel()
			t.tween_property(b, "position", Vector2(-size.x * 0.3, -190), 0.45)
			_spd_target = 0.1
			_energy(0.0)
			var ok: bool = q.team == 0
			shout("BLOCCATO!", UI.GOLD if ok else UI.RED, 56, -80)
			info("%s ferma il tiro!" % q.short)
			Snd.play("good" if ok else "fail")
			await wait(0.8)
			end()
			return
		_pose(sb, "fall")
		t = tw().set_parallel()
		t.tween_property(sb, "position", Vector2(-size.x * 0.7, -90), 0.35)
		t.tween_property(sb, "rotation", -5.0, 0.35)
		await wait(0.24)
	# resta sospesa: ora tocca al portiere (evento "save")
	Engine.time_scale = 1.0


func save(e: Dictionary) -> void:
	var gk: MatchSim.Player = e["gk"]
	var ko: Dictionary = e["ko"]
	Engine.time_scale = 1.8 if Game.options["fast"] else 1.0
	var b := _ball
	if ko["tech"] != "":
		await cutin(gk.id, ko["tech"], gk.team == 1)
	for c in _text.get_children():
		c.queue_free()
	info("%s: %s" % [gk.short, MatchSim.title(ko)])
	_energy(0.0)
	_spd_target = 0.0
	var gx := minf(size.x * 0.5 - 70, 270.0)
	var net := Sprite2D.new()
	net.texture = DB.art("ui_hd/goal")
	net.scale = Vector2.ONE * 230.0 / net.texture.get_height()
	net.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	net.position = Vector2(gx + 40, GROUND - 96)
	_stage.add_child(net)
	_stage.move_child(net, 0)
	var k := _spr(gk.id, "ready", gx - 90, true)
	b.position = Vector2(-size.x * 0.55, 20)
	b.power = maxf(b.power, 0.5)
	await wait(0.2)
	var res: String = e["result"]
	var ty := -36.0
	var kc := Color(DB.techs[ko["tech"]]["color"]) if ko["tech"] != "" else Color.WHITE
	_pose(k, "dive0")
	if ko["tech"] != "":
		_ghosts(k, kc, 6)
	var t := tw().set_parallel()
	t.tween_property(k, "position", Vector2(gx - 96, GROUND - (34 if res != "goal" else 6)), 0.24)
	t.tween_property(b, "position", Vector2(gx - 158, ty), 0.3)
	await wait(0.17)
	_pose(k, "dive1")
	await done(t)
	if res == "goal":
		_pose(k, "fall")
		t = tw().set_parallel()
		t.tween_property(b, "position", Vector2(gx + 74, ty - 14), 0.14)
		t.tween_property(k, "position", Vector2(gx - 150, GROUND), 0.3)
		await wait(0.13)
		b.power = 0
		flash(0.9, 0.3)
		hit(1.0)
		Snd.play("goal")
		if e["p"].team == 1:
			Snd.play("ooh")
		t = tw()
		t.tween_property(net, "scale:x", net.scale.y * 1.25, 0.08)
		t.tween_property(net, "scale:x", net.scale.y, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw().tween_property(b, "position:y", GROUND + 4, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		var ours: bool = e["p"].team == 0
		shout("GOOOL!", UI.GOLD if ours else UI.RED, 84, -70)
		await wait(1.0)
	else:
		Snd.play("save")
		Snd.play("ooh")
		hit(0.7)
		flash(0.6, 0.2, kc)
		_dust(b.position, kc, 18, 200)
		b.power = 0
		var mine: bool = gk.team == 0
		if res == "catch":
			await wait(0.1)
			_pose(k, "catch")
			k.position = Vector2(gx - 100, GROUND)
			b.position = Vector2(gx - 150, GROUND - 62)
			shout("PARATA!", UI.GOLD if mine else UI.RED, 60, -92)
		else:
			t = tw().set_parallel()
			t.tween_property(b, "position", Vector2(-60, -210), 0.45)
			shout("RESPINTA!", UI.GOLD if mine else UI.RED, 60, -92)
		await wait(0.85)
	end()


## L'esultanza: per i nostri arrivano i compagni e piovono coriandoli, per gli altri si fa in fretta.
func goal(e: Dictionary, line: String) -> void:
	var p: MatchSim.Player = e["p"]
	var ours := p.team == 0
	begin(1.0)
	var club: Dictionary = Game.club() if ours else DB.teams[DB.people[p.id]["team"]]
	var col := Color(club["shirt"])
	_energy(1.0, col.darkened(0.45), col.lightened(0.45), 1.0)
	_spd_target = 1.0
	var x := -size.x * (0.2 if ours else 0.24)
	var s := _spr(p.id, "win", x)
	_cheer(s, 0.0)
	var f := UI.pic(DB.portrait(p.id, "happy"), Vector2(224, 224))
	f.position = Vector2(size.x, size.y - 270)
	_text.add_child(f)
	tw().tween_property(f, "position:x", size.x - 262, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shout("%s  %d'" % [DB.people[p.id]["name"], e["minute"]], UI.GOLD, 44, -140)
	if e.get("assist"):
		shout("Assist di %s" % e["assist"].short, UI.CREAM, 24, -104)
	shout(line, Color.WHITE, 40, 142)
	if not ours:
		await wait(1.6)
		end()
		return
	Snd.play("roar")
	await wait(0.3)
	flash(0.5, 0.2, col.lightened(0.6))
	_energy(0.0)
	_spd_target = 0.0
	_confetti([col, Color(club["trim"]), UI.GOLD])
	if p.goals > 1:
		shout("DOPPIETTA!" if p.goals == 2 else ("TRIPLETTA!" if p.goals == 3 else "%d GOL!" % p.goals), Color("ff8a3a"), 42, 96)
	var mates: Array = e.get("mates", [])
	for i in mates.size():
		_join(mates[i].id, x + [-74.0, 72.0, -140.0][i], -1.0 if i != 1 else 1.0, i * 0.1)
	await wait(1.9)
	end()


## Salta sul posto finche' dura la scena.
func _cheer(s: Sprite2D, delay: float) -> void:
	var t := s.create_tween().set_loops(8)
	t.tween_interval(delay + 0.01)
	t.tween_property(s, "position:y", GROUND - 36, 0.17).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "position:y", GROUND, 0.17).set_ease(Tween.EASE_IN)


## Un compagno arriva di corsa e salta anche lui.
func _join(id: String, x: float, side: float, delay: float) -> void:
	var s := _spr(id, "run0", side * size.x * 0.62, side > 0.0)
	_stage.move_child(s, 0)
	s.set_meta("off", randi() % 4)
	_run.append(s)
	var t := s.create_tween()
	t.tween_interval(delay + 0.01)
	t.tween_property(s, "position:x", x, 0.42).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		_run.erase(s)
		_pose(s, "win")
		_cheer(s, delay * 0.6))


func _confetti(cols: Array) -> void:
	for c: Color in cols:
		var p := CPUParticles2D.new()
		p.position = Vector2(0, -size.y / 2 - 20)
		p.amount = 34
		p.lifetime = 2.4
		p.preprocess = 0.5
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(size.x / 2, 10)
		p.direction = Vector2(0, 1)
		p.spread = 30
		p.gravity = Vector2(0, 70)
		p.initial_velocity_min = 60
		p.initial_velocity_max = 150
		p.angular_velocity_min = -300
		p.angular_velocity_max = 300
		p.angle_max = 180
		p.scale_amount_min = 4.0
		p.scale_amount_max = 7.0
		p.color = c
		_stage.add_child(p)


func banner(text: String, sub := "", t := 1.3) -> void:
	begin(1.0)
	_spd_target = 0.1
	_energy(0.55, Color("16224f"), Color.WHITE, 0.0)
	shout(text, UI.GOLD, 64, -16)
	if sub != "":
		shout(sub, UI.CREAM, 30, 44)
	await wait(t)
	end()


func penalty(e: Dictionary) -> void:
	var p: MatchSim.Player = e["p"]
	var gk: MatchSim.Player = e["gk"]
	begin(1.0 if e["team"] == 0 else -1.0)
	_spd_target = 0.0
	var gx := minf(size.x * 0.5 - 70, 270.0)
	var net := Sprite2D.new()
	net.texture = DB.art("ui_hd/goal")
	net.scale = Vector2.ONE * 230.0 / net.texture.get_height()
	net.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	net.position = Vector2(gx + 40, GROUND - 96)
	_stage.add_child(net)
	var k := _spr(gk.id, "ready", gx - 40, true)
	var s := _spr(p.id, "run0", -size.x * 0.45)
	var b := _mkball(Vector2(-100, GROUND + 6))
	_run = [s]
	var t := tw()
	t.tween_property(s, "position:x", -150.0, 0.55)
	await done(t)
	_run = []
	_pose(s, "kick1")
	await wait(0.18)
	_pose(s, "kick3")
	Snd.play("kick")
	hit(0.4)
	b.power = 0.7
	var ys := [-96.0, -40.0, 52.0]      # le tre direzioni diventano alto, centro, basso
	var by: float = ys[e["shot_dir"]]
	_pose(k, "dive0" if e["gk_dir"] != 1 else "block")
	var ky: float = [GROUND - 60, GROUND, GROUND + 4][e["gk_dir"]]
	t = tw().set_parallel()
	t.tween_property(k, "position:y", ky, 0.24)
	var stop := Vector2(gx - 86, by)
	t.tween_property(b, "position", Vector2(gx + 70, by) if e["ok"] else stop, 0.26)
	await wait(0.13)
	if e["gk_dir"] != 1:
		_pose(k, "dive1")
	await done(t)
	var good: bool = e["ok"] == (e["team"] == 0)
	b.power = 0
	if e["ok"]:
		Snd.play("goal")
		Snd.play("roar" if good else "ooh")
		flash()
		shout("GOL!", UI.GOLD if good else UI.RED, 72, -60)
	else:
		Snd.play("save")
		Snd.play("ooh")
		if e["shot_dir"] == e["gk_dir"]:
			tw().tween_property(b, "position", Vector2(-40, -200), 0.4)
			shout("PARATO!", UI.GOLD if good else UI.RED, 64, -60)
		else:
			tw().tween_property(b, "position", Vector2(0, -220), 0.4)
			shout("PALO!", UI.GOLD if good else UI.RED, 72, -60)
	hit(0.7)
	await wait(0.95)
	end()
