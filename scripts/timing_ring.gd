class_name TimingRing
extends ColorRect
## Il tocco a tempo su tiri e parate: un cerchio si stringe, chi tocca quando combacia rende di piu'.
## Chi non tocca non perde niente. Si toglie dalle Opzioni.

signal done(k: float)

const PERFECT := 0.07          # scarto in secondi: tiene conto del ritardo dello schermo
const GOOD := 0.17
const GAIN := {"perfect": 1.12, "good": 1.05, "none": 1.0}
const OFF := 1.04              # con il tempismo spento, una via di mezzo fissa
const WAIT := 0.35             # il tempo di alzare il dito dal menu
const R := 34.0                # raggio del bersaglio
const TEXT := {"perfect": "Perfetto!", "good": "Bene!", "early": "Troppo presto!", "late": "Troppo tardi!"}

var who := ""                  # chi tira o para
var keeper := false
var close := 0.8               # secondi che ci mette il cerchio

var _t := 0.0
var _hit := ""                 # giudizio, vuoto finche' non si tocca
var _after := 0.0
var _pop := 0.0
var _ring: Control
var _ball: Texture2D
var _word: Label


## Il giudizio per uno scarto in secondi: negativo = in anticipo.
static func grade(d: float) -> String:
	if absf(d) <= PERFECT:
		return "perfect"
	if absf(d) <= GOOD:
		return "good"
	return "early" if d < 0.0 else "late"


static func gain(g: String) -> float:
	return GAIN.get(g, GAIN["none"])


func _ready() -> void:
	UI.full(self)
	color = Color(0.03, 0.05, 0.16, 0.72)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ball = DB.art("ui_hd/ball12")
	var f := UI.pic(DB.portrait(who, "determined"), Vector2(230, 230))
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	f.anchor_top = 1.0
	f.anchor_bottom = 1.0
	f.offset_left = 24 + UI.safe(self).x
	f.offset_right = f.offset_left + 230
	f.offset_top = -230
	f.offset_bottom = 0
	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(UI.full(_ring))
	_word = UI.label("Tocca quando i cerchi combaciano", 24, UI.CREAM, 7)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_word)
	_word.anchor_right = 1.0
	_word.offset_left = 200
	_word.offset_top = 40


func _process(d: float) -> void:
	_t += d
	_pop = maxf(0.0, _pop - d * 3.0)
	if _hit != "":
		_after -= d
		if _after <= 0.0:
			set_process(false)
			done.emit(gain(_hit))
			queue_free()
	elif _t > WAIT + close + GOOD:
		_judge("late")
	_ring.queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _hit == "" and _t > WAIT * 0.6:
		_judge(grade(_t - WAIT - close))


func _judge(g: String) -> void:
	_hit = g
	_pop = 1.0
	_after = 0.45 if gain(g) > 1.0 else 0.3
	_word.text = TEXT[g]
	_word.add_theme_font_size_override("font_size", 40 if gain(g) > 1.0 else 28)
	_word.add_theme_color_override("font_color", {"perfect": UI.GOLD, "good": UI.GREEN}.get(g, UI.GREY.lightened(0.3)))
	if g == "perfect":
		Game.vibrate(40)
	if gain(g) > 1.0:
		Snd.play("perfect" if g == "perfect" else "click")


func _draw_ring() -> void:
	var c := Vector2(size.x / 2 + 100, size.y / 2 + 20)
	var col := Color("7fc4ff") if keeper else UI.ORANGE
	if _hit != "" and gain(_hit) > 1.0:
		_ring.draw_circle(c, R * (1.0 + 2.2 * (1.0 - _pop)), Color(UI.GOLD if _hit == "perfect" else UI.GREEN, 0.5 * _pop))
	var s := R * 1.7
	_ring.draw_texture_rect_region(_ball, Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), Rect2(0, 0, _ball.get_height(), _ball.get_height()))
	_ring.draw_arc(c, R, 0, TAU, 48, Color.WHITE, 5, true)
	if _hit == "" or gain(_hit) == 1.0:
		var k := clampf((_t - WAIT) / close, 0.0, 1.2)
		var near := absf(_t - WAIT - close) <= PERFECT
		_ring.draw_arc(c, maxf(4.0, R + 105.0 * (1.0 - k)), 0, TAU, 64, UI.GOLD if near else col, 6, true)
