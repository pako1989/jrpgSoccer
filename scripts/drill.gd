class_name Drill
extends Control
## Minigiochi dell'allenamento. Ognuno assegna da 0 a 6 punti ed emette done(punti).

signal done(points: int)
signal said(text: String, good: int)      # good: 0 sbagliato, 1 bene, 2 perfetto

const FOE := "molo"            # chi fa da avversario in allenamento, se nessuno e' indicato

var who := "leo"
var foes: Array = []           # avversari di una scena della storia
var sky := "town_sunset"       # sfondo della corsa
var points := 0
var turn := 0
var running := false
var rng := RandomNumberGenerator.new()
var _t := 0.0
var _top: Node2D               # disegnato sopra le figure


static func make(kind: String) -> Drill:
	match kind:
		"tiri": return Shoot.new()
		"slalom": return Slalom.new()
		"passaggi": return Passing.new()
		"muro": return Wall.new()
		"corsa": return Run.new()
	return Saves.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top = Node2D.new()
	_top.z_index = 5
	_top.draw.connect(_draw_top)
	add_child(_top)
	build()


func start() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	running = true
	next()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed and running:
			tap(e.position)
		elif not e.pressed:
			release()


func _process(d: float) -> void:
	if running:
		_t += d
		play(d)
	queue_redraw()
	_top.queue_redraw()


# Da ridefinire in ogni esercizio.
func rules() -> String: return ""
func build() -> void: pass
func next() -> void: pass
func play(_d: float) -> void: pass
func tap(_at: Vector2) -> void: pass
func release() -> void: pass
func _draw_top() -> void: pass


func say(text: String, good: int) -> void:
	Snd.play(["fail", "good", "perfect"][good])
	said.emit(text, good)


func finish() -> void:
	running = false
	points = clampi(points, 0, 6)
	done.emit(points)


## Pausa breve tra una prova e l'altra; falso se la schermata e' stata chiusa.
func wait(s: float) -> bool:
	running = false
	await get_tree().create_timer(s).timeout
	return is_inside_tree()


func figure(id: String, at: Vector2, k: float, row := 0) -> Sprite2D:
	var s := Sprite2D.new()
	DB.dress(s, id, Vector2(0, -18), true)
	s.scale *= k
	s.position = at
	s.frame = row * 8
	add_child(s)
	move_child(_top, -1)
	return s


func ball(at: Vector2, side: float, spin := 0.0) -> void:
	var t := DB.art("ui_hd/ball40")
	var w := t.get_width() / 8.0
	_top.draw_texture_rect_region(t, Rect2(at - Vector2(side, side) / 2, Vector2(side, side)), Rect2(int(spin) % 8 * w, 0, w, t.get_height()))


func rival(i: int) -> String:
	return "%s%d" % [FOE, i] if foes.is_empty() else foes[i % foes.size()]


func shade(at: Vector2, r: float) -> void:
	draw_set_transform(at, 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, r, Color(0.03, 0.1, 0.1, 0.35))
	draw_set_transform(Vector2.ZERO)


func grass(r: Rect2, shift := 0.0) -> void:
	var t := DB.art("bg_hd/pitch")
	var from := Rect2(645 + fposmod(shift, 230.0), 210, 290, 290 * r.size.y / r.size.x)
	draw_texture_rect_region(t, r, from)


func time_bar(left: float) -> void:
	var r := Rect2(size.x / 2 - 120, 52, 240, 9)
	draw_rect(r.grow(2), UI.CREAM)
	draw_rect(r, UI.NAVY)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(left, 0, 1), r.size.y)), UI.GOLD if left > 0.35 else UI.RED)


