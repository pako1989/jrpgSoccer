class_name Hearts
extends Control
## Fila di cuori: quanti sono pieni dice l'intesa con un compagno.

var full := 0
var side := 14.0


static func make(n: int, s: float) -> Hearts:
	var h := Hearts.new()
	h.full = n
	h.side = s
	h.custom_minimum_size = Vector2(Game.MAX_HEARTS * (s + 2), s)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func _draw() -> void:
	for i in Game.MAX_HEARTS:
		var c := Vector2(i * (side + 2) + side / 2, side / 2)
		_heart(c, side / 2, Color("0c1230"))
		_heart(c, side / 2 - 1.5, Color("ff5f8a") if i < full else Color("4a5480"))


func _heart(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(c + Vector2(16 * pow(sin(a), 3), -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))) * r / 17.0)
	draw_colored_polygon(pts, col)
