class_name FxBall
extends Node2D
## Pallone delle scene d'azione con la scia della tecnica.

var fx := ""
var col := Color.WHITE
var power := 0.0          # lunghezza della scia 0..1
var spin := 14.0
var _t := 0.0
var _spr: Sprite2D
var _trail: ColorRect
var _mat := ShaderMaterial.new()
## Lunghezza e larghezza della scia per ogni effetto.
const TRAIL := {"bolt": [230, 74], "ice": [240, 84], "fang": [230, 90], "nova": [300, 118], "wave": [190, 70], "ghost": [170, 64],
	"rock": [200, 84], "wind": [240, 76], "dark": [300, 120], "comet": [330, 112], "": [120, 46], "none": [120, 46]}


func _ready() -> void:
	_trail = ColorRect.new()
	_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = load("res://assets/trail.gdshader")
	_trail.material = _mat
	_trail.show_behind_parent = true
	add_child(_trail)
	_spr = Sprite2D.new()
	_spr.texture = DB.art("ui_hd/ball40")
	_spr.hframes = 8
	_spr.scale = Vector2.ONE * 40.0 / _spr.texture.get_height()
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_spr)


func _process(d: float) -> void:
	_t += d
	_spr.frame = int(_t * spin * 1.6) % 8
	queue_redraw()
	_trail.visible = power > 0.01
	if _trail.visible:
		var dim: Array = TRAIL.get(fx, TRAIL["comet"])
		var l: float = dim[0] * power + 40.0
		var w: float = dim[1]
		_trail.size = Vector2(l, w)
		_trail.position = Vector2(26 - l, -w / 2)
		_mat.set_shader_parameter("clock", _t)
		_mat.set_shader_parameter("col", Color.WHITE if fx in ["", "none"] else col)
		_mat.set_shader_parameter("edge", Color("d8e4ff") if fx in ["", "none"] else (Color("e8402e") if fx in ["comet", "nova"] else col.darkened(0.45)))


func _draw() -> void:
	if power <= 0.01:
		return
	var p := power
	var st := floorf(_t * 24.0)
	var j := sin(st * 2.7) * 7.0
	var hot := col.lightened(0.55)
	match fx:
		"", "none":
			pass
		"bolt":
			for k in 3:
				var pts := PackedVector2Array()
				for i in 9:
					pts.append(Vector2(-i * 26 * p, sin(st * (1.3 + k) + i * 2.1 + k * 2) * (10 + i * 3)))
				draw_polyline(pts, col if k else hot, 4 if k else 5)
			draw_circle(Vector2.ZERO, 27 + absf(j) * 0.4, Color(hot, 0.5))
		"ice":
			for i in 9:
				var c := Vector2(-20 - i * 20 * p, sin(i * 2.4 + st * 0.4) * (14 + i * 2))
				var s := 12.0 - i * 0.8
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 1.6, 0), c + Vector2(0, -s * 0.6), c + Vector2(s, 0), c + Vector2(0, s * 0.6)]), hot if i % 2 else col)
			draw_circle(Vector2.ZERO, 26, Color(hot, 0.45))
		"fang":
			for s in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(46, 4 * s), Vector2(6, 40 * s), Vector2(-150 * p, (52 + j) * s), Vector2(-10, 20 * s)]), Color(col, 0.85))
				draw_colored_polygon(PackedVector2Array([Vector2(36, 5 * s), Vector2(6, 30 * s), Vector2(-90 * p, 36 * s), Vector2(-6, 18 * s)]), hot)
		"nova":
			for i in 14:
				var a := i * TAU / 14 + _t * 2.5
				var l := (120.0 if i % 2 else 78.0) * p + j
				draw_colored_polygon(PackedVector2Array([Vector2.from_angle(a - 0.13) * 20, Vector2.from_angle(a) * maxf(24.0, l), Vector2.from_angle(a + 0.13) * 20]), Color(col, 0.8) if i % 2 else hot)
			draw_circle(Vector2.ZERO, 34, Color(1, 1, 0.9, 0.65))
		"wave":
			for k in 4:
				var pts := PackedVector2Array()
				for i in 14:
					pts.append(Vector2(20 - i * 15 * p, sin(i * 0.8 - _t * 18 + k * 0.7) * (10 + i * 1.6) + (k - 1.5) * 9))
				draw_polyline(pts, [col, hot, Color.WHITE, col.darkened(0.2)][k], 6)
		"ghost":
			for i in range(1, 6):
				draw_circle(Vector2(-i * 26 * p, sin(st * 0.5 + i) * 6), 20 - i * 2, Color(col, 0.55 - i * 0.09))
		"rock":
			for i in 12:
				var c := Vector2(-10 - i * 13 * p, sin(i * 3.1 + st * 0.6) * (16 + i))
				var s := 11.0 - i * 0.5
				draw_rect(Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), col if i % 2 else col.darkened(0.3))
		"wind":
			for k in 3:
				draw_arc(Vector2(-30 - k * 40 * p, 0), 24 + k * 8, -1.3 + _t * 9, 1.8 + _t * 9, 12, hot if k % 2 else col, 5)
		"dark":
			for i in 7:
				draw_circle(Vector2.ZERO, 28, Color(0.08, 0, 0.12, 0.8))
			draw_arc(Vector2.ZERO, 30 + absf(j) * 0.5, 0, TAU, 20, col, 4)
		_:   # comet
			for i in 6:
				var c := Vector2(-60 - fmod(st * 23 + i * 47, 200) * p, sin(i * 2.2 + st) * 26)
				draw_circle(c, 3.2, hot)