## Porta vista di fronte, con la rete.
func goal_front(g: Rect2) -> void:
	grass(Rect2(0, g.end.y - 6, size.x, size.y - g.end.y + 6))
	draw_rect(g, Color(0.05, 0.08, 0.2, 0.45))
	var net := Color(1, 1, 1, 0.28)
	for i in range(1, int(g.size.x / 16)):
		draw_line(g.position + Vector2(i * 16, 0), Vector2(g.position.x + i * 16, g.end.y), net, 1)
	for i in range(1, int(g.size.y / 16) + 1):
		draw_line(g.position + Vector2(0, i * 16), Vector2(g.end.x, g.position.y + i * 16), net, 1)
	draw_line(Vector2(0, g.end.y), Vector2(size.x, g.end.y), Color(1, 1, 1, 0.8), 3)
	draw_polyline([Vector2(g.position.x, g.end.y), g.position, Vector2(g.end.x, g.position.y), g.end], Color("3a4468"), 11)
	draw_polyline([Vector2(g.position.x, g.end.y), g.position, Vector2(g.end.x, g.position.y), g.end], Color.WHITE, 7)


# ---------------------------------------------------------------- tiri in porta

## Tre tiri contro un compagno in porta: vicino al palo vale doppio, ma si puo' sbagliare.
class Shoot extends Drill:
	const FLY := 0.5
	var goal := Rect2()
	var keeper: Sprite2D
	var me: Sprite2D
	var kx := 0.0
	var dir := 1.0
	var aim := Vector2.INF
	var fly := 0.0
	var from := Vector2.ZERO

	func rules() -> String:
		return "Tocca la porta dove vuoi tirare. Vicino ai pali vale doppio, ma il portiere si muove!"

	func build() -> void:
		goal = Rect2(size.x / 2 - 185, 84, 370, 132)
		from = Vector2(size.x / 2, size.y - 42)
		kx = goal.get_center().x
		keeper = figure(foes[0] if not foes.is_empty() else "sveva" if who == "dario" else "dario", Vector2(kx, goal.end.y + 4), 2.0, 1)
		me = figure(who, from + Vector2(-46, 18), 2.1, 2)

	func next() -> void:
		aim = Vector2.INF
		fly = 0.0
		dir = [-1.0, 1.0][rng.randi() % 2]
		keeper.rotation = 0
		running = true

	func speed() -> float:
		return 105.0 + turn * 45.0

	func play(d: float) -> void:
		if aim == Vector2.INF:
			kx += dir * speed() * d
			if absf(kx - goal.get_center().x) > 105.0:
				dir = -signf(kx - goal.get_center().x)
		else:
			fly += d
			if fly > 0.14:                     # il portiere si accorge del tiro
				kx = move_toward(kx, aim.x, (150.0 + turn * 25.0) * d)
				keeper.rotation = clampf((aim.x - kx) / 90.0, -0.9, 0.9)
			if fly >= FLY:
				_judge()
		keeper.position.x = kx
		keeper.frame = 8 + 1 + int(_t * 8) % 4

	func tap(at: Vector2) -> void:
		if aim != Vector2.INF:
			return
		aim = Vector2(at.x, minf(at.y, goal.end.y - 10))
		me.frame = 16 + 5
		Snd.play("kick")

	func _judge() -> void:
		turn += 1
		var inside := goal.grow(-6).has_point(aim)
		var high := aim.y < goal.position.y + 40.0
		if not inside:
			say("Fuori!", 0)
		elif absf(aim.x - kx) < (34.0 if high else 46.0):
			say("Parata!", 0)
		elif minf(aim.x - goal.position.x, goal.end.x - aim.x) < 58.0:
			points += 2
			say("ALL'ANGOLINO!", 2)
		else:
			points += 1
			say("Gol!", 1)
		if await wait(0.9):
			me.frame = 16
			if turn < 3:
				next()
			else:
				finish()

	func _draw() -> void:
		goal_front(goal)
		for x: float in [goal.position.x + 4, goal.end.x - 58]:
			draw_rect(Rect2(x, goal.position.y + 4, 54, goal.size.y - 6), Color(UI.GOLD, 0.16 + 0.06 * sin(_t * 5)))
		shade(me.position, 20)
		shade(keeper.position, 18)

	func _draw_top() -> void:
		var k := clampf(fly / FLY, 0, 1)
		var at := from if aim == Vector2.INF else from.lerp(aim, k) - Vector2(0, sin(k * PI) * 26)
		ball(at, lerpf(34, 20, k), fly * 40)


