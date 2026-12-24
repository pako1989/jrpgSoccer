class_name UI
## Tema e piccoli costruttori per l'interfaccia.

const NAVY := Color("16224f")
const NAVY2 := Color("23357a")
const ORANGE := Color("f07a20")
const CREAM := Color("fff6e0")
const GOLD := Color("ffd84a")
const GREEN := Color("5fd36a")
const RED := Color("f0503c")
const GREY := Color("8a93b8")

static var _theme: Theme


static func box(bg: Color, border := Color.TRANSPARENT, w := 0, radius := 5, pad := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(radius)
	s.corner_detail = 2
	s.anti_aliasing = false
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.5
	s.content_margin_bottom = pad * 0.5
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/Jersey10-Regular.ttf")
	t.default_font_size = 20
	var n := box(ORANGE, Color("ffd9a0"), 2)
	n.shadow_color = Color("00000066")
	n.shadow_size = 0
	n.border_width_bottom = 4
	n.border_color = Color("a8480c")
	var p: StyleBoxFlat = n.duplicate()
	p.bg_color = Color("ffb04a")
	p.border_width_bottom = 1
	p.content_margin_top = 7
	var d := box(Color("4a5272"), Color("323852"), 2)
	d.border_width_bottom = 4
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, n)
		t.set_stylebox("hover", c, n)
		t.set_stylebox("pressed", c, p)
		t.set_stylebox("hover_pressed", c, p)
		t.set_stylebox("disabled", c, d)
		t.set_stylebox("focus", c, StyleBoxEmpty.new())
		for k in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(k, c, Color.WHITE)
		t.set_color("font_pressed_color", c, NAVY)
		t.set_color("font_disabled_color", c, Color("a0a8c8"))
		t.set_constant("outline_size", c, 4)
		t.set_color("font_outline_color", c, Color("5a2408"))
	t.set_stylebox("panel", "PanelContainer", box(Color("16224ff2"), CREAM, 2, 6, 10))
	t.set_stylebox("panel", "Panel", box(Color("16224ff2"), CREAM, 2, 6, 10))
	t.set_color("font_color", "Label", CREAM)
	t.set_constant("line_spacing", "Label", -2)
	t.set_stylebox("background", "ProgressBar", box(Color("0c1230"), Color("0c1230"), 1, 2, 0))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, GOLD, 0, 2, 0))
	_theme = t
	return t


static func label(text: String, size := 20, col := CREAM, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color("1e1628"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, cb: Callable, min_size := Vector2(120, 40), col := Color.TRANSPARENT) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	if col.a > 0:
		tint(b, col)
	b.pressed.connect(func() -> void: Snd.play("click"))
	b.pressed.connect(cb)
	return b


static func tint(b: Button, col: Color) -> void:
	for k in ["normal", "hover", "pressed", "hover_pressed"]:
		var s: StyleBoxFlat = theme().get_stylebox(k, "Button").duplicate()
		s.bg_color = col if k in ["normal", "hover"] else col.lightened(0.35)
		s.border_color = col.darkened(0.45)
		b.add_theme_stylebox_override(k, s)
	b.add_theme_color_override("font_outline_color", col.darkened(0.6))


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func bg(tex: String, dim := 0.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = DB.tex(tex)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.modulate = Color.WHITE.lerp(Color("101840"), dim)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(t)
	return t


static func pic(tex: Texture2D, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = size
	t.size = size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Le illustrazioni vanno sfumate quando cambiano misura, la pixel art no.
	t.draw.connect(func() -> void:
		var hd := t.texture is AtlasTexture and (t.texture as AtlasTexture).region.size.x > 180.0
		var f := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if hd else CanvasItem.TEXTURE_FILTER_PARENT_NODE
		if t.texture_filter != f:
			t.texture_filter = f)
	return t


static func bar(v: float, m: float, col: Color, size := Vector2(100, 8)) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = m
	b.value = v
	b.custom_minimum_size = size
	b.add_theme_stylebox_override("fill", box(col, col, 0, 2, 0))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


static func hbox(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func margin(l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	return m


static func scroll() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = 8
	return s


## Margini laterali per fotocamere e angoli arrotondati, in unita' dell'interfaccia.
static func safe(c: Control) -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var win := Vector2(DisplayServer.window_get_size())
	var r := DisplayServer.get_display_safe_area()
	var k := c.get_viewport_rect().size.x / maxf(1.0, win.x)
	return Vector2(clampf(r.position.x * k, 0, 48), clampf((win.x - r.end.x) * k, 0, 48))
