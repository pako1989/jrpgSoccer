class_name Banter
extends PanelContainer
## Le battute in campo: chi segna, chi para e il capitano avversario dicono la loro mentre si gioca.
## Un fumetto a sinistra che non ferma mai la partita. Frasi in data/banter.json.

const SHOW := 3.4

var sim: MatchSim
var under: Control             # avviso che copre lo stesso posto: si aspetta che vada via
var _star := ""                # chi parla per gli avversari
var _pic: TextureRect
var _l: Label
var _queue: Array = []         # [chi, voce], in ordine
var _left := 0.0
var _last := {}                # ultima frase di ognuno, per non ripeterla
var _late := false


func _init(s: MatchSim, star: String) -> void:
	sim = s
	_star = star
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UI.box(Color("16224fe0"), UI.CREAM, 2, 3, 8))
	var h := UI.hbox(7)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	_pic = UI.pic(null, Vector2(46, 46))
	h.add_child(_pic)
	_l = UI.label("", 17)
	_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_l.custom_minimum_size.x = 170
	_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_l)
	modulate.a = 0.0
	_say(_star, "start")


## Le frasi di qualcuno, vuoto se non ne ha.
static func lines(who: String, key: String) -> Array:
	return DB.banter.get(who, {}).get(key, [])


func _say(who: String, key: String) -> void:
	if not lines(who, key).is_empty():
		_queue.append([who, key])


## Uno dei nostri in campo che ha qualcosa da dire.
func _one(key: String) -> String:
	var l: Array = sim.teams[0].filter(func(p: MatchSim.Player) -> bool: return not lines(p.id, key).is_empty())
	return "" if l.is_empty() else l[randi() % l.size()].id


func hear(e: Dictionary) -> void:
	match e["type"]:
		"goal":
			if not sim.pens.is_empty():
				return
			_queue.clear()
			if e["team"] == 0:
				_say(e["p"].id, "goal")
				_say(_star, "hurt")
			else:
				_say(_star, "goal")
				_say(_one("hurt"), "hurt")
		"save":
			if e["result"] != "goal" and e["gk"].team == 0 and randf() < 0.6:
				_say(e["gk"].id, "save")


func play(d: float) -> void:
	if is_instance_valid(under):
		return
	if not _late and sim.clock > 76.0:       # nel finale parla chi non sta vincendo
		_late = true
		var gap: int = sim.score[0] - sim.score[1]
		if gap >= 0 and sim.by_id(1, _star):
			_say(_star, "late")
		if gap <= 0:
			_say(_one("late"), "late")
	_left -= d
	modulate.a = clampf(_left / 0.3, 0.0, 1.0)
	if _left <= 0.0 and not _queue.is_empty():
		var x: Array = _queue.pop_front()
		_show(x[0], x[1])


func _show(who: String, key: String) -> void:
	var l := lines(who, key)
	var i := randi() % l.size()
	if l.size() > 1 and _last.get(who + key, -1) == i:
		i = (i + 1) % l.size()
	_last[who + key] = i
	_pic.texture = DB.portrait(who, {"goal": "happy", "save": "happy", "hurt": "shock"}.get(key, "determined"))
	_l.text = l[i]
	_l.add_theme_color_override("font_color", Color("ffc9b8") if who == _star else UI.CREAM)
	reset_size()
	_left = SHOW