# ---------------------------------------------------------------- slalom

## Tre corsie: si tocca sopra o sotto per scansare chi arriva.
class Slalom extends Drill:
	const ROWS := 11
	var me: Sprite2D
	var lane := 1
	var rows: Array = []          # {x, lanes, nodes, hit}
	var hits := 0
	var passed := 0
	var hurt := 0.0

	func rules() -> String:
		return "Tocca in alto o in basso per cambiare corsia e scansare gli avversari!"

	func lane_y(i: int) -> float:
		return size.y * 0.42 + i * size.y * 0.23

	func build() -> void:
		me = figure(who, Vector2(118, lane_y(1)), 1.7)

	func next() -> void:
		var x := size.x + 60.0
		var last := 1
		for i in ROWS:
			var free := rng.randi() % 3
			if i > 0 and absi(free - last) > 1:     # da una corsia all'altra c'e' sempre il tempo
				free = 1
			last = free
			var busy: Array = [0, 1, 2].filter(func(l: int) -> bool: return l != free)
			if i < 3 or rng.randf() < 0.3:
				busy = [busy[rng.randi() % 2]]
			var nodes: Array = []
			for l: int in busy:
				nodes.append(figure(rival(2 + rng.randi() % 9), Vector2(x, lane_y(l)), 1.6))
				nodes[-1].flip_h = true
			rows.append({"x": x, "lanes": busy, "nodes": nodes, "done": false})
			x += 235.0 + i * 5.0

	func pace() -> float:
		return 235.0 + passed * 13.0

	func play(d: float) -> void:
		hurt = maxf(0.0, hurt - d)
		me.position.y = move_toward(me.position.y, lane_y(lane), 620.0 * d)
		me.frame = 7 if hurt > 0.25 else 1 + int(_t * 12) % 4
		me.modulate.a = 1.0 if hurt <= 0.0 or int(_t * 16) % 2 else 0.5
		for r: Dictionary in rows:
			r["x"] -= pace() * d
			for n: Sprite2D in r["nodes"]:
				n.position.x = r["x"]
				n.frame = 1 + int(_t * 9) % 4
			if r["done"]:
				continue
			if absf(r["x"] - me.position.x) < 20.0:
				for l: int in r["lanes"]:
					if absf(lane_y(l) - me.position.y) < 30.0:
						r["done"] = true
						hits += 1
						passed += 1
						hurt = 0.7
						say("Preso!", 0)
						break
			elif r["x"] < me.position.x - 20.0:
				r["done"] = true
				passed += 1
				Snd.play("dribble", 0.9 + passed * 0.03)
		if passed >= ROWS and rows[-1]["x"] < -40.0:
			points = maxi(0, 6 - hits * 2) if hits < 3 else (1 if hits == 3 else 0)
			say("Perfetto!" if hits == 0 else "Finito!", 2 if hits == 0 else 1)
			finish()

	func tap(at: Vector2) -> void:
		var up := at.y < lane_y(lane) - 10.0 if lane == 1 else lane == 2
		if lane == 0 and at.y < lane_y(0) or lane == 2 and at.y > lane_y(2):
			return
		lane = clampi(lane + (-1 if up else 1), 0, 2)
		Snd.play("swoosh", 1.3)

	func _draw() -> void:
		var top := lane_y(0) - size.y * 0.13
		grass(Rect2(0, top, size.x, size.y - top), _t * 90.0 if running else 0.0)
		for i in range(4):
			var y := top + i * size.y * 0.23
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.55), 2)
		shade(me.position, 17)
		for r: Dictionary in rows:
			for n: Sprite2D in r["nodes"]:
				shade(n.position, 16)

	func _draw_top() -> void:
		ball(me.position + Vector2(26 + sin(_t * 9) * 4, -4), 18, _t * 18)


