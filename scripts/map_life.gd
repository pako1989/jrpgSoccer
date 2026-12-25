class_name MapLife
extends Node2D
## Quello che si muove da solo sulla mappa: ombre di nuvole, piccioni che scappano, gabbiani, foglie e lucciole.
## Solo figura: non blocca il passo e non tocca il salvataggio.

const SCARE := 62.0            # a che distanza i piccioni volano via
const BACK := 16.0             # secondi prima che tornino

class Bird:
	var home := Vector2.ZERO
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var up := 0.0              # quanto e' in alto
	var away := 0.0            # secondi prima di tornare
	var seed := 0.0
	var left := false
	var tone := Color.WHITE


var low := Node2D.new()        # sotto le persone: ombre e piccioni a terra
var high := Node2D.new()       # sopra tutto: uccelli in volo, foglie, lucciole
var birds: Array = []
var _map: MapScreen
var _size := Vector2.ZERO
var _t := 0.0
var _gull := -4.0              # quando passa il prossimo gabbiano: sotto zero si aspetta
var _gull_y := 0.0
var _gull_dir := 1.0
var _soft: GradientTexture2D
var _fountains: Array = []


static func outdoors(area: String) -> bool:
	return area in ["paese", "scuola", "porto", "isola"]


func _init(map: MapScreen, data: Dictionary) -> void:
	_map = map
	_size = Vector2(data["w"], data["h"])
	low.draw.connect(_draw_low)
	high.draw.connect(_draw_high)
	var g := Gradient.new()
	g.colors = [Color(0.02, 0.05, 0.2, 0.2), Color(0.02, 0.05, 0.2, 0.14), Color(0.02, 0.05, 0.2, 0.0)]
	g.offsets = [0.0, 0.55, 1.0]
	_soft = GradientTexture2D.new()
	_soft.gradient = g
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)
	for p: Array in data["props"]:
		if p[0] == "fontana":
			_fountains.append(Vector2(p[1], p[2]))


## Due stormi in punti liberi. Si chiama quando la zona e' pronta, con le persone al loro posto.
func settle(solids: Array[Rect2], water: Array) -> void:
	birds.clear()
	for f in 2:
		var c := Vector2.ZERO
		for i in 30:
			c = Vector2(randf_range(140, _size.x - 140), randf_range(140, _size.y - 120))
			var room := Rect2(c - Vector2(40, 26), Vector2(80, 52))
			if c.distance_to(_map.me.position) > 150.0 and not solids.any(func(r: Rect2) -> bool: return r.intersects(room)) \
					and not water.any(func(r: Array) -> bool: return Rect2(r[0], r[1], r[2], r[3]).intersects(room)):
				break
			c = Vector2.ZERO
		if c == Vector2.ZERO:
			continue
		for i in randi_range(3, 5):
			var b := Bird.new()
			b.home = c + Vector2(randf_range(-34, 34), randf_range(-20, 20))
			b.pos = b.home
			b.seed = randf() * 10.0
			b.left = randf() < 0.5
			b.tone = Color("9aa4b8").lerp(Color("e8e4e0"), randf() * 0.8)
			birds.append(b)


func _process(dt: float) -> void:
	_t += dt
	_gull += dt
	if _gull > 9.0:
		_gull = -randf_range(5.0, 12.0)
		_gull_y = randf_range(0.15, 0.8) * _size.y
		_gull_dir = 1.0 if randf() < 0.5 else -1.0
	var scared := false
	for b: Bird in birds:
		if b.away > 0.0:
			b.away -= dt
			b.pos += b.vel * dt
			b.up += 95.0 * dt
			if b.away <= 0.0:
				if b.home.distance_to(_map.me.position) < 170.0:
					b.away = 4.0
				else:
					b.pos = b.home
					b.up = 0.0
		elif b.pos.distance_to(_map.me.position) < SCARE:
			b.away = BACK + randf() * 4.0
			b.vel = (b.pos - _map.me.position).normalized().rotated(randf_range(-0.5, 0.5)) * randf_range(120.0, 170.0)
			b.left = b.vel.x < 0.0
			scared = true
	if scared:
		Snd.play("swoosh", 1.7)
	low.queue_redraw()
	high.queue_redraw()


