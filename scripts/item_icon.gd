class_name ItemIcon
extends Control
## Disegno di un oggetto: scarpino, parastinchi, guanto o portafortuna, nel colore dell'oggetto.

var item := ""


static func make(id: String, side: float) -> ItemIcon:
	var i := ItemIcon.new()
	i.item = id
	i.custom_minimum_size = Vector2(side, side)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func _draw() -> void:
	if item == "":
		return
	var d: Dictionary = DB.items[item]
	var c := Color(d["color"])
	var k := minf(size.x, size.y) / 48.0
	draw_set_transform((size - Vector2(48, 48) * k) / 2, 0, Vector2(k, k))
	match d["slot"]:
		"scarpe":
			_shape([4, 30, 6, 15, 17, 13, 21, 20, 35, 25, 43, 29, 44, 36, 4, 36], c)
			_shape([3, 35, 45, 35, 44, 39, 4, 39], Color.WHITE)
			for x in [8, 17, 30, 39]:
				_shape([x, 39, x + 4, 39, x + 3, 43, x + 1, 43], Color("3a4468"))
			for x in [20, 25, 30]:
				draw_line(Vector2(x, 21 + (x - 20) * 0.35), Vector2(x - 3, 26 + (x - 20) * 0.35), Color.WHITE, 2)
			_shape([9, 32, 14, 22, 18, 22, 13, 32], c.lightened(0.55))
		"difesa":
			if d.has("role"):
				_shape([12, 44, 11, 26, 5, 20, 8, 16, 13, 20, 13, 8, 17, 7, 19, 17, 20, 5, 25, 5, 26, 17, 29, 6, 33, 7, 32, 19, 36, 11, 40, 13, 36, 30, 34, 44], c)
				_shape([12, 37, 35, 37, 34, 44, 12, 44], c.darkened(0.4))
				draw_circle(Vector2(23, 28), 6, c.lightened(0.5))
			else:
				_shape([8, 6, 21, 4, 23, 28, 17, 44, 11, 42, 7, 26], c)
				_shape([27, 4, 40, 6, 41, 26, 37, 42, 31, 44, 25, 28], c)
				for x in [9, 27]:
					_shape([x, 18, x + 12, 18, x + 12, 23, x, 23], c.lightened(0.5))
		_:
			draw_arc(Vector2(24, 16), 12, PI, TAU, 16, Color("1e1628"), 6)
			draw_arc(Vector2(24, 16), 12, PI, TAU, 16, Color("e8e0d0"), 3)
			var p: Array = []
			for i in 10:
				var v := Vector2(24, 28) + Vector2.from_angle(-PI / 2 + i * TAU / 10) * (17.0 if i % 2 == 0 else 9.5)
				p.append_array([v.x, v.y])
			_shape(p, c)
			draw_circle(Vector2(24, 28), 5, c.lightened(0.6))


func _shape(a: Array, c: Color) -> void:
	var p := PackedVector2Array()
	for i in range(0, a.size(), 2):
		p.append(Vector2(a[i], a[i + 1]))
	draw_colored_polygon(p, c)
	p.append(p[0])
	draw_polyline(p, Color("1e1628"), 2.2, true)
