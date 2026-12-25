class_name Radio
extends PanelContainer
## Radiocronaca: una riga sotto il tabellone mentre si gioca. Non ferma mai la partita.

const SHOW := 3.6              # secondi in cui resta la scritta
const QUIET := 6.0             # secondi di silenzio prima di un commento qualunque

var sim: MatchSim
var under: Control             # avviso che copre lo stesso posto: finche' c'e', silenzio
var _l: Label
var _left := 0.0
var _still := 0.0
var _next := {}                # voce da dire appena si torna a giocare: {key, d, w}
var _last := {}                # ultima frase usata per ogni voce, per non ripeterla
var _idle := ""                # ultimo tipo di commento


func _init(s: MatchSim) -> void:
	sim = s
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UI.box(Color("101840b8"), Color.TRANSPARENT, 0, 4, 5))
	_l = UI.label("", 18)
	_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_l)
	modulate.a = 0.0
	_queue("start", {"t": sim.names[0], "u": sim.names[1]}, 1)


## Ascolta quello che succede in campo. Conta l'evento piu' importante prima di riprendere.
func hear(e: Dictionary) -> void:
	match e["type"]:
		"goal":
			if not sim.pens.is_empty():
				return
			var key := "goal" if e["team"] == 0 else "goal_them"
			if e["team"] == 0:
				if sim.score[0] == sim.score[1]:
					key = "goal_draw"
				elif e["p"].goals > 1:
					key = "goal_two"
			_queue(key, _who(e["p"], null, {"m": e["minute"]}), 9)
		"save":
			if e["result"] != "goal":
				_queue("save" if e["p"].team == 0 else "save_ours", _who(e["p"], e["gk"]), 5)
		"shot":
			if e["stopped"]:
				_queue("block", _who(e["p"], e["stopped"]), 4)
		"duel":
			if not e["shot"]:
				_queue("won" if e["win"] else "lost", _who(e["att"], e["def"]), 2)
		"pass":
			if e["cut"]:
				_queue("cut", _who(e["from"], null), 3)
		"foul":
			if e["card"] == 2:
				_queue("red", _who(e["def"], e["att"], {"n": sim.teams[e["def"].team].size()}), 8)
			else:
				_queue("foul", _who(e["att"], e["def"]), 4)
		"corner":
			_queue("corner", {}, 3)
		"offside":
			_queue("offside", _who(e["p"], null), 4)
		"tactic", "surge":
			_queue(e["type"], {"t": sim.names[e["team"]]}, 3)
		"halftime":
			_queue("half", {}, 9)


## Chiamata a ogni passo in cui il gioco scorre.
func play(d: float) -> void:
	if is_instance_valid(under):
		hush()
		return
	_left -= d
	modulate.a = clampf(_left / 0.3, 0.0, 1.0)
	if not _next.is_empty():
		_say(_next["key"], DB.radio[_next["key"]], _next["d"])
		_next = {}
	elif _left <= 0.0:
		_still += d
		if _still >= QUIET:
			_comment()


func hush() -> void:
	_left = 0.0
	modulate.a = 0.0


func _queue(key: String, d: Dictionary, w: int) -> void:
	if _next.is_empty() or w >= _next["w"]:
		_next = {"key": key, "d": d, "w": w}


func _who(p: MatchSim.Player, q: MatchSim.Player, more := {}) -> Dictionary:
	var d := {"p": p.short, "t": sim.names[p.team], "u": sim.names[1 - p.team]}
	if q:
		d["q"] = q.short
	d.merge(more)
	return d


func _say(key: String, lines: Array, d: Dictionary) -> void:
	var i := randi() % lines.size()
	if i == _last.get(key, -1):
		i = (i + 1) % lines.size()
	_last[key] = i
	d["s"] = "%d a %d" % [sim.score[0], sim.score[1]]
	_l.text = lines[i].format(d)
	reset_size()
	_left = SHOW
	_still = 0.0


## Quando non succede niente: prima quello che serve a chi gioca, poi il resto.
func _comment() -> void:
	var c := sim.carrier
	if c == null:
		return
	var said: Array = _facts(c).filter(func(f: Array) -> bool: return f[0] != _idle)
	var f: Array = said[randi() % mini(3, said.size())] if not said.is_empty() else ["plain", _who(c, null)]
	if randf() < 0.3 and _idle != "plain":
		f = ["plain", _who(c, null)]
	_idle = f[0]
	_say(f[0], DB.radio["idle"][f[0]], f[1])


## Le voci vere in questo momento, dalla piu' utile.
func _facts(c: MatchSim.Player) -> Array:
	var out: Array = []
	var ours := c.team == 0
	var gk := sim.keeper(1)
	if ours and c.pos.x > MatchSim.W * 0.7:
		out.append(["box", _who(c, null)])
	if not ours and c.pos.x < MatchSim.W * 0.3:
		out.append(["danger", _who(c, null)])
	if ours and gk and gk.gp < gk.gp_max * 0.35:
		out.append(["gk", _who(c, gk)])
	if ours and c.gp < c.gp_max * 0.25:
		out.append(["empty", _who(c, null)])
	if sim.subs_left(0) > 0:
		for p: MatchSim.Player in sim.teams[0]:
			if p.fresh < 0.45 and p.role != "GK":
				out.append(["tired", _who(p, null)])
				break
	if sim.clock > 78.0:
		out.append([["late_draw", "late_win", "late_lose"][signi(sim.score[0] - sim.score[1])], {}])
	if sim.teams[1].size() < sim.teams[0].size():
		out.append(["ten", {"n": sim.teams[1].size()}])
	var tot: float = sim.possession[0] + sim.possession[1]
	if tot > 25.0:
		var k: float = sim.possession[0] / tot
		if k > 0.6 or k < 0.4:
			out.append(["ball_us" if k > 0.6 else "ball_them", {"t": sim.names[0], "u": sim.names[1], "n": roundi(k * 100)}])
	if DB.radio["idle"].has(sim.weather):
		out.append([sim.weather, {}])
	return out