func _draw_low() -> void:
	if _map.light() != "night":            # ombre di nuvole che attraversano la zona
		for i in 3:
			var w := 420.0 + i * 90.0
			var x := fmod(_t * (9.0 + i * 2.0) + i * 610.0, _size.x + w * 2.0) - w
			low.draw_texture_rect(_soft, Rect2(x, _size.y * (0.08 + 0.3 * i), w, w * 0.5), false)
	for b: Bird in birds:
		if b.away > 0.0:
			if b.up < 160.0:
				_shade(low, b.pos, 4.0, 0.22 * (1.0 - b.up / 160.0))
			continue
		_shade(low, b.pos, 7.0, 0.28)
		var s := -1.0 if b.left else 1.0
		var peck := maxf(0.0, sin(_t * 3.0 + b.seed * 4.0)) if sin(_t * 0.7 + b.seed) > 0.0 else 0.0
		var o := Vector2(0, -4)
		var h := o + Vector2(3.6 + peck * 1.6, -3.8 + peck * 5.0)
		for k: Array in [[1.0, Color("1e2436")], [0.0, b.tone]]:      # contorno e colore
			var g: float = k[0]
			low.draw_set_transform(b.pos, 0, Vector2(1.5 * s, 1.5))
			low.draw_colored_polygon(PackedVector2Array([o + Vector2(-8 - g, -1.6 - g), o + Vector2(-1, -3.4 - g), o + Vector2(-1, 1.8 + g), o + Vector2(-8 - g, 0.4 + g)]), k[1] if g > 0.0 else b.tone.darkened(0.3))
			low.draw_circle(o + Vector2(-1.2, 0), 3.2 + g, k[1])
			low.draw_circle(o + Vector2(1.2, -0.4), 3.0 + g, k[1])
			low.draw_circle(h, 2.2 + g, k[1] if g > 0.0 else b.tone.darkened(0.2))
		low.draw_line(h + Vector2(1.8, 0.3), h + Vector2(4.4, 0.9 + peck), Color("f0a040"), 1.5)
		low.draw_circle(h + Vector2(0.7, -0.4), 0.6, Color("1e2436"))
	low.draw_set_transform(Vector2.ZERO)


func _shade(c: CanvasItem, at: Vector2, r: float, a: float) -> void:
	c.draw_set_transform(at, 0, Vector2(1, 0.4))
	c.draw_circle(Vector2.ZERO, r, Color(0.02, 0.05, 0.15, a))
	c.draw_set_transform(Vector2.ZERO)


## Un uccello visto da sotto: corpo e due ali che battono.
func _wings(at: Vector2, s: float, beat: float, col: Color) -> void:
	var y := sin(beat) * 6.0 * s
	for k: float in [-1.0, 1.0]:
		high.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -1.5 * s), at + Vector2(5 * k * s, -2 * s - y * 0.6), at + Vector2(12 * k * s, -y), at + Vector2(4 * k * s, 2 * s - y * 0.3)]), col)
	high.draw_circle(at, 2.2 * s, col.darkened(0.12))


func _draw_high() -> void:
	var light := _map.light()
	for f: Vector2 in _fountains:
		for i in 14:
			var k := fmod(_t * 1.1 + i * 0.37, 1.0)
			var a := i * 2.4
			high.draw_circle(f + Vector2(cos(a) * 26.0 * k, -58.0 + sin(a) * 8.0 * k - sin(k * PI) * 16.0 + k * 26.0), 1.3, Color(0.85, 0.97, 1.0, 0.75 * (1.0 - k * 0.6)))
	for b: Bird in birds:
		if b.away > 0.0 and b.up < 420.0:
			_wings(b.pos - Vector2(0, b.up + 6.0), 0.65, _t * 26.0 + b.seed, b.tone)
	if light == "night":
		for i in 48:                       # lucciole
			var p := Vector2(fmod(i * 173.0, _size.x), fmod(i * 97.0 + i * i * 7.0 + 60.0, _size.y)) + Vector2(sin(_t * 0.5 + i) * 30.0, cos(_t * 0.7 + i * 1.7) * 18.0)
			var a := maxf(0.0, sin(_t * 1.6 + i * 2.1))
			high.draw_circle(p, 5.0, Color(1.8, 1.7, 0.3, a * 0.2))
			high.draw_circle(p, 1.6, Color(1.8, 1.7, 0.45, a))
		return
	if _gull > 0.0:
		var x := lerpf(-60.0, _size.x + 60.0, _gull / 9.0)
		for i in 2:
			var p := Vector2(x if _gull_dir > 0.0 else _size.x - x, _gull_y + i * 34.0 + sin(_t + i) * 8.0) - Vector2(i * 46.0 * _gull_dir, 0)
			_shade(high, p + Vector2(0, 90), 9.0, 0.16)
			_wings(p, 1.15, _t * 7.0 + i if fmod(_t + i, 3.0) < 1.6 else 0.3, Color.WHITE)
	for i in 12:                           # foglie e petali nel vento
		var x := fmod(_t * (16.0 + i % 4 * 5.0) + i * 131.0, _size.x + 40.0) - 20.0
		var y := fmod(i * 83.0 + _t * 9.0 + sin(_t * 1.3 + i) * 14.0, _size.y)
		high.draw_set_transform(Vector2(x, y), _t * 1.6 + i, Vector2(1, 0.45 + 0.4 * absf(sin(_t * 2.0 + i))))
		high.draw_circle(Vector2.ZERO, 2.3, Color("ffc4d4") if i % 3 else Color("b8d86a"))
	high.draw_set_transform(Vector2.ZERO)