# ---------------------------------------------------------------- passaggi

## Quattro compagni, uno solo smarcato: bisogna vederlo prima che scada il tempo.
class Passing extends Drill:
	const TURNS := 6
	var me: Sprite2D
	var mates: Array[Sprite2D] = []
	var marks: Array[Sprite2D] = []
	var free := 0
	var left := 1.0
	var target := -1
	var fly := 0.0
	var ok := false

	func rules() -> String:
		return "Tocca il compagno smarcato prima che finisca il tempo!"

	func spot(i: int) -> Vector2:
		return Vector2(size.x * (0.14 + 0.24 * i), 172.0 + (22.0 if i in [1, 2] else 48.0) - 30.0)

	func build() -> void:
		me = figure(who, Vector2(size.x / 2, size.y - 22), 2.0, 2)
		var ids: Array = Game.order.filter(func(id: String) -> bool: return id != who and DB.people[id]["role"] != "GK")
		for i in 4:
			mates.append(figure(ids[-1 - i], spot(i), 1.7, 1))
		for i in 4:
			marks.append(figure(rival(3 + i * 2), Vector2(-100, 0), 1.7, 1))

	func limit() -> float:
		return 2.5 - turn * 0.24

	func next() -> void:
		var old := free
		while free == old:
			free = rng.randi() % 4
		target = -1
		fly = 0.0
		left = 1.0
		for i in 4:
			mates[i].position = spot(i)
			var at := spot(i)
			# l'avversario copre la linea; accanto a chi e' libero dalla terza prova c'e' un finto marcatore
			if i == free:
				at = at + Vector2(-44 if i > 1 else 44, -14) if turn >= 2 else Vector2(-100, 0)
			else:
				at = at.lerp(me.position, 0.23) + Vector2(rng.randf_range(-5, 5), 0)
			marks[i].position = at
		running = true

	func play(d: float) -> void:
		for i in 4:
			mates[i].frame = 8 + 1 + int(_t * 7 + i) % 4
			marks[i].frame = 8 + 1 + int(_t * 7 + i * 2) % 4
		if target >= 0:
			fly += d / 0.3
			if fly >= 1.0:
				_judge()
			return
		left -= d / limit()
		if left <= 0.0:
			_judge()

	func tap(at: Vector2) -> void:
		if target >= 0:
			return
		var best := 82.0
		for i in 4:
			var dd := at.distance_to(mates[i].position - Vector2(0, 30))
			if dd < best:
				best = dd
				target = i
		if target >= 0:
			me.frame = 16 + 5
			Snd.play("pass")

	func _judge() -> void:
		turn += 1
		ok = target == free
		if ok:
			points += 1
			say("Che visione!" if left > 0.55 else "Bel passaggio!", 2 if left > 0.55 else 1)
		else:
			say("Troppo tardi!" if target < 0 else "Intercettato!", 0)
		if await wait(0.6):
			me.frame = 16
			if turn < TURNS:
				next()
			else:
				finish()

	func _draw() -> void:
		grass(Rect2(0, 84, size.x, size.y - 84))
		draw_line(Vector2(0, 84), Vector2(size.x, 84), Color(1, 1, 1, 0.6), 3)
		if mouse_filter == Control.MOUSE_FILTER_STOP:
			time_bar(left)
		for s: Sprite2D in mates + marks + [me]:
			shade(s.position, 17)
		if not running and turn > 0 and not ok:
			draw_arc(mates[free].position - Vector2(0, 28), 40, 0, TAU, 32, UI.GREEN, 4)

	func _draw_top() -> void:
		var a := me.position + Vector2(20, -6)
		ball(a if target < 0 else a.lerp(mates[target].position if ok or fly < 1.0 else marks[target].position, minf(1, fly)), 20, fly * 14)


# ---------------------------------------------------------------- muro

