class_name Versus
extends Control
## Presentazione della partita: i due capitani uno contro l'altro. Un tocco la salta.

signal done
static var skip := false       # per gli screenshot

var ours: Dictionary = {}      # {name, col, trim, who, line}
var theirs: Dictionary = {}
var note := ""
var _t := 0.0
var _over := false
var _pics: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	UI.full(self)
	for i in 2:
		var d: Dictionary = [ours, theirs][i]
		var f := UI.pic(DB.portrait(d["who"], "determined"), Vector2.ONE * 100)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.flip_h = i == 1
		add_child(f)
		_pics.append(f)
		_side(d["name"], 34, Color.WHITE, 8, i, -84)
		_side(d["line"], 20, UI.CREAM, 6, i, -42)
	var n := UI.label(note, 21, UI.GOLD, 7)
	n.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	n.grow_horizontal = Control.GROW_DIRECTION_BOTH
	n.offset_top = 10
	add_child(n)
	var vs := UI.label("VS", 96, UI.GOLD, 20)
	vs.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vs.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vs.grow_vertical = Control.GROW_DIRECTION_BOTH
	vs.name = "VS"
	add_child(vs)
	vs.resized.connect(func() -> void: vs.pivot_offset = vs.size / 2)
	vs.scale = Vector2.ZERO
	var t := vs.create_tween()
	t.tween_interval(0.45)
	t.tween_callback(Snd.play.bind("power_kick"))
	t.tween_property(vs, "scale", Vector2.ONE, 0.25).from(Vector2.ONE * 3.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Snd.play("swoosh")


## Le scritte stanno in basso, ognuna dalla sua parte; i nomi lunghi si stringono.
func _side(text: String, font: int, col: Color, line: int, i: int, y: float) -> void:
	var l := UI.label(text, font, col, line)
	while font > 16 and l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font).x > 292.0:
		font -= 1
		l.add_theme_font_size_override("font_size", font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	l.anchor_left = 0.0 if i == 0 else 0.5
	l.anchor_right = 0.5 if i == 0 else 1.0
	l.anchor_top = 1.0
	l.anchor_bottom = 1.0
	l.offset_left = 14
	l.offset_right = -14
	l.offset_top = y
	add_child(l)


func _process(d: float) -> void:
	_t += d
	var k := ease(clampf(_t / 0.35, 0.0, 1.0), 0.3)
	var h := size.y * 1.08                             # il ritratto riempie l'altezza: in cima i capelli escono dallo schermo
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_pics[i].size = Vector2.ONE * h
		_pics[i].position = Vector2(size.x / 2 + side * (size.x * 0.29 + (1.0 - k) * size.x * 0.6 - _t * 5.0) - h / 2, -6)
	queue_redraw()
	if _t > 3.0:
		finish()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and _t > 0.3:
		finish()


func finish() -> void:
	if not _over:
		_over = true
		done.emit()
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0c1230"))
	var k := ease(clampf(_t / 0.35, 0.0, 1.0), 0.3)
	var lean := size.y * 0.22
	for i in 2:
		var d: Dictionary = [ours, theirs][i]
		var c: Color = d["col"]
		c = c.lerp(Color("16224f"), 0.35)
		var off := (1.0 - k) * size.x * 0.6 * (-1.0 if i == 0 else 1.0)
		var mid := size.x / 2
		var out := -20.0 if i == 0 else size.x + 20.0
		var pts := PackedVector2Array([Vector2(out + off, 0), Vector2(mid + lean / 2 + off, 0), Vector2(mid - lean / 2 + off, size.y), Vector2(out + off, size.y)])
		draw_colored_polygon(pts, c)
		for j in 14:                                  # linee di velocita'
			var y := fposmod(j * 0.618, 1.0) * size.y
			var x := fposmod(j * 0.37 + _t * (0.5 + j % 3 * 0.2) * (1.0 if i == 0 else -1.0), 1.0) * mid + (0.0 if i == 0 else mid)
			var lim := mid + lean / 2 - lean * y / size.y
			var a := maxf(0.0, x - 60.0) if i == 0 else maxf(lim, x - 60.0)
			var b := minf(lim, x + 60.0) if i == 0 else x + 60.0
			if b > a:
				draw_line(Vector2(a + off, y), Vector2(b + off, y), Color(c.lightened(0.35), 0.5), 2.0)
		var g := PackedVector2Array([Vector2(out + off, size.y - 88), Vector2(mid - lean * 0.22 + off, size.y - 88), Vector2(mid - lean / 2 + off, size.y), Vector2(out + off, size.y)])
		draw_colored_polygon(g, Color(d["trim"]).lerp(c, 0.55))
	draw_line(Vector2(size.x / 2 + lean / 2, 0), Vector2(size.x / 2 - lean / 2, size.y), Color.WHITE, 6.0 * k, true)
