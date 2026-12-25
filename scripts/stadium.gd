class_name Stadium
extends Node2D
## Tribune attorno al campo: tifosi delle due squadre, bandiere, cartelloni. Si muovono con l'azione (Snd.heat).

const TOP := 200.0             # quanto sale la tribuna sopra la linea del campo
const WALL := -40.0            # bordo basso della tribuna in alto
const LOW := 1030.0            # muretto in basso
const STEP := 21.0
const ROW := 23.0
const BOARDS := ["RADIO SERENO", "GINO SPORT", "GELATI ORESTE", "CANTIERI REMO", "CORRIERE DEL MOLO", "PANINI DI NONNA ADA"]
const BOARD_COL: Array[Color] = [Color("e0503a"), Color("2f7ad8"), Color("d99a1c"), Color("2fa866"), Color("7a55c8"), Color("e0705a")]

var sim: MatchSim
var night := false
var view := Rect2()            # parte di mondo inquadrata, la aggiorna MatchView
var _fans: Array = []          # {x, y, head, body, col, team, ph, back}
var _cheer: Array = [0.0, 0.0]
var _t := 0.0
var _wait := 0.0
var _tex: Texture2D
var _font: Font


func _init(s: MatchSim, cols: Array, crowd: float) -> void:
	sim = s
	_tex = DB.art("ui_hd/tifosi")
	_font = load("res://assets/fonts/CometaSans.ttf")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var r := RandomNumberGenerator.new()
	r.seed = hash(s.names[1])
	for row in 9:
		var back := row > 6
		var y := -TOP + 14 + row * ROW if not back else LOW + 26 + (row - 7) * ROW
		var x := -118.0 + (row % 2) * STEP / 2
		while x < 1720.0:
			x += STEP
			if r.randf() > crowd:
				continue
			var team := int(x + r.randf_range(-260, 260) > 1000.0)        # in casa sono di piu'
			var mix := r.randf()
			var col: Color = cols[team][0] if mix < 0.6 else (cols[team][1] if mix < 0.8 else Color.from_hsv(r.randf(), 0.35, 0.95))
			_fans.append({"x": x + r.randf_range(-2, 2), "y": y + r.randf_range(-1.5, 1.5), "head": r.randi() % 16, "col": col, "team": team,
				"ph": r.randf() * TAU, "up": r.randf(), "back": back, "flag": not back and row in [2, 5] and r.randf() < 0.05, "c2": cols[team][1], "c1": cols[team][0]})


## Un gol o uno slancio: la curva di quella squadra salta.
func cheer(team: int, sec := 5.0) -> void:
	_cheer[team] = sec


func _process(d: float) -> void:
	_t += d
	_wait -= d
	for t in 2:
		_cheer[t] = maxf(0.0, _cheer[t] - d)
	if _wait <= 0.0 and (view.position.y < WALL or view.end.y > LOW):
		_wait = 0.05
		queue_redraw()


func _draw() -> void:
	var w := Rect2(-120, -TOP, 1840, TOP + WALL)
	if view.position.y < 0.0:
		draw_rect(w, Color("37345a"))
		for i in 7:
			draw_rect(Rect2(-120, -TOP + 24 + i * ROW, 1840, 3), Color("4c4878"))
			draw_rect(Rect2(-120, -TOP + 27 + i * ROW, 1840, 4), Color("2b2848"))
		_people(false)
		draw_rect(Rect2(-120, WALL - 4, 1840, 6), Color("e4e9f4"))
		draw_rect(Rect2(-120, WALL + 1, 1840, 2), Color("8f9ab8"))
		_boards(WALL + 3, 21.0)
	if view.end.y > LOW - 20.0:
		draw_rect(Rect2(-120, LOW + 2, 1840, 52), Color("37345a"))
		draw_rect(Rect2(-120, LOW, 1840, 5), Color("e4e9f4"))
		draw_rect(Rect2(-120, LOW + 5, 1840, 3), Color("8f9ab8"))
		_people(true)


func _people(back: bool) -> void:
	var hot: float = Snd.heat_now()
	for f: Dictionary in _fans:
		if f["back"] != back or f["x"] < view.position.x - 20 or f["x"] > view.end.x + 20:
			continue
		var joy: float = _cheer[f["team"]]
		var k := 1.0 if joy > 0.0 else hot * (0.75 if f["up"] < 0.6 else 0.3)
		var hop: float = absf(sin(_t * (7.0 if joy > 0.0 else 4.5) + f["ph"])) * 7.0 * k + sin(_t * 1.6 + f["ph"]) * 0.7
		var arms := 0
		if joy > 0.0 or f["up"] < hot * 0.55:
			arms = 1 + int(f["up"] * 90) % 3
		elif f["up"] > 0.95:
			arms = 3
		var at := Vector2(f["x"], f["y"] - hop)
		draw_texture_rect_region(_tex, Rect2(at + Vector2(-13, -6), Vector2(26, 26)), Rect2(arms * 64, 256, 64, 64), f["col"])
		if f["flag"]:
			_flag(at, f)
		draw_texture_rect_region(_tex, Rect2(at + Vector2(-12, -14), Vector2(24, 24)), Rect2(f["head"] % 8 * 64, (f["head"] / 8 + (2 if back else 0)) * 64, 64, 64))


func _flag(at: Vector2, f: Dictionary) -> void:
	var sway := sin(_t * 2.6 + f["ph"]) * 0.35
	var top := at + Vector2(sin(sway) * 34, -cos(sway) * 34 - 2)
	draw_line(at + Vector2(0, 8), top, Color("e8dcc0"), 1.8, true)
	for half in 2:
		var a := PackedVector2Array()
		for i in 7:
			a.append(top + Vector2(i * 5.5, half * 10 + sin(_t * 6.0 + f["ph"] - i * 0.8) * i * 0.5))
		for i in range(6, -1, -1):
			a.append(top + Vector2(i * 5.5, half * 10 + 10 + sin(_t * 6.0 + f["ph"] - i * 0.8) * i * 0.5))
		draw_colored_polygon(a, f["c2"] if half else f["c1"])


func _boards(y: float, h: float) -> void:
	var w := 168.0
	draw_rect(Rect2(-120, y, 1840, h), Color("232044"))
	var i := 0
	var x := -120.0
	while x < 1720.0:
		if x + w > view.position.x and x < view.end.x:
			var c := BOARD_COL[i % BOARD_COL.size()]
			draw_rect(Rect2(x, y, w - 2, h), c)
			draw_rect(Rect2(x, y, w - 2, 3), c.lightened(0.3))
			var t: String = BOARDS[i % BOARDS.size()]
			draw_string(_font, Vector2(x, y + h - 5), t, HORIZONTAL_ALIGNMENT_CENTER, w - 2, 15, Color.WHITE)
		x += w
		i += 1
