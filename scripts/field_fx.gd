class_name FieldFx
extends Node2D
## Piccoli segni sul campo: scia del pallone, erba, schizzi e neve sotto gli scarpini, impronte.
## Solo figura: legge la partita e non la cambia.

const MANY := 160              # oltre questo numero i piu' vecchi spariscono

var sim: MatchSim
var view := Rect2()            # parte di campo inquadrata: fuori non nasce niente
var air := Node2D.new()        # sopra i giocatori: la scia
var bits: Array = []           # pos, vel, h, vh, t, life, col, r
var prints: Array = []         # impronte sulla neve: pos, t
var trail: Array = []          # posizioni del pallone in volo
var _wait := {}                # quando ognuno alza il prossimo sbuffo
var _fly := false
var _t := 0.0


func _init(s: MatchSim) -> void:
	sim = s
	air.draw.connect(_draw_air)


func step(dt: float) -> void:
	_t += dt
	var flying := sim.phase == MatchSim.Phase.FLIGHT
	if flying != _fly:             # calcio e controllo
		_fly = flying
		burst(sim.ball, 7 if flying else 4)
	if flying:
		var at := sim.ball - Vector2(0, 5 + sim.ball_h)
		if trail.is_empty() or trail[-1].distance_to(at) > 5.0:
			trail.append(at)
	if trail.size() > (16 if flying else 0):
		trail.pop_front()
	for t in 2:
		for p: MatchSim.Player in sim.teams[t]:
			if not p.moving or not view.has_point(p.pos):
				continue
			var w: float = _wait.get(p, randf() * 0.3) - dt * (2.5 if p.dash > 0.0 else 1.0)
			if w <= 0.0:
				w = 0.3
				burst(p.pos, 3 if p.dash > 0.0 else 1, -p.face)
				if sim.weather == "neve":
					prints.append([p.pos + p.face.orthogonal() * (4.0 if randf() < 0.5 else -4.0), 0.0])
			_wait[p] = w
	for b: Dictionary in bits:
		b["t"] += dt
		b["pos"] += b["vel"] * dt
		b["h"] = maxf(0.0, b["h"] + b["vh"] * dt)
		b["vh"] -= 260.0 * dt
	bits = bits.filter(func(b: Dictionary) -> bool: return b["t"] < b["life"])
	for f: Array in prints:
		f[1] += dt
	prints = prints.filter(func(f: Array) -> bool: return f[1] < 7.0)
	bits = bits.slice(maxi(0, bits.size() - MANY))
	prints = prints.slice(maxi(0, prints.size() - MANY))
	queue_redraw()
	air.queue_redraw()


func burst(at: Vector2, n: int, dir := Vector2.ZERO) -> void:
	var cols: Array = {"pioggia": [Color("cfe8ff"), Color("9cc8f0")], "neve": [Color.WHITE, Color("e4eeff")], "caldo": [Color("d8b878"), Color("c8a060")]}.get(sim.weather, [Color("7ed058"), Color("2c8a3c"), Color("a8e070")])
	for i in n:
		bits.append({"pos": at + Vector2(randf_range(-5, 5), randf_range(-1, 3)), "vel": dir * randf_range(12, 34) + Vector2(randf_range(-26, 26), randf_range(-9, 9)),
			"h": 1.0, "vh": randf_range(38, 78), "t": 0.0, "life": randf_range(0.35, 0.6), "col": cols.pick_random(), "r": randf_range(1.2, 2.2)})


func _draw() -> void:
	for f: Array in prints:
		draw_set_transform(f[0], 0, Vector2(1, 0.6))
		draw_circle(Vector2.ZERO, 2.6, Color(0.25, 0.35, 0.6, 0.28 * (1.0 - f[1] / 7.0)))
	draw_set_transform(Vector2.ZERO)
	for b: Dictionary in bits:
		draw_circle(b["pos"] - Vector2(0, b["h"]), b["r"], Color(b["col"], 1.0 - b["t"] / b["life"]))


func _draw_air() -> void:
	var n := trail.size()
	for i in range(1, n):
		var k := float(i) / n
		air.draw_line(trail[i - 1], trail[i], Color(1, 1, 1, 0.55 * k), 1.0 + 6.0 * k)