## L'attaccante punta una corsia e puo' fintare: tuffarsi presto e' rischioso, tardi e' inutile.
class Wall extends Drill:
	const TURNS := 6
	var me: Sprite2D
	var foe: Sprite2D
	var lane := 1
	var plan: Array = []          # [momento, corsia]
	var way := 0.0
	var pick := -1

	func rules() -> String:
		return "Tocca la corsia dove passa l'attaccante. Hai un solo intervento: attento alle finte!"

	func lane_x(i: int) -> float:
		return size.x / 2 + (i - 1) * minf(170.0, size.x * 0.25)

	func top() -> float: return 104.0
	func low() -> float: return size.y - 74.0

	func build() -> void:
		me = figure(who, Vector2(lane_x(1), size.y - 18), 2.0, 2)
		foe = figure(rival(10), Vector2(lane_x(1), top()), 1.3, 1)

	func length() -> float:
		return 1.75 - turn * 0.12

	func next() -> void:
		lane = 1
		way = 0.0
		pick = -1
		plan = []
		var a: int = [0, 2][rng.randi() % 2]
		plan.append([rng.randf_range(0.18, 0.3), a])
		if turn >= 1 and rng.randf() < 0.62:            # finta: cambia ancora, ma mai all'ultimo istante
			plan.append([rng.randf_range(0.5, 0.62), 1 if rng.randf() < 0.4 else 2 - a])
		me.position.x = lane_x(1)
		me.rotation = 0
		foe.position = Vector2(lane_x(1), top())
		running = true

	func play(d: float) -> void:
		way += d / length()
		while not plan.is_empty() and way >= plan[0][0]:
			lane = plan.pop_front()[1]
		foe.position.x = move_toward(foe.position.x, lane_x(lane), 760.0 * d)
		foe.position.y = lerpf(top(), low(), way)
		foe.scale = Vector2.ONE * (foe.scale.x / absf(foe.scale.x)) * _k(way)
		foe.frame = 8 + 1 + int(_t * 11) % 4
		if pick >= 0:
			me.position.x = move_toward(me.position.x, lane_x(pick), 900.0 * d)
			me.rotation = move_toward(me.rotation, (pick - 1) * 0.5, 4.0 * d)
		if way >= 1.0:
			_judge()

	func _k(w: float) -> float:
		var unit := 48.0 * 8.0 / foe.texture.get_width() if foe.texture.get_width() > 400 else 1.0
		return unit * lerpf(1.3, 2.0, w)

	func tap(at: Vector2) -> void:
		if pick >= 0:
			return
		pick = 0
		for i in 3:
			if absf(at.x - lane_x(i)) < absf(at.x - lane_x(pick)):
				pick = i
		Snd.play("swoosh")

	func _judge() -> void:
		turn += 1
		if pick == lane:
			points += 1
			Snd.play("tackle")
			say("Fermato!", 1)
			foe.frame = 8 + 6
		else:
			say("Passato!" if pick < 0 else "Era una finta!", 0)
		if await wait(0.65):
			if turn < TURNS:
				next()
			else:
				finish()

	func _draw() -> void:
		grass(Rect2(0, 84, size.x, size.y - 84))
		draw_line(Vector2(0, 84), Vector2(size.x, 84), Color(1, 1, 1, 0.6), 3)
		for i in 3:
			var w := minf(170.0, size.x * 0.25) - 12.0
			draw_rect(Rect2(lane_x(i) - w / 2, 90, w, size.y - 96), Color(UI.GOLD, 0.35) if i == pick else Color(1, 1, 1, 0.08))
		shade(foe.position, 17)
		shade(me.position, 20)

	func _draw_top() -> void:
		if running or pick != lane:
			ball(foe.position + Vector2(12, 0), lerpf(13, 20, way), _t * 16)


# ---------------------------------------------------------------- corsa

