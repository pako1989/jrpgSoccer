class_name Weather
extends Control
## Meteo della partita: quale tocca, il disegno sopra il campo e il simbolo accanto alla pausa.

var kind := "sereno"
var sim: MatchSim
var badge := false             # solo il simbolo
var _t := 0.0
var _drops: Array = []         # x, y, passo
var _puff: Texture2D


## Nella storia lo decide il capitolo. Altrove e' a sorte, ma uscire e rientrare non lo cambia.
static func pick(team: String, ch := {}) -> String:
	if not ch.is_empty():
		return ch.get("weather", "sereno")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("meteo %s %d %d" % [team, Game.wins, Game.losses])
	var bag: Array = []
	for k: String in DB.weather:
		for i in int(DB.weather[k]["w"]):
			bag.append(k)
	return bag[rng.randi() % bag.size()]


static func make(s: MatchSim, small := false) -> Weather:
	var w := Weather.new()
	w.kind = s.weather
	w.sim = s
	w.badge = small
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return w


func _ready() -> void:
	if badge:
		return
	for i in {"pioggia": 90, "neve": 70, "vento": 16, "nebbia": 7}.get(kind, 0):
		_drops.append(Vector3(randf(), randf(), randf_range(0.7, 1.3)))
	if kind in ["nebbia", "caldo"]:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_puff = t


func _process(d: float) -> void:
	_t += d
	if badge or not _drops.is_empty():
		queue_redraw()


## Verso del vento sullo schermo.
func _blow() -> float:
	return 1.0 if sim.upwind() == 0 else -1.0


func _draw() -> void:
	if badge:
		_icon()
		return
	match kind:
		"pioggia":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.16, 0.34, 0.2))
			for p: Vector3 in _drops:
				var at := Vector2(fposmod(p.x - _t * 0.12 * p.z, 1.0) * size.x, fposmod(p.y + _t * 1.7 * p.z, 1.0) * (size.y + 30) - 15)
				draw_line(at, at + Vector2(-3, 15) * p.z, Color(0.82, 0.9, 1, 0.5), 1.2)
		"neve":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.92, 0.96, 1, 0.34))
			for p: Vector3 in _drops:
				var at := Vector2(fposmod(p.x + sin(_t * p.z + p.y * 9.0) * 0.02, 1.0) * size.x, fposmod(p.y + _t * 0.16 * p.z, 1.0) * (size.y + 10) - 5)
				draw_circle(at, 2.1 * p.z, Color(1, 1, 1, 0.85))
		"vento":
			for p: Vector3 in _drops:
				var x := fposmod(p.x + _t * 0.75 * p.z * _blow(), 1.3) * size.x - size.x * 0.15
				var pts := PackedVector2Array()
				for i in 9:
					pts.append(Vector2(x - _blow() * i * 11, p.y * size.y + sin(_t * 3.0 + i * 0.6 + p.x * 9.0) * 4.0))
				draw_polyline(pts, Color(1, 1, 1, 0.3), 1.6, true)
		"nebbia":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.86, 0.9, 0.95, 0.2))
			for p: Vector3 in _drops:
				var s := Vector2(size.x * 0.75, size.y * 0.6) * p.z
				var at := Vector2(fposmod(p.x + _t * 0.02 * p.z, 1.6) * size.x - size.x * 0.3, p.y * size.y)
				draw_texture_rect(_puff, Rect2(at - s / 2, s), false, Color(0.92, 0.95, 1, 0.36))
		"caldo":
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.62, 0.2, 0.1))
			draw_texture_rect(_puff, Rect2(size.x * 0.45, -size.y * 0.9, size.x * 0.9, size.y * 1.6), false, Color(1, 0.9, 0.55, 0.4))


## Un simbolo di 34 unita' di lato.
func _icon() -> void:
	draw_style_box(UI.box(Color("101840e0"), UI.CREAM, 2, 4, 0), Rect2(0, 0, 34, 34))
	var c := Vector2(17, 17)
	match kind:
		"pioggia", "neve":
			for x: Array in [[-6, 2, 5], [1, -1, 7], [7, 2, 5]]:
				draw_circle(c + Vector2(x[0], x[1] - 5), x[2], Color("c8d4ec"))
			for i in 3:
				var at := c + Vector2(-7 + i * 7, 5)
				if kind == "neve":
					draw_circle(at + Vector2(0, 3), 2, Color.WHITE)
				else:
					draw_line(at, at + Vector2(-2, 6), Color("7ac0ff"), 2)
		"vento":
			var b := _blow()
			draw_line(c - Vector2(b * 10, 0), c + Vector2(b * 5, 0), Color.WHITE, 4)
			draw_colored_polygon(PackedVector2Array([c + Vector2(b * 12, 0), c + Vector2(b * 2, -8), c + Vector2(b * 2, 8)]), Color.WHITE)
		"nebbia":
			for i in 4:
				draw_line(Vector2(7 + i % 2 * 3, 9 + i * 5), Vector2(24 + i % 2 * 3, 9 + i * 5), Color("dfe6f2"), 2.5)
		"caldo":
			draw_circle(c, 6, UI.GOLD)
			for i in 8:
				var a := TAU * i / 8.0
				draw_line(c + Vector2.from_angle(a) * 9, c + Vector2.from_angle(a) * 13, UI.GOLD, 2)