## Si tiene premuto per accelerare: il passo giusto e' la fascia verde, che si sposta.
class Run extends Drill:
	const TIME := 11.0
	var me: Sprite2D
	var foe: Sprite2D             # chi corre contro di noi, nelle scene della storia
	var hold := false
	var v := 0.3
	var speed := 0.0
	var inside := 0.0
	var time := 0.0
	var phase := 0.0

	func rules() -> String:
		return "Tieni premuto per accelerare, lascia per rallentare. Resta nella fascia verde!"

	func build() -> void:
		phase = rng.randf() * TAU
		if not foes.is_empty():
			foe = figure(foes[0], Vector2(size.x * 0.42, size.y - 112), 2.1)
		me = figure(who, Vector2(size.x * 0.42, size.y - 78), 2.4)

	func next() -> void:
		running = true

	func band() -> float:
		return 0.5 + 0.2 * sin(time * 0.9 + phase) + 0.13 * sin(time * 1.9 + phase * 2.0)

	func half() -> float:
		return 0.15 - 0.045 * time / TIME

	func ok() -> bool:
		return absf(v - band()) <= half()

	func play(d: float) -> void:
		time += d
		speed += (1.9 if hold else -1.7) * d
		speed = clampf(speed, -0.75, 0.75)
		v += speed * d
		if v <= 0.0 or v >= 1.0:
			v = clampf(v, 0.0, 1.0)
			speed = 0.0
		if ok():
			inside += d
		me.frame = 1 + int(_t * (6 + v * 12)) % 4
		if foe:                       # e' davanti finche' restiamo poco nella fascia verde
			foe.frame = 1 + int(_t * 13) % 4
			foe.position.x = lerpf(foe.position.x, me.position.x + clampf((time * 0.6 - inside) * 75.0, -210.0, 210.0), minf(1.0, d * 3.0))
		if time >= TIME:
			points = clampi(roundi((inside / TIME - 0.12) * 7.6), 0, 6)
			say("Che passo!" if points >= 5 else "Traguardo!", 2 if points >= 5 else 1)
			finish()

	func tap(_at: Vector2) -> void:
		hold = true

	func release() -> void:
		hold = false

	func _draw() -> void:
		var y := size.y - 150.0
		var sky := DB.tex("bg/" + sky)
		var w := float(sky.get_width())
		draw_texture_rect_region(sky, Rect2(0, 0, size.x, y), Rect2(0, 0, w, w * y / size.x))
		draw_rect(Rect2(0, y, size.x, 40), Color("3f9fc8"))
		for i in 9:
			var x := fposmod(i * 97.0 - _t * 60.0, size.x + 80.0) - 40.0
			draw_line(Vector2(x, y + 12 + i % 3 * 9), Vector2(x + 26, y + 12 + i % 3 * 9), Color(1, 1, 1, 0.6), 2)
		draw_rect(Rect2(0, y + 40, size.x, size.y - y - 40), Color("e6c98c"))
		draw_rect(Rect2(0, y + 38, size.x, 5), Color(1, 1, 1, 0.8))
		for i in 14:
			var x := fposmod(i * 71.0 - _t * (120.0 + v * 260.0), size.x + 40.0) - 20.0
			draw_circle(Vector2(x, size.y - 82 + (i * 37) % 66), 3, Color("c9a768"))
		if foe:
			shade(foe.position, 21)
		shade(me.position, 24)

	func _draw_top() -> void:
		var r := Rect2(size.x - 92, 76, 34, size.y - 116)
		_top.draw_rect(r.grow(4), UI.CREAM)
		_top.draw_rect(r, UI.NAVY)
		var at := func(k: float) -> float: return r.end.y - k * r.size.y
		_top.draw_rect(Rect2(r.position.x, at.call(band() + half()), r.size.x, half() * 2 * r.size.y), UI.GREEN if ok() else UI.GREEN.darkened(0.35))
		_top.draw_rect(Rect2(r.position.x - 9, at.call(v) - 4, r.size.x + 18, 8), Color.WHITE)
		_top.draw_rect(Rect2(r.position.x - 9, at.call(v) - 4, r.size.x + 18, 8), UI.NAVY, false, 2)
		var b := Rect2(size.x / 2 - 120, 52, 240, 9)
		_top.draw_rect(b.grow(2), UI.CREAM)
		_top.draw_rect(b, UI.NAVY)
		_top.draw_rect(Rect2(b.position, Vector2(b.size.x * minf(1, time / TIME), b.size.y)), UI.GOLD)


# ---------------------------------------------------------------- parate

## Sei tiri: bisogna toccare il punto dove arriva il pallone prima che ci arrivi.
class Saves extends Drill:
	const TURNS := 6
	const REACH := 58.0
	var goal := Rect2()
	var me: Sprite2D
	var foe: Sprite2D
	var to := Vector2.ZERO
	var bend := 0.0
	var k := -1.0                # sotto zero: rincorsa
	var dive := Vector2.INF

	func rules() -> String:
		return "Segui il pallone e tocca dove arriverà. Un solo tuffo per tiro!"

	func build() -> void:
		goal = Rect2(size.x / 2 - 220, 96, 440, size.y - 116)
		foe = figure(rival(10), Vector2(size.x / 2, 86), 0.9, 1)
		me = figure(who, _home(), 2.5, 2)

	func _home() -> Vector2:
		return Vector2(size.x / 2, goal.end.y)

	func length() -> float:
		return 1.2 - turn * 0.09

	func next() -> void:
		k = -0.5
		dive = Vector2.INF
		me.position = _home()
		me.rotation = 0
		foe.position.x = size.x / 2 + rng.randf_range(-90, 90)
		var side: float = [-1.0, 1.0][rng.randi() % 2]
		to = Vector2(size.x / 2 + side * rng.randf_range(50, 185), rng.randf_range(goal.position.y + 34, goal.end.y - 34))
		bend = 0.0 if turn < 2 else rng.randf_range(-70, 70)
		running = true

	func at(q: float) -> Vector2:
		return foe.position.lerp(to, q) + Vector2(sin(q * PI) * bend, 0)

	func play(d: float) -> void:
		var before := k
		k += d / length()
		foe.frame = 8 + (5 if k > 0.0 and k < 0.3 else 1 + int(_t * 9) % 4 if k < 0.0 else 0)
		if before < 0.0 and k >= 0.0:
			Snd.play("kick")
		if dive != Vector2.INF:
			var lean := clampf((dive.x - size.x / 2) / 150.0, -1.0, 1.0)
			var feet := dive + Vector2(0, 62).rotated(lean)      # la testa e le mani vanno sul punto toccato
			me.position = me.position.move_toward(feet, 900 * d)
			me.rotation = move_toward(me.rotation, lean, 5.0 * d)
		if k >= 1.0:
			_judge()

	func tap(p: Vector2) -> void:
		if dive == Vector2.INF and k >= 0.0:
			dive = p
			Snd.play("swoosh")

	func _judge() -> void:
		turn += 1
		if dive != Vector2.INF and dive.distance_to(to) <= REACH:
			points += 1
			Snd.play("save")
			say("PRESA SICURA!" if dive.distance_to(to) < 26.0 else "Parata!", 2 if dive.distance_to(to) < 26.0 else 1)
		else:
			say("Gol...", 0)
		if await wait(0.7):
			if turn < TURNS:
				next()
			else:
				finish()

	func _draw() -> void:
		grass(Rect2(0, 78, size.x, size.y - 78))
		var g := goal
		draw_polyline([Vector2(g.position.x, g.end.y), g.position, Vector2(g.end.x, g.position.y), g.end], Color("3a4468"), 13)
		draw_polyline([Vector2(g.position.x, g.end.y), g.position, Vector2(g.end.x, g.position.y), g.end], Color.WHITE, 8)
		shade(foe.position, 9)
		shade(Vector2(me.position.x, g.end.y), 26)

	func _draw_top() -> void:
		var q := clampf(k, 0, 1)
		if dive != Vector2.INF:
			_top.draw_arc(dive, REACH, 0, TAU, 40, Color(UI.GOLD, 0.8), 3)
		ball(at(q) if k >= 0.0 else foe.position + Vector2(8, 2), lerpf(9, 44, q * q), _t * 18)
