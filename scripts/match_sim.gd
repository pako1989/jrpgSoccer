class_name MatchSim
extends RefCounted
## Regole della partita, senza grafica: la vista chiama tick(), legge gli eventi e risponde alle decisioni.
## La squadra 0 attacca sempre verso destra.

const W := 1600.0
const H := 960.0
const CONTACT := 26.0
const BOX := 330.0
const BASE_COST := {"dribble": 4, "pass": 2, "onetwo": 10, "shot": 12, "tackle": 3, "intercept": 3, "block": 4, "save": 4}
const BASE_LABEL := {"dribble": "Dribbling", "pass": "Passaggio", "onetwo": "Triangolo", "shot": "Tiro",
	"tackle": "Contrasto", "intercept": "Intercetto", "block": "Blocco", "save": "Parata"}
const STAT_OF := {"dribble": "dri", "pass": "pas", "onetwo": "pas", "shot": "tir", "tackle": "con", "intercept": "int", "block": "blo", "save": "par"}
## Quanto conta ogni risposta del difensore contro ogni azione.
const MATCHUP := {
	"dribble": {"tackle": 1.08, "intercept": 0.62, "block": 0.68},
	"pass": {"tackle": 0.42, "intercept": 1.0, "block": 0.55},
	"onetwo": {"tackle": 0.5, "intercept": 0.95, "block": 0.6},
}
const HINT_ATT := {"dribble": "Punta dritto l'avversario!", "pass": "Alza la testa: cerca un compagno.", "onetwo": "Scambia uno sguardo con un compagno...", "shot": "Carica la gamba per tirare!"}
const HINT_DEF := {"tackle": "Si lancia in avanti!", "intercept": "Copre le linee di passaggio.", "block": "Si piazza davanti alla porta."}

## La difesa giusta contro ogni mossa, per le squadre che imparano.
const ANSWER := {"dribble": "tackle", "pass": "intercept", "shot": "block"}

const MAX_SUBS := 3
const SIDE := 260.0           # fascia in cui un contrasto puo' mandare il pallone fuori
const DUO_RANGE := 480.0      # distanza massima del compagno in una tecnica combinata
const AREA := Vector2(250, 270)   # profondita' e mezza larghezza dell'area di rigore
const THROW := 330.0          # quanto lontano arriva una rimessa con le mani
const MIN_TEAM := 9           # sotto questo numero l'arbitro perdona: niente partite senza squadra
const SURGE := 14.0           # secondi di corsa che dura uno slancio
const FLOW := {"duel": 13.0, "tech": 6.0, "save": 20.0, "block": 12.0, "goal": 8.0, "hurt": 30.0}      # quanto riempie la barra
const QUICK := 0.86            # un passaggio al volo e' meno preciso di uno scelto con calma
const HURRY := 0.3           # e lo e' ancora meno se se ne fanno tanti di fila
const FAR := 560.0             # oltre questa distanza dalla porta da segnare un duello non e' ancora un pericolo
const HOME := 420.0            # e la nostra porta deve essere almeno cosi' lontana
const DASH := 1.1              # secondi di uno scatto
const DASH_CD := 4.5           # riposo prima del prossimo
const DASH_COST := 0.035       # energia spesa
const GRADE := 0.05           # quanto rende in piu' una tecnica per ogni grado
const DUO_COST := 16.0        # grinta che ci mette il compagno

enum Phase { RUN, FLIGHT, DECIDE, DONE }


class Player:
	var team := 0
	var idx := 0
	var id := ""
	var role := ""
	var short := ""
	var pos := Vector2.ZERO
	var home := Vector2.ZERO
	var face := Vector2.RIGHT
	var moving := false
	var stun := 0.0
	var dash := 0.0           # secondi di scatto rimasti
	var fresh := 1.0          # energia: cala correndo, 0-1
	var drift := 0.0          # quanto anticipa o ritarda sulla linea del fuorigioco
	var tire := 1.0           # quanto in fretta si stanca
	var gp := 100.0
	var gp_max := 100.0
	var st: Dictionary = {}
	var techs: Array = []
	var hearts := 0          # intesa con Leo
	var grades := {}          # grado delle tecniche, 1-3
	var grade := 1            # grado di quelle non elencate
	var used := {}            # quante volte ha usato ogni tecnica
	var goals := 0
	var assists := 0
	var duels := 0
	var saves := 0
	var yellow := 0


var teams: Array = [[], []]
var names: Array = ["", ""]
var human: Array = [true, false]
var score: Array = [0, 0]
var clock := 0.0              # minuti di gioco 0-90
var half := 1
var half_seconds := 80.0
var knockout := false
var phase := Phase.RUN
var carrier: Player
var ball := Vector2(W / 2, H / 2)
var ball_h := 0.0
var events: Array = []
var decision: Dictionary = {}
var active_def: Player        # difensore guidato dal giocatore
var def_hold := 0.0           # secondi in cui il difensore scelto a mano non viene cambiato
var rng := RandomNumberGenerator.new()
var shots: Array = [0, 0]
var possession: Array = [0.0, 0.0]
var pens: Dictionary = {}
var stats := {"fouls": [0, 0], "corners": [0, 0], "offsides": [0, 0], "yellow": [0, 0], "red": [0, 0], "throws": [0, 0]}

var feats := {"tech": 0, "duo": 0, "air": 0, "early": 0, "glove": 0, "perfect": 0}      # imprese della squadra 0, per gli obiettivi

var bench: Array = [[], []]       # riserve che possono ancora entrare
var off: Array = [[], []]         # giocatori sostituiti
var sent: Array = [[], []]        # espulsi
var hint_truth := 0.78            # quanto spesso l'indizio e' vero
var ai_tech := 1.0                # quanto l'avversario usa le tecniche

var flow: Array = [0.0, 0.0]      # barra dello slancio, 0-100
var surge: Array = [0.0, 0.0]     # secondi di slancio rimasti

var dash_cd: Array = [0.0, 0.0]   # riposo dopo lo scatto

var on_run := false               # i duelli lontani dalle porte si risolvono da soli, senza fermare il gioco

var hurry := 0.0                  # passaggi al volo fatti da poco

var style: Array = [{}, {}]       # modo di giocare, vedi data/styles.json
var tactic: Array = ["equilibrio", "equilibrio"]      # vedi data/tactics.json
var _tac: Array = [{}, {}]
var rule := ""                    # regola speciale della sfida del giorno, vedi Daily
var weather := "sereno"           # vedi data/weather.json
var _sky: Dictionary = {}
var wind := 0                     # squadra con il vento alle spalle nel primo tempo
var used := {"dribble": 0.0, "pass": 0.0, "shot": 0.0}      # mosse del giocatore nei duelli, le ultime contano di piu'

var fed := ["", ""]              # ultimo passaggio riuscito: chi ha il pallone e chi gliel'ha dato

var _duel: Dictionary = {}
var _shot: Dictionary = {}
var _pk: Dictionary = {}          # rigore in corso: t = chi tira, p = tiratore, ai_dir, game = in partita (non finale)
var _flight: Dictionary = {}
var _duel_cd := 0.0
var _ai_think := 0.0
var _protect := 0.0


func setup(t0: Dictionary, t1: Dictionary, seed_ := 0) -> void:
	if seed_ == 0:
		rng.randomize()
	else:
		rng.seed = seed_
	for t in 2:
		var d: Dictionary = [t0, t1][t]
		names[t] = d["short"]
		style[t] = d.get("style", {})
		set_tactic(t, d.get("tactic", "equilibrio"))
		teams[t] = []
		var f: Array = DB.FORMATIONS[d["formation"]]
		for i in 11:
			var p := _make(t, d["players"][i])
			p.idx = i
			p.role = "GK" if i == 0 else ("DF" if f[i][0] < 0.25 else ("MF" if f[i][0] < 0.44 else "FW"))
			p.home = Vector2(f[i][0] * W, f[i][1] * H)
			if t == 1:
				p.home = Vector2(W - p.home.x, H - p.home.y)
			teams[t].append(p)
		bench[t] = d.get("bench", []).map(func(src: Dictionary) -> Player: return _make(t, src))
		off[t] = []
		sent[t] = []
	_kickoff(0)


## Applica la regola della sfida del giorno. Si chiama subito dopo setup.
func play_by(r: String) -> void:
	rule = r
	match r:
		"rimonta":
			score = [0, 1]
			half = 2
			clock = 45.0
		"rigori":
			half = 2
			events.clear()
			_end_half()
		"dieci":
			for p: Player in teams[0]:
				if p.role == "DF" and p.id != "leo":
					teams[0].erase(p)
					bench[0].append(p)
					_renumber(0)
					break
		"piedi":
			for t in 2:
				for p: Player in teams[t] + bench[t]:
					p.techs = []


# ---------------------------------------------------------------- partita interrotta

const LISTS := ["teams", "bench", "off", "sent"]
## Riferimenti e azioni in corso: si fotografa solo mentre si corre, quando non servono.
const LOOSE := ["carrier", "active_def", "events", "decision", "rng", "_duel", "_shot", "_pk", "_flight"]


static func _vars(o: Object) -> Array:
	return o.get_property_list().filter(func(p: Dictionary) -> bool: return p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE).map(func(p: Dictionary) -> String: return p["name"])


## Tutto quello che serve per riprendere da qui. Vuoto se c'e' un'azione a meta'.
func freeze() -> Dictionary:
	if phase != Phase.RUN or carrier == null:
		return {}
	var out := {"sim": {}, "lists": {}, "carrier": [carrier.team, carrier.idx], "rng": [rng.seed, rng.state]}
	for k: String in _vars(self):
		if not k in LISTS and not k in LOOSE:
			var v: Variant = get(k)
			out["sim"][k] = v.duplicate(true) if v is Array or v is Dictionary else v
	var names_ := _vars(carrier)
	for k: String in LISTS:
		out["lists"][k] = get(k).map(func(l: Array) -> Array: return l.map(func(p: Player) -> Dictionary:
			var d := {}
			for n: String in names_:
				var v: Variant = p.get(n)
				d[n] = v.duplicate(true) if v is Array or v is Dictionary else v
			return d))
	return out


## Il contrario di freeze. Si chiama dopo setup.
func thaw(d: Dictionary) -> void:
	for k: String in d["sim"]:
		set(k, d["sim"][k])
	for k: String in LISTS:
		set(k, d["lists"][k].map(func(l: Array) -> Array: return l.map(func(s: Dictionary) -> Player:
			var p := Player.new()
			for n: String in s:
				p.set(n, s[n])
			return p)))
	rng.seed = d["rng"][0]
	rng.state = d["rng"][1]
	carrier = teams[d["carrier"][0]][d["carrier"][1]]
	active_def = null
	events.clear()
	decision = {}
	_flight = {}


## Dopo un gol si riparte dal centro, a meno che non valga il primo che segna.
func _restart(t: int) -> void:
	if rule == "golden":
		phase = Phase.DONE
		_emit("end")
	else:
		_kickoff(t)


func _make(t: int, src: Dictionary) -> Player:
	var p := Player.new()
	p.team = t
	p.id = src["id"]
	p.short = DB.people[p.id]["short"]
	p.role = DB.people[p.id]["role"]
	p.st = src["stats"]
	p.techs = src["techs"]
	p.hearts = src.get("hearts", 0)
	p.grades = src.get("grades", {})
	p.grade = src.get("grade", 1)
	p.gp_max = p.st["gri"]
	p.gp = p.gp_max
	p.tire = 115.0 / DB.people[p.id]["s"][8]
	return p


# ---------------------------------------------------------------- sostituzioni

func subs_left(t: int) -> int:
	return mini(MAX_SUBS - off[t].size(), bench[t].size())


func can_sub(out: Player, inn: Player) -> bool:
	return (phase == Phase.RUN or phase == Phase.FLIGHT) and subs_left(out.team) > 0 and out in teams[out.team] \
		and inn in bench[out.team] and (out.role == "GK") == (DB.people[inn.id]["role"] == "GK")


## Chi entra prende posto, ruolo e pallone di chi esce. Chi esce non puo' rientrare.
func substitute(out: Player, inn: Player) -> bool:
	if not can_sub(out, inn):
		return false
	var t := out.team
	inn.idx = out.idx
	inn.role = out.role
	inn.pos = out.pos
	inn.home = out.home
	inn.face = out.face
	inn.stun = out.stun
	teams[t][out.idx] = inn
	bench[t].erase(inn)
	off[t].append(out)
	if carrier == out:
		carrier = inn
	if active_def == out:
		active_def = inn
	if _flight.get("to") == out:
		_flight["to"] = inn
	return true


## Tutti quelli che hanno giocato, anche se sostituiti.
func played(t: int) -> Array:
	return teams[t] + off[t] + sent[t]


func set_tactic(t: int, id: String) -> void:
	tactic[t] = id
	_tac[t] = DB.tactics[id]


## La tattica del momento conta piu' dello stile della squadra.
func trait_of(t: int, key: String, default: float) -> float:
	return float(_tac[t].get(key, style[t].get(key, default)))


## Il computer cambia tattica nel finale: chi perde si butta avanti, chi vince di misura si chiude.
func _rethink() -> void:
	for t in 2:
		if human[t]:
			continue
		var gap: int = score[t] - score[1 - t]
		var want := "equilibrio"
		if clock > 60.0 and gap < 0:
			want = "avanti"
		elif clock > 75.0 and gap == 1:
			want = "barricata"
		if want != tactic[t]:
			set_tactic(t, want)
			_emit("tactic", {"team": t, "id": want})


func set_weather(id: String) -> void:
	weather = id
	_sky = DB.weather[id]
	hint_truth -= float(_sky.get("hint", 0.0))
	wind = rng.randi() % 2 if id == "vento" else 0


## Squadra che adesso ha il vento alle spalle.
func upwind() -> int:
	return wind if half == 1 else 1 - wind


## Quanto il meteo cambia una statistica.
func sky(t: int, stat: String) -> float:
	var k := float(_sky.get("mods", {}).get(stat, 1.0))
	if _sky.has("with"):
		k *= float(_sky["with" if t == upwind() else "against"].get(stat, 1.0))
	return k


## Valore di una statistica adesso: chi e' stanco rende meno. Il portiere non si stanca correndo.
func val(p: Player, stat: String) -> float:
	return p.st[stat] * sky(p.team, stat) * float(_tac[p.team].get("mods", {}).get(stat, 1.0)) * (1.1 if surge[p.team] > 0.0 else 1.0) * (1.0 if p.role == "GK" else 0.84 + 0.16 * p.fresh)


func goal_of(t: int) -> Vector2:      # porta che la squadra t attacca
	return Vector2(W if t == 0 else 0.0, H / 2)


func dir_of(t: int) -> float:
	return 1.0 if t == 0 else -1.0


func keeper(t: int) -> Player:
	return teams[t][0]


func _emit(type: String, d: Dictionary = {}) -> void:
	d["type"] = type
	events.append(d)


# ---------------------------------------------------------------- movimento

func _kickoff(t: int) -> void:
	for tm in 2:
		for p: Player in teams[tm]:
			p.pos = p.home
			p.stun = 0.0
			p.dash = 0.0
			p.face = Vector2(dir_of(tm), 0)
			p.moving = false
	var best: Player = teams[t].back()
	for p: Player in teams[t]:
		if p.role == "FW" and absf(p.home.y - H / 2) < absf(best.home.y - H / 2):
			best = p
	best.pos = Vector2(W / 2 - dir_of(t) * 6, H / 2)
	for p: Player in teams[1 - t]:     # gli avversari restano fuori dal cerchio
		if p.pos.distance_to(Vector2(W / 2, H / 2)) < 200:
			p.pos.x = W / 2 + dir_of(t) * 200
	_give(best)
	_duel_cd = 1.8
	phase = Phase.RUN
	_emit("kickoff", {"team": t})


func _give(p: Player) -> void:
	if p.id != fed[0]:
		fed = ["", ""]
	carrier = p
	ball = p.pos
	ball_h = 0.0
	_ai_think = rng.randf_range(0.5, 1.2)
	for q: Player in teams[p.team]:
		q.drift = rng.randf_range(-34.0, 30.0)
	_protect = 0.0


func speed(p: Player) -> float:
	var v := 74.0 + 46.0 * (1.0 - exp(-p.st["vel"] / 26.0))
	v *= float(_sky.get("speed", 1.0))
	if p == carrier:
		v *= 0.93
	if surge[p.team] > 0.0:
		v *= 1.06
	if p.dash > 0.0:
		v *= 1.45
	return v * (0.88 + 0.12 * p.gp / p.gp_max) * (0.92 + 0.08 * p.fresh)


## La barra dello slancio si riempie con duelli vinti, tecniche, parate e gol; un gol subito la riempie di piu'.
func _flow(t: int, why: String) -> void:
	if surge[t] <= 0.0:
		flow[t] = minf(100.0, flow[t] + FLOW[why] * (3.0 if rule == "slancio" else 1.0))


func can_surge(t: int) -> bool:
	return flow[t] >= 100.0 and phase == Phase.RUN


## Slancio: per un po' tutta la squadra rende di piu' e le tecniche costano la meta'.
func start_surge(t: int) -> void:
	if not can_surge(t):
		return
	flow[t] = 0.0
	surge[t] = SURGE
	_emit("surge", {"team": t, "p": _best_at(t, "tir")})


## Chi scatterebbe adesso: chi ha il pallone o il difensore guidato.
func can_switch(t: int) -> bool:
	return phase == Phase.RUN and carrier != null and human[t] and carrier.team != t and carrier.role != "GK"


## Cambia il difensore guidato: quello indicato, o il piu' vicino al pallone tra gli altri.
func switch_def(t: int, to: Player = null) -> bool:
	if not can_switch(t):
		return false
	if to == null:
		for p: Player in teams[t]:
			if p != active_def and p.role != "GK" and p.stun <= 0.0 and (to == null or p.pos.distance_to(ball) < to.pos.distance_to(ball)):
				to = p
	if to == null or not to in teams[t] or to.role == "GK" or to.stun > 0.0:
		return false
	active_def = to
	def_hold = 4.0
	return true


func dasher(t: int) -> Player:
	if carrier == null:
		return null
	return carrier if carrier.team == t else active_def


func can_dash(t: int) -> bool:
	var p := dasher(t)
	return phase == Phase.RUN and dash_cd[t] <= 0.0 and p != null and p.team == t and p.role != "GK" and p.stun <= 0.0 and p.fresh > 0.2


## Scatto: per poco piu' di un secondo si corre molto piu' forte, ma costa energia.
func start_dash(t: int) -> void:
	if not can_dash(t):
		return
	var p := dasher(t)
	p.dash = DASH
	p.fresh = maxf(0.0, p.fresh - DASH_COST)
	dash_cd[t] = DASH_CD


## Avanza la simulazione. dir = comando del giocatore (zero = automatico).
func tick(dt: float, dir := Vector2.ZERO) -> void:
	if phase == Phase.DECIDE or phase == Phase.DONE:
		return
	var minutes := dt * 45.0 / half_seconds
	clock += minutes
	_duel_cd -= dt
	def_hold = maxf(0.0, def_hold - dt)
	hurry = maxf(0.0, hurry - dt * 0.3)
	if phase == Phase.RUN:
		_rethink()
	for tm in 2:
		surge[tm] = maxf(0.0, surge[tm] - dt)
		dash_cd[tm] = maxf(0.0, dash_cd[tm] - dt)
		if not human[tm] and can_surge(tm) and carrier and carrier.pos.distance_to(goal_of(tm)) < W * 0.6:
			start_surge(tm)
			return
		for p: Player in teams[tm]:
			p.stun = maxf(0.0, p.stun - dt)
			p.dash = maxf(0.0, p.dash - dt)
			p.fresh = maxf(0.0, p.fresh - minutes * p.tire * trait_of(tm, "tire", 1.0) * float(_sky.get("tire", 1.0)) * (0.0085 if p.moving else 0.004))
			p.gp = minf(p.gp_max, p.gp + dt * 0.9)
			p.moving = false
	if phase == Phase.FLIGHT:
		_tick_flight(dt)
	if phase == Phase.RUN and clock >= 45.0 * half:
		_end_half()
		return
	if phase == Phase.DECIDE or phase == Phase.DONE:
		return
	var owner_team := carrier.team if carrier else int(_flight.get("team", 0))
	possession[owner_team] += dt
	_move_teams(dt, dir, owner_team)
	if phase == Phase.RUN and carrier:
		_run_carrier(dt, dir)


func _step(p: Player, target: Vector2, dt: float, k := 1.0) -> void:
	if p.stun > 0.0:
		return
	var d := target - p.pos
	var l := d.length()
	if l < 3.0:
		return
	var s := minf(l, speed(p) * k * dt)
	p.pos += d / l * s
	p.pos = p.pos.clamp(Vector2(4, 4), Vector2(W - 4, H - 4))
	p.face = d / l
	p.moving = true


func _move_teams(dt: float, dir: Vector2, owner_team: int) -> void:
	for tm in 2:
		var att := tm == owner_team
		var d := dir_of(tm)
		var prog := (ball.x if tm == 0 else W - ball.x) / W      # 0 = propria porta
		var chasers: Array = []
		var line := maxf(offside_line(tm), prog * W)
		if not att and carrier and carrier.role != "GK":
			var c: Array = teams[tm].slice(1).filter(func(p: Player) -> bool: return p.stun <= 0.0)
			c.sort_custom(func(a: Player, b: Player) -> bool: return a.pos.distance_squared_to(ball) < b.pos.distance_squared_to(ball))
			chasers = c.slice(0, int(trait_of(tm, "press", 2)))
			if human[tm] and not chasers.is_empty():
				if active_def == null or active_def.stun > 0.0 or def_hold <= 0.0 and active_def.pos.distance_to(ball) > chasers[0].pos.distance_to(ball) + 60.0:
					active_def = chasers[0]
		for p: Player in teams[tm]:
			if p == carrier or p == _flight.get("to"):
				continue
			if p.role == "GK":
				var gy := clampf(ball.y, H / 2 - 70, H / 2 + 70)
				_step(p, Vector2(W / 2 - d * (W / 2 - 22 - 30 * (1.0 - clampf(prog * 2, 0, 1)) * 0.3), gy), dt, 0.8)
				continue
			if not att and human[tm] and p == active_def and dir != Vector2.ZERO and carrier:
				_step(p, p.pos + dir * 60.0, dt, 1.06)
				continue
			if p in chasers and (chasers[0] == p or p.pos.distance_to(ball) < trait_of(tm, "reach", 170.0)):
				var lead := carrier.face * minf(60.0, p.pos.distance_to(ball) * 0.4)
				_step(p, ball + lead, dt, 1.0)
				continue
			var hx := (p.home.x if tm == 0 else W - p.home.x) / W
			var tx: float
			if att:
				tx = hx + prog * 0.52 + (0.10 if p.role == "FW" else 0.0) - 0.04
				tx += float(_tac[tm].get("push", 0.0))
				if p.role == "DF":
					tx = minf(tx, 0.56)
				tx = minf(tx, 0.93)
				tx = minf(tx, (line + p.drift) / W)       # gli attaccanti restano sulla linea dei difensori
			else:
				tx = hx * 0.72 + prog * 0.42 - (0.03 if p.role == "DF" else 0.0)
				if p.role == "DF":
					tx = clampf(minf(tx, prog - 0.05) + float(style[tm].get("line", 0.0)) + float(_tac[tm].get("line", 0.0)), 0.08, 0.5)
			var ty := lerpf(p.home.y, ball.y, 0.14 if att else 0.3)
			_step(p, Vector2(tx * W if tm == 0 else W - tx * W, ty), dt, 0.82)


func _run_carrier(dt: float, dir: Vector2) -> void:
	var p := carrier
	var g := goal_of(p.team)
	if p.role == "GK":
		_keeper_ball()
		return
	if human[p.team] and dir != Vector2.ZERO:
		_step(p, p.pos + dir * 60.0, dt)
	else:
		var aim := g
		if absf(g.x - p.pos.x) > 420.0:
			aim = Vector2(g.x, lerpf(p.pos.y, H / 2, 0.25))
		var v := (aim - p.pos).normalized()
		for o: Player in teams[1 - p.team]:          # scarta un po' gli avversari vicini
			var q := p.pos - o.pos
			if o.stun <= 0.0 and q.length() < 110.0 and o.role != "GK":
				v += Vector2(0, signf(q.y if absf(q.y) > 4 else (H / 2 - p.pos.y))) * (110.0 - q.length()) / 160.0
		_step(p, p.pos + v.normalized() * 60.0, dt)
	ball = p.pos + p.face * 9.0
	var dist := p.pos.distance_to(g)
	if dist < 120.0 or absf(g.x - p.pos.x) < 30.0:
		if human[p.team]:
			_ask(p.team, "free", p, keeper(1 - p.team), _att_options(p, null, dist > 260.0, true), "Sei davanti alla porta! Che fai?")
		elif dist < 300.0:
			_begin_shot(p, _ai_shot(p, false), false, null)
		else:
			_ai_pass(p, true)
		return
	if _duel_cd <= 0.0:
		for o: Player in teams[1 - p.team]:
			if o.stun <= 0.0 and o.role != "GK" and o.pos.distance_to(p.pos) < CONTACT * (0.75 if p.dash > 0.0 else 1.0):
				_begin_duel(p, o)
				return
	if not human[p.team]:
		_ai_think -= dt
		if _ai_think <= 0.0:
			_ai_think = rng.randf_range(0.6, 1.3)
			if rng.randf() < 0.3:
				start_dash(p.team)
			if dist < float(style[p.team].get("far", 280.0)) and rng.randf() < 0.5:
				_begin_shot(p, _ai_shot(p, false), false, null)
			elif rng.randf() < float(style[p.team].get("pass", 0.22)):
				_ai_pass(p, false)


func _tick_flight(dt: float) -> void:
	var f := _flight
	f["t"] += dt / f["dur"]
	var k: float = minf(1.0, f["t"])
	ball = (f["a"] as Vector2).lerp(f["b"], k)
	ball_h = sin(k * PI) * f["arc"]
	var to: Player = f["to"]
	if to:
		to.stun = 0.0
		_step(to, f["b"], dt, 1.6)
	if k < 1.0:
		return
	if to == null:
		to = _nearest(ball)
	_flight = {}
	to.pos = to.pos.lerp(ball, 0.7)
	_give(to)
	if f["kind"] == "pass" and to.team == f["team"]:
		fed = [to.id, f["by"]]
	phase = Phase.RUN
	_duel_cd = 0.9
	if f["kind"] == "pass" and to.team == f["team"] and to.role != "GK":
		var d := to.pos.distance_to(goal_of(to.team))
		if d < BOX:
			if human[to.team]:
				_ask(to.team, "aerial", to, keeper(1 - to.team), _aerial_options(to), "La palla arriva in area!")
			elif rng.randf() < 0.5:
				_begin_shot(to, _ai_shot(to, true), true, null)


func _nearest(at: Vector2) -> Player:
	var best: Player
	var bd := 1e9
	for tm in 2:
		for p: Player in teams[tm]:
			var d := p.pos.distance_to(at) + p.stun * 60.0
			if d < bd:
				bd = d
				best = p
	return best


# ---------------------------------------------------------------- decisioni

func _ask(side: int, kind: String, actor: Player, foe: Player, options: Array, hint: String) -> void:
	phase = Phase.DECIDE
	decision = {"side": side, "kind": kind, "actor": actor, "foe": foe, "options": options, "hint": hint}


## Nome da mostrare, con il grado della tecnica.
static func title(o: Dictionary) -> String:
	return o["label"] + (" V%d" % o["grade"] if o.get("grade", 1) > 1 else "")


func opt(p: Player, type: String, tech := "") -> Dictionary:
	if tech == "":
		return {"type": type, "tech": "", "label": BASE_LABEL.get(type, type), "cost": BASE_COST.get(type, 0), "mult": 1.0, "enabled": true}
	var t: Dictionary = DB.techs[tech]
	var o := {"type": type, "tech": tech, "label": t["name"], "cost": int(t["cost"]), "mult": float(t["mult"]), "grade": int(p.grades.get(tech, p.grade))}
	o["mult"] *= 1.0 + GRADE * (o["grade"] - 1)
	if surge[p.team] > 0.0:
		o["cost"] = ceili(o["cost"] / 2.0)
	o["enabled"] = p.gp >= o["cost"]
	if t.has("duo"):
		var mate := by_id(p.team, t["duo"])
		o["mate"] = mate
		if mate:
			o["cost"] = roundi(o["cost"] * (1.0 - 0.06 * maxi(p.hearts, mate.hearts)))
			o["enabled"] = p.gp >= o["cost"]
			o["note"] = duo_problem(p, mate)
			o["enabled"] = o["enabled"] and o["note"] == ""
			if o["note"] == "":
				o["note"] = "+ " + mate.short
	return o


## Perche' il compagno non puo' partecipare alla tecnica combinata ("" = puo').
func duo_problem(p: Player, mate: Player) -> String:
	if mate.stun > 0.0:
		return mate.short + " a terra"
	if mate.pos.distance_to(p.pos) > DUO_RANGE:
		return mate.short + " lontano"
	if mate.gp < DUO_COST:
		return mate.short + " stanco"
	return ""


func _tech_opts(p: Player, type: String, air := false) -> Array:
	var out: Array = []
	for t: String in p.techs:
		var d: Dictionary = DB.techs[t]
		if d["type"] != type or (d.get("air", false) and not air):
			continue
		if d.has("duo") and by_id(p.team, d["duo"]) == null:      # il compagno non e' in campo
			continue
		out.append(opt(p, type, t))
	return out


func by_id(team: int, id: String) -> Player:
	for p: Player in teams[team]:
		if p.id == id:
			return p
	return null


func _att_options(p: Player, foe: Player, can_run: bool, front := false) -> Array:
	var out: Array = []
	if foe:
		out.append(opt(p, "dribble"))
	out.append(opt(p, "pass"))
	if foe:
		out.append(opt(p, "onetwo"))
	out.append(opt(p, "shot"))
	if foe:
		out.append_array(_tech_opts(p, "dribble"))
		out.append_array(_tech_opts(p, "pass"))
	out.append_array(_tech_opts(p, "shot"))
	for o: Dictionary in out:
		if o["type"] == "shot":
			o["chance"] = shot_chance(p, o["mult"], false)
		elif foe:
			o["chance"] = duel_chance(p, o, foe, opt(foe, "tackle"))
	if can_run and not foe and not front:
		out.append({"type": "cancel", "tech": "", "label": "Continua", "cost": 0, "mult": 1.0, "enabled": true})
	return out


func _aerial_options(p: Player) -> Array:
	var v := opt(p, "shot")
	v["label"] = "Tiro al volo"
	var h := opt(p, "shot")
	h["label"] = "Colpo di testa"
	h["head"] = true
	h["cost"] = 8
	h["mult"] = 0.92
	var out: Array = [v, h]
	out.append_array(_tech_opts(p, "shot", true))
	for o: Dictionary in out:
		o["chance"] = shot_chance(p, o["mult"], true)
	out.append({"type": "cancel", "tech": "", "label": "Controlla", "cost": 0, "mult": 1.0, "enabled": true})
	return out


func can_command() -> bool:
	return phase == Phase.RUN and carrier != null and human[carrier.team] and carrier.role != "GK"


## Il giocatore apre il menu comandi durante la corsa.
func open_command() -> void:
	if can_command():
		_ask(carrier.team, "free", carrier, null, _att_options(carrier, null, true), "Che cosa fai?")


func quick_mult() -> float:
	return QUICK / (1.0 + HURRY * hurry)


## Passaggio rapido, senza fermare l'azione. Falso se non si puo' fare.
func quick_pass(to: Player) -> bool:
	if not can_command() or to == carrier or not to in teams[carrier.team] or to.role == "GK" or is_offside(carrier, to):
		return false
	var p := carrier
	var o := opt(p, "pass")
	_launch_pass(p, to, o["mult"] * pay(p, o) * quick_mult(), null, o)
	hurry += 1.0
	return true


func _keeper_ball() -> void:
	var p := carrier
	if human[p.team]:
		_ask(p.team, "gk_ball", p, null, [opt(p, "pass")], "Rinvio del portiere: scegli un compagno.")
	else:
		_ai_pass(p, true)


func pay(p: Player, o: Dictionary) -> float:
	var c: float = o["cost"]
	var tired := p.gp < c
	if o["tech"] != "":
		p.used[o["tech"]] = int(p.used.get(o["tech"], 0)) + 1
	p.gp = maxf(0.0, p.gp - c)
	var mate: Player = o.get("mate")
	if mate:
		mate.gp = maxf(0.0, mate.gp - DUO_COST)
		if p.team == 0:
			feats["duo"] += 1
	return 0.75 if tired else 1.0


func _odds(a: float, b: float, k := 3.0) -> float:
	var r := pow(maxf(a, 0.1) / maxf(b, 0.1), k)
	return r / (1.0 + r)


## Probabilita' che l'attaccante superi il difensore con le due scelte date.
func duel_chance(a: Player, ao: Dictionary, d: Player, dop: Dictionary) -> float:
	if ao["type"] == "shot":
		return 1.0
	var va: float = val(a, STAT_OF[ao["type"]]) * ao["mult"]
	if ao["type"] == "onetwo":
		va *= 1.18
	var vd: float = val(d, STAT_OF[dop["type"]]) * dop["mult"] * MATCHUP[ao["type"]][dop["type"]]
	return clampf(_odds(va, vd), 0.05, 0.96)


func _dist_factor(d: float) -> float:
	return clampf(1.22 - (d - 100.0) / 780.0, 0.32, 1.22)


func _save_value(k: Player, mult: float) -> float:
	return k.st["par"] * sky(k.team, "par") * (1.05 if surge[k.team] > 0.0 else 1.0) * 1.22 * mult * (0.72 + 0.28 * k.gp / k.gp_max)


## Stima della probabilita' di segnare, mostrata nel menu.
func shot_chance(p: Player, mult: float, aerial: bool) -> float:
	var d := p.pos.distance_to(goal_of(p.team))
	var pw: float = val(p, "tir") * mult * _dist_factor(d) * (1.12 if aerial else 1.0)
	for b in _blockers(p, null):
		pw *= 0.93
	return clampf(1.0 - _odds(_save_value(keeper(1 - p.team), 1.1), pw, 4.0), 0.02, 0.97)


# ---------------------------------------------------------------- duelli

## Un duello a centrocampo, che si puo' giocare senza fermarsi.
func far_duel(a: Player) -> bool:
	return on_run and a.pos.distance_to(goal_of(a.team)) > FAR and a.pos.distance_to(goal_of(1 - a.team)) > HOME


## Chi e' guidato dal giocatore sceglie da solo la mossa base migliore secondo l'indizio. Niente tecniche: si tengono per le azioni decisive.
func _run_duel(a: Player, d: Player) -> void:
	for p: Player in [a, d]:
		var key := "att_opt" if p == a else "def_opt"
		if human[p.team]:
			continue
		_duel[key] = opt(p, _duel[key]["type"])
	if human[a.team]:
		var seen := _hinted(_duel["def_opt"]["type"], ["tackle", "intercept", "block"])
		var best := opt(a, "dribble")
		var mate := _best_target(a)
		var p := opt(a, "pass")
		if mate and not is_offside(a, mate) and pass_risk(a, mate) < 0.35 and duel_chance(a, p, d, opt(d, seen)) > duel_chance(a, best, d, opt(d, seen)):
			best = p
			_duel["target"] = mate
		_duel["att_opt"] = best
	if human[d.team]:
		var seen := _hinted(_duel["att_opt"]["type"], ["dribble", "pass"])
		var t := opt(d, "tackle")
		var i := opt(d, "intercept")
		_duel["def_opt"] = i if d.yellow > 0 or duel_chance(a, opt(a, seen), d, i) < duel_chance(a, opt(a, seen), d, t) else t
	_duel["run"] = true
	_resolve_duel()


## L'indizio sull'avversario: quasi sempre vero.
func _hinted(truth: String, all: Array) -> String:
	return truth if rng.randf() < hint_truth else all[rng.randi() % all.size()]


func _begin_duel(a: Player, d: Player) -> void:
	a.face = (d.pos - a.pos).normalized() if a.pos != d.pos else a.face
	d.face = -a.face
	_duel = {"att": a, "def": d}
	if not human[a.team]:
		_duel["att_opt"] = _ai_attack(a, d)
	if not human[d.team]:
		_duel["def_opt"] = _ai_defend(a, d)
	if far_duel(a) and human[a.team] != human[d.team]:
		_run_duel(a, d)
		return
	if human[a.team]:
		var seen := _hinted(_duel["def_opt"]["type"], ["tackle", "intercept", "block"])
		var ops := _att_options(a, d, false)
		for o: Dictionary in ops:
			if o["type"] != "shot":
				o["chance"] = duel_chance(a, o, d, opt(d, seen))
		var wait := expected()
		_ask(a.team, "duel_att", a, d, ops, "%s: %s" % [d.short, HINT_DEF[seen] if wait == "" else "Ti ha studiato! Si aspetta un %s." % BASE_LABEL[wait].to_lower()])
	elif human[d.team]:
		var seen := _hinted(_duel["att_opt"]["type"], ["dribble", "pass", "shot"])
		var ops: Array = []
		for ty: String in ["tackle", "intercept", "block"]:
			ops.append(opt(d, ty))
		for ty: String in ["tackle", "intercept", "block"]:
			ops.append_array(_tech_opts(d, ty))
		for o: Dictionary in ops:
			if seen == "shot":
				o["chance"] = _block_chance(a, d, o) if o["type"] == "block" else 0.0
			else:
				o["chance"] = 1.0 - duel_chance(a, opt(a, seen), d, o)
			if o["type"] == "tackle":
				o["warn"] = "%s %d%%" % ["rigore" if in_area(a.pos, d.team) else "fallo", roundi(foul_risk(d, o) * 100)]
		_ask(d.team, "duel_def", d, a, ops, "%s: %s" % [a.short, HINT_ATT[seen]])
	else:
		_resolve_duel()


func _block_chance(a: Player, d: Player, o: Dictionary) -> float:
	return _odds(val(d, "blo") * 0.95 * o["mult"], val(a, "tir") * 1.1)


func _ai_attack(a: Player, d: Player) -> Dictionary:
	var dist := a.pos.distance_to(goal_of(a.team))
	var w := {"dribble": a.st["dri"] * 1.0, "pass": a.st["pas"] * 0.8, "onetwo": a.st["pas"] * 0.3, "shot": 0.0}
	if dist < 460.0:
		w["shot"] = a.st["tir"] * (1.6 if dist < 300.0 else 0.8)
	_lean(w, style[a.team].get("att", {}))
	var ty := _pick(w)
	if ty == "shot":
		return _ai_shot(a, false)
	return _ai_tech(a, ty, 0.45)


func _ai_defend(a: Player, d: Player) -> Dictionary:
	var dist := a.pos.distance_to(goal_of(a.team))
	var w := {"tackle": d.st["con"] * 1.0 + a.st["dri"] * 0.5, "intercept": d.st["int"] * 0.6 + a.st["pas"] * 0.3, "block": 0.0}
	if dist < 460.0:
		w["block"] = d.st["blo"] * 0.6 + a.st["tir"] * 0.6
	_lean(w, style[d.team].get("def", {}))
	if d.yellow > 0:
		w["tackle"] *= 0.45                 # ammonito: un altro giallo e va fuori
	var ad := float(style[d.team].get("adapt", 0.0))
	if ad > 0.0:
		for k: String in ANSWER:
			w[ANSWER[k]] *= 1.0 + ad * maxf(0.0, _habit(k) - 0.4)
	return _ai_tech(d, _pick(w), 0.5)


func _lean(w: Dictionary, k: Dictionary) -> void:
	for t: String in k:
		w[t] *= float(k[t])


## Quota (0-1) di una mossa tra quelle fatte di recente dal giocatore; sotto le cinque mosse non dice niente.
func _habit(k: String) -> float:
	var s: float = used["dribble"] + used["pass"] + used["shot"]
	return used[k] / s if s >= 3.5 else 0.0


func _note_move(ty: String) -> void:
	for k: String in used:
		used[k] *= 0.88
	used["pass" if ty == "onetwo" else ty] += 1.0


## La mossa che l'avversario si aspetta, o "" se non ti ha ancora capito.
func expected() -> String:
	if float(style[1].get("adapt", 0.0)) <= 0.0:
		return ""
	for k: String in used:
		if _habit(k) > 0.6:
			return k
	return ""


func _pick(w: Dictionary) -> String:
	var s := 0.0
	for k: String in w:
		s += w[k]
	var r := rng.randf() * s
	for k: String in w:
		r -= w[k]
		if r <= 0.0:
			return k
	return w.keys()[0]


func _tech_rate(p: Player) -> float:
	return ai_tech if p.team == 1 else 1.0


func _ai_tech(p: Player, ty: String, prob: float) -> Dictionary:
	var t := _tech_opts(p, ty).filter(func(o: Dictionary) -> bool: return o["enabled"])
	if not t.is_empty() and rng.randf() < prob * _tech_rate(p):
		return t[rng.randi() % t.size()]
	return opt(p, ty)


func _ai_shot(p: Player, air: bool) -> Dictionary:
	var t := _tech_opts(p, "shot", air).filter(func(o: Dictionary) -> bool: return o["enabled"])
	if not t.is_empty() and rng.randf() < 0.7 * _tech_rate(p):
		return t[rng.randi() % t.size()]
	var o := opt(p, "shot")
	if air:
		o["label"] = "Tiro al volo"
	return o


## Risposta a una decisione. target serve per i passaggi.
func choose(o: Dictionary, target: Player = null) -> void:
	if phase != Phase.DECIDE:
		return
	var d := decision
	decision = {}
	phase = Phase.RUN
	var p: Player = d["actor"]
	match d["kind"]:
		"duel_att":
			_duel["att_opt"] = o
			_note_move(o["type"])
			_duel["target"] = target
			_resolve_duel()
		"duel_def":
			_duel["def_opt"] = o
			_resolve_duel()
		"free", "aerial", "gk_ball", "freekick", "corner", "throwin":
			if o["type"] == "shot":
				_begin_shot(p, o, d["kind"] == "aerial", null)
			elif o["type"] == "pass":
				var k := pay(p, o)
				var corner: bool = d["kind"] == "corner"
				_launch_pass(p, target if target else (_throw_target(p) if d["kind"] == "throwin" else _best_target(p, corner)), o["mult"] * k, null, o, corner or d["kind"] == "throwin")
			else:
				_duel_cd = 0.3
		"keeper":
			_finish_shot(o)
		"pen_shoot", "pen_save":
			_pen_resolve(int(o["dir"]))


# ---------------------------------------------------------------- falli, punizioni, rigori, angoli, fuorigioco

## Rischio di fallo di un contrasto: cresce con la stanchezza e con le tecniche piu' dure.
func foul_risk(d: Player, o: Dictionary) -> float:
	if o["type"] != "tackle":
		return 0.0
	return float(style[d.team].get("rough", 0.0)) + 0.09 + 0.09 * (1.0 - d.fresh) + (0.05 if o["tech"] != "" else 0.0)


## Che cartellino merita il fallo: 0 niente, 1 giallo, 2 rosso. Il secondo giallo diventa rosso in _book.
func _card(a: Player, d: Player, o: Dictionary) -> int:
	var g := goal_of(a.team)
	var near := a.pos.distance_to(g) < 420.0
	var cover: Array = teams[d.team].slice(1).filter(func(q: Player) -> bool: return q != d and absf(q.pos.x - g.x) < absf(a.pos.x - g.x))
	if near and cover.is_empty():          # chiara occasione da gol; in area basta gia' il rigore
		return 2 if rng.randf() < 0.4 and not in_area(a.pos, d.team) else 1
	var k := 0.2 + float(style[d.team].get("rough", 0.0)) * 1.5
	k += 0.12 if o.get("tech", "") != "" else 0.0
	k += 0.15 if near else 0.0
	k *= 0.6 if d.yellow > 0 else 1.0      # chi e' gia' ammonito sta piu' attento
	return 1 if rng.randf() < k else 0


## Annota il cartellino e, se serve, manda fuori il giocatore. Restituisce quello mostrato davvero.
func _book(d: Player, card: int) -> int:
	if card == 0:
		return 0
	if card == 1:
		d.yellow += 1
		stats["yellow"][d.team] += 1
		if d.yellow < 2:
			return 1
	if teams[d.team].size() <= MIN_TEAM or d.role == "GK":
		d.yellow = 1
		return 1
	stats["red"][d.team] += 1
	teams[d.team].erase(d)
	sent[d.team].append(d)
	_renumber(d.team)
	if active_def == d:
		active_def = null
	return 2


## In dieci: i posti restano in ordine, senza buchi.
func _renumber(t: int) -> void:
	for i in teams[t].size():
		teams[t][i].idx = i


## Il punto e' nell'area difesa dalla squadra t?
func in_area(at: Vector2, t: int) -> bool:
	return absf(at.x - goal_of(1 - t).x) < AREA.x and absf(at.y - H / 2) < AREA.y


func _foul(a: Player, d: Player, o := {}) -> void:
	fed = ["", ""]
	stats["fouls"][d.team] += 1
	var pen := in_area(a.pos, d.team)
	var had := d.yellow
	var card := _book(d, _card(a, d, o))
	_emit("foul", {"att": a, "def": d, "pen": pen, "card": card, "second": card == 2 and had > 0})
	for tm in 2:
		for p: Player in teams[tm]:
			p.stun = 0.0
	if pen:
		_penalty(a.team)
	else:
		_free_kick(a.team, a.pos)


func _best_at(t: int, stat: String) -> Player:
	var best: Player = teams[t][1]
	for p: Player in teams[t].slice(1):
		if p.st[stat] > best.st[stat]:
			best = p
	return best


## Chi ha il tiro da terra piu' forte, contando le tecniche che puo' usare adesso.
func _best_shooter(t: int) -> Player:
	var best: Player
	var bv := -1.0
	for p: Player in teams[t].slice(1):
		var k := 1.0
		for o: Dictionary in _tech_opts(p, "shot"):
			if o["enabled"]:
				k = maxf(k, o["mult"])
		if val(p, "tir") * k > bv:
			bv = val(p, "tir") * k
			best = p
	return best


func _free_kick(t: int, at: Vector2) -> void:
	var g := goal_of(t)
	at = at.clamp(Vector2(20, 20), Vector2(W - 20, H - 20))
	var near := at.distance_to(g) < 430.0
	var p := _best_shooter(t) if near else _best_at(t, "pas")
	p.pos = at
	p.face = (g - at).normalized()
	var foes: Array = teams[1 - t].slice(1)
	for o: Player in foes:                     # distanza regolamentare
		var v := o.pos - at
		if v.length() < 100.0:
			o.pos = at + (v.normalized() if v.length() > 1.0 else p.face) * 100.0
	if near:                                   # barriera
		foes.sort_custom(func(a: Player, b: Player) -> bool: return a.pos.distance_squared_to(at) < b.pos.distance_squared_to(at))
		for i in 2:
			foes[i].pos = at + p.face * 100.0 + p.face.orthogonal() * (13.0 if i == 0 else -13.0)
	_place_inside()
	_give(p)
	phase = Phase.RUN
	_duel_cd = 1.8
	if human[t]:
		_ask(t, "freekick", p, keeper(1 - t), _att_options(p, null, false, true), "Calcio di punizione! Che fai?")
	elif near and rng.randf() < 0.65:
		_begin_shot(p, _ai_shot(p, false), false, null)
	else:
		_ai_pass(p, true)


func _place_inside() -> void:
	for tm in 2:
		for q: Player in teams[tm]:
			q.pos = q.pos.clamp(Vector2(4, 4), Vector2(W - 4, H - 4))


## Angolo per la squadra t: i piu' pericolosi vanno in area, i difensori li marcano.
func _corner(t: int, y: float) -> void:
	stats["corners"][t] += 1
	_emit("corner", {"team": t})
	var g := goal_of(t)
	var back := -dir_of(t)
	var side := -1.0 if y < H / 2 else 1.0
	var p := _best_at(t, "pas")
	p.pos = Vector2(g.x + back * 6.0, H / 2 + side * (H / 2 - 6.0))
	var inside: Array = teams[t].slice(1).filter(func(q: Player) -> bool: return q != p)
	inside.sort_custom(func(a: Player, b: Player) -> bool: return a.st["tir"] > b.st["tir"])
	var marks: Array = teams[1 - t].slice(1)
	marks.sort_custom(func(a: Player, b: Player) -> bool: return a.st["blo"] + a.st["int"] > b.st["blo"] + b.st["int"])
	var spots := [Vector2(95, 75), Vector2(120, -15), Vector2(105, -100), Vector2(215, 25)]
	for i in 4:
		var at := Vector2(g.x + back * spots[i].x, H / 2 + side * spots[i].y) + Vector2(rng.randf_range(-14, 14), rng.randf_range(-14, 14))
		inside[i].pos = at
		marks[i].pos = at + Vector2(-back * 24.0, rng.randf_range(-22, 22))
	keeper(1 - t).pos = Vector2(g.x + back * 22.0, H / 2)
	for tm in 2:
		for q: Player in teams[tm]:
			q.stun = 0.0
	_place_inside()
	_give(p)
	p.face = (g - p.pos).normalized()
	phase = Phase.RUN
	if human[t]:
		var o := opt(p, "pass")
		o["label"] = "Cross"
		_ask(t, "corner", p, null, [o] + _tech_opts(p, "pass"), "Calcio d'angolo: scegli chi cercare in area.")
	else:
		var o := _ai_tech(p, "pass", 0.4)
		_launch_pass(p, _best_target(p, true), o["mult"] * pay(p, o), null, o, true)


## Rimessa laterale per la squadra t nel punto in cui il pallone e' uscito.
func _throw_in(t: int, at: Vector2) -> void:
	stats["throws"][t] += 1
	_emit("throwin", {"team": t})
	var spot := Vector2(clampf(at.x, 40.0, W - 40.0), 5.0 if at.y < H / 2 else H - 5.0)
	var mates: Array = teams[t].slice(1)
	mates.sort_custom(func(a: Player, b: Player) -> bool: return a.pos.distance_squared_to(spot) < b.pos.distance_squared_to(spot))
	var p: Player = mates[0]
	p.pos = spot
	var into := 1.0 if at.y < H / 2 else -1.0
	for i in 2:                                # due compagni vengono incontro
		mates[i + 1].pos = spot + Vector2(dir_of(t) * (110.0 if i == 0 else -70.0), into * (95.0 + 60.0 * i))
	for tm in 2:
		for q: Player in teams[tm]:
			q.stun = 0.0
	for o: Player in teams[1 - t].slice(1):    # nessuno addosso a chi rimette
		if o.pos.distance_to(spot) < 70.0:
			o.pos = spot + Vector2(rng.randf_range(-50, 50), into * 80.0)
	_place_inside()
	_give(p)
	p.face = Vector2(0, into)
	phase = Phase.RUN
	_duel_cd = 1.4
	var o := opt(p, "pass")
	o["label"] = "Rimessa"
	o["cost"] = 0
	if human[t]:
		_ask(t, "throwin", p, null, [o], "Rimessa laterale: a chi la dai?")
	else:
		_launch_pass(p, _throw_target(p), 1.0, null, o, true)


## A portata di mano, il compagno che rischia di meno e che fa guadagnare campo.
func _throw_target(p: Player) -> Player:
	var best: Player
	var bs := -1e9
	for q: Player in teams[p.team].slice(1):
		if q == p or q.pos.distance_to(p.pos) > THROW:
			continue
		var s := (q.pos.x - p.pos.x) * dir_of(p.team) * 0.3 - pass_risk(p, q) * 300.0 + rng.randf() * 40.0
		if s > bs:
			bs = s
			best = q
	return best


## Linea del fuorigioco per chi attacca con la squadra t, in distanza dalla propria porta:
## il penultimo avversario, mai prima della meta' campo.
func offside_line(t: int) -> float:
	var first := 0.0
	var second := 0.0
	for o: Player in teams[1 - t]:
		var x := o.pos.x if t == 0 else W - o.pos.x
		if x > first:
			second = first
			first = x
		elif x > second:
			second = x
	return maxf(second, W / 2)


func is_offside(from: Player, to: Player) -> bool:
	var x := to.pos.x if to.team == 0 else W - to.pos.x
	var b := from.pos.x if to.team == 0 else W - from.pos.x
	return x > maxf(offside_line(to.team), b) + 1.0


func _offside(from: Player, to: Player) -> void:
	stats["offsides"][to.team] += 1
	_emit("offside", {"p": to, "from": from})
	var best: Player
	for o: Player in teams[1 - to.team].slice(1):
		o.stun = 0.0
		if best == null or o.pos.distance_to(to.pos) < best.pos.distance_to(to.pos):
			best = o
	best.pos = to.pos
	to.pos.x = clampf(to.pos.x - dir_of(to.team) * 110.0, 4, W - 4)
	_give(best)
	phase = Phase.RUN
	_duel_cd = 1.8


func _resolve_duel() -> void:
	var a: Player = _duel["att"]
	var d: Player = _duel["def"]
	var ao: Dictionary = _duel["att_opt"]
	var dop: Dictionary = _duel["def_opt"]
	var target: Player = _duel.get("target")
	var run: bool = _duel.get("run", false)
	_duel = {}
	_duel_cd = 2.4
	var ka := pay(a, ao)
	var kd := pay(d, dop)
	if ao["type"] == "shot":
		_emit("duel", {"att": a, "def": d, "ao": ao, "dop": dop, "win": true, "shot": true})
		_begin_shot(a, ao, false, d if dop["type"] == "block" else null, dop["mult"] * kd, ka)
		if dop["type"] != "block":
			d.stun = 1.0
		return
	var chance := duel_chance(a, {"type": ao["type"], "mult": ao["mult"] * ka}, d, {"type": dop["type"], "mult": dop["mult"] * kd})
	var win := rng.randf() < chance
	_flow(a.team if win else d.team, "duel")
	if (ao if win else dop)["tech"] != "":
		_flow(a.team if win else d.team, "tech")
	if ao["type"] == "onetwo":
		target = _partner(a)
	elif ao["type"] == "pass" and target == null:
		target = _best_target(a)
	_emit("duel", {"att": a, "def": d, "ao": ao, "dop": dop, "win": win, "shot": false, "target": target, "run": run})
	if rng.randf() < foul_risk(d, dop):
		_foul(a, d, dop)
		return
	if not win and dop["type"] != "block" and minf(a.pos.y, H - a.pos.y) < SIDE and rng.randf() < 0.45:
		_throw_in(a.team, a.pos)           # il difensore la tocca, ma il pallone esce
		return
	if win:
		a.duels += 1
		d.stun = 1.7
		match ao["type"]:
			"dribble":
				a.pos += Vector2(dir_of(a.team), 0) * 34.0
				ball = a.pos
			"onetwo":
				a.pos += Vector2(dir_of(a.team) * 105.0, 0)
				a.pos = a.pos.clamp(Vector2(20, 20), Vector2(W - 60, H - 20))
				ball = a.pos
			"pass":
				_launch_pass(a, target, ao["mult"] * ka, d, ao)
	else:
		d.duels += 1
		a.stun = 1.5
		d.pos = a.pos + (d.pos - a.pos) * 0.4
		_give(d)
		_duel_cd = 2.0


# ---------------------------------------------------------------- passaggi

func _partner(p: Player) -> Player:
	var best: Player
	var bd := 1e9
	for q: Player in teams[p.team]:
		if q != p and q.role != "GK" and q.pos.distance_to(p.pos) < bd:
			bd = q.pos.distance_to(p.pos)
			best = q
	return best


## Rischio (0-1) che il passaggio venga intercettato.
func pass_risk(p: Player, to: Player, mult := 1.0, skip: Player = null) -> float:
	var ok := 1.0
	for o: Player in teams[1 - p.team]:
		if o == skip or o.stun > 0.0 or o.role == "GK":
			continue
		ok *= 1.0 - _cut(p, to, o, mult)
	return 1.0 - ok


func _cut(p: Player, to: Player, o: Player, mult: float) -> float:
	var ab := to.pos - p.pos
	var l := ab.length()
	if l < 1.0:
		return 0.0
	var t := (o.pos - p.pos).dot(ab) / (l * l)
	if t < 0.08 or t > 1.02:
		return 0.0
	var off := (o.pos - (p.pos + ab * t)).length()
	var reach := 24.0 + 26.0 * t * minf(1.0, l / 500.0)
	if off > reach:
		return 0.0
	return 0.62 * _odds(val(o, "int"), val(p, "pas") * mult, 2.0) * (1.0 - off / reach * 0.6)


func _best_target(p: Player, corner := false) -> Player:
	var best: Player
	var bs := -1e9
	for q: Player in teams[p.team]:
		if q == p or q.role == "GK":
			continue
		var l := q.pos.distance_to(p.pos)
		var gain := (q.pos.x - p.pos.x) * dir_of(p.team)
		var s := gain * 0.45 - pass_risk(p, q) * 420.0 - absf(l - 220.0) * 0.45 + rng.randf() * 90.0
		if q.pos.distance_to(goal_of(p.team)) < BOX:
			s += 90.0
		if corner:
			s = rng.randf() * 60.0 - pass_risk(p, q) * 200.0 - (0.0 if q.pos.distance_to(goal_of(p.team)) < BOX else 500.0)
		elif is_offside(p, q) and (human[p.team] or rng.randf() < 0.6):       # l'avversario a volte sbaglia i tempi
			s -= 900.0
		if s > bs:
			bs = s
			best = q
	return best


func _ai_pass(p: Player, force: bool) -> void:
	var t := _best_target(p)
	if t == null or (not force and pass_risk(p, t) > 0.4):
		return
	var o := opt(p, "pass")
	_launch_pass(p, t, pay(p, o), null, o)


func _launch_pass(p: Player, to: Player, mult: float, skip: Player, o: Dictionary, corner := false) -> void:
	if not corner and is_offside(p, to):
		_offside(p, to)
		return
	if p.role == "GK":
		mult *= 1.5
	var cut: Player
	var cutters: Array = teams[1 - p.team].filter(func(q: Player) -> bool: return q != skip and q.stun <= 0.0 and q.role != "GK")
	cutters.sort_custom(func(a: Player, b: Player) -> bool: return a.pos.distance_squared_to(p.pos) < b.pos.distance_squared_to(p.pos))
	for q: Player in cutters:
		if rng.randf() < _cut(p, to, q, mult):
			cut = q
			break
	var dest := cut if cut else to
	var b := dest.pos
	if cut == null:
		b += Vector2(dir_of(p.team) * 26.0, 0)
		b = b.clamp(Vector2(20, 20), Vector2(W - 20, H - 20))
	var l := p.pos.distance_to(b)
	_flight = {"a": p.pos, "b": b, "t": 0.0, "dur": maxf(0.3, l / (430.0 + 60.0 * mult)), "arc": minf(60.0, l * 0.12), "to": dest, "team": p.team, "kind": "pass", "by": p.id}
	phase = Phase.FLIGHT
	carrier = null
	p.stun = 0.3
	_emit("pass", {"from": p, "to": to, "cut": cut, "opt": o})


# ---------------------------------------------------------------- tiri

func _blockers(p: Player, skip: Player) -> Array:
	var g := goal_of(p.team)
	var ab := g - p.pos
	var l := ab.length()
	var out: Array = []
	for o: Player in teams[1 - p.team]:
		if o == skip or o.stun > 0.0 or o.role == "GK":
			continue
		var t := (o.pos - p.pos).dot(ab) / maxf(1.0, l * l)
		if t > 0.05 and t < 0.92 and (o.pos - (p.pos + ab * t)).length() < 30.0:
			out.append(o)
	out.sort_custom(func(a: Player, b: Player) -> bool: return a.pos.distance_squared_to(p.pos) < b.pos.distance_squared_to(p.pos))
	return out.slice(0, 2)


func _begin_shot(p: Player, o: Dictionary, aerial: bool, active: Player, active_mult := 1.0, paid := -1.0) -> void:
	var k := paid if paid > 0.0 else pay(p, o)
	shots[p.team] += 1
	var dist := p.pos.distance_to(goal_of(p.team))
	var pw: float = val(p, "tir") * o["mult"] * k * _dist_factor(dist) * (1.12 if aerial else 1.0) * rng.randf_range(0.94, 1.06)
	var bl: Array = []
	var list := _blockers(p, active)
	if active:
		list.push_front(active)
	var stopped: Player
	for b: Player in list:
		var bv: float = val(b, "blo") * (0.95 * active_mult if b == active else 0.55)
		var hit := rng.randf() < _odds(bv, pw)
		bl.append({"p": b, "stop": hit})
		b.stun = 1.4
		if hit:
			stopped = b
			_flow(b.team, "block")
			b.duels += 1
			break
		pw *= 0.86 if b == active else 0.93
	p.stun = 0.6
	carrier = null
	_shot = {"p": p, "o": o, "pw": pw, "aerial": aerial}
	_emit("shot", {"p": p, "o": o, "aerial": aerial, "blockers": bl, "stopped": stopped, "dist": dist})
	if stopped:
		_shot = {}
		if dist < 330.0 and rng.randf() < 0.35:
			_corner(p.team, stopped.pos.y)
		else:
			_loose(stopped.pos, 60.0)
		return
	var gk := keeper(1 - p.team)
	if human[gk.team]:
		var c := opt(gk, "save")
		c["label"] = "Presa"
		var r := opt(gk, "save")
		r["label"] = "Respinta"
		r["punch"] = true
		r["mult"] = 1.14
		r["cost"] = 6
		var ops: Array = [c, r]
		ops.append_array(_tech_opts(gk, "save"))
		for q: Dictionary in ops:
			q["chance"] = _odds(_save_value(gk, q["mult"]), pw, 4.0)
		_ask(gk.team, "keeper", gk, p, ops, "%s tira! Come pari?" % p.short)
	else:
		var t := _tech_opts(gk, "save").filter(func(q: Dictionary) -> bool: return q["enabled"])
		var c := opt(gk, "save")
		if not t.is_empty() and pw > gk.st["par"] * 0.8 and rng.randf() < 0.75 * _tech_rate(gk):
			c = t[rng.randi() % t.size()]
		elif rng.randf() < 0.5:
			c["punch"] = true
			c["mult"] = 1.14
		_finish_shot(c)


func _finish_shot(ko: Dictionary) -> void:
	var p: Player = _shot["p"]
	var pw: float = _shot["pw"]
	var o: Dictionary = _shot["o"]
	var air: bool = _shot["aerial"]
	_shot = {}
	var gk := keeper(1 - p.team)
	var v := _save_value(gk, ko["mult"])
	pay(gk, ko)
	gk.gp = maxf(0.0, gk.gp - minf(14.0, pw * 0.14))       # parare stanca
	var saved := rng.randf() < _odds(v, pw, 4.0)
	var res := "goal"
	if saved:
		gk.saves += 1
		_flow(gk.team, "save")
		if gk.team == 0 and ko["tech"] != "":
			feats["glove"] += 1
		res = "punch" if ko.get("punch", false) else "catch"
	_emit("save", {"p": p, "o": o, "gk": gk, "ko": ko, "result": res})
	if res == "goal":
		score[p.team] += 1
		_flow(p.team, "goal")
		_flow(1 - p.team, "hurt")
		p.goals += 1
		if p.team == 0:
			feats["tech"] += int(o["tech"] != "")
			feats["air"] += int(air)
			feats["early"] += int(half == 1)
		var mate := by_id(p.team, fed[1]) if fed[0] == p.id else null
		if mate:
			mate.assists += 1
		_emit("goal", {"p": p, "team": p.team, "minute": int(clock) + 1, "assist": mate})
		_restart(1 - p.team)
	elif res == "catch":
		_give(gk)
		phase = Phase.RUN
	elif rng.randf() < 0.5:
		_corner(p.team, p.pos.y)
	else:
		_loose(gk.pos + Vector2(dir_of(gk.team) * rng.randf_range(90, 190), rng.randf_range(-190, 190)), 20.0)


func _loose(at: Vector2, spread: float) -> void:
	var b := at + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))
	b = b.clamp(Vector2(30, 30), Vector2(W - 30, H - 30))
	_flight = {"a": at, "b": b, "t": 0.0, "dur": 0.55, "arc": 40.0, "to": null, "team": 0 if at.x < W / 2 else 1, "kind": "loose"}
	ball = at
	carrier = null
	phase = Phase.FLIGHT


# ---------------------------------------------------------------- fine tempo e rigori

func _end_half() -> void:
	if half == 1:
		half = 2
		clock = 45.0
		for tm in 2:
			for p: Player in teams[tm]:
				p.gp = minf(p.gp_max, p.gp + p.gp_max * 0.4)
				p.fresh = minf(1.0, p.fresh + 0.1)
		_emit("halftime")
		_kickoff(1)
		return
	clock = 90.0
	if knockout and score[0] == score[1]:
		_emit("penalties")
		pens = {"n": [0, 0], "s": [0, 0], "turn": 0, "log": [[], []]}
		_pen_ask()
		return
	phase = Phase.DONE
	_emit("end")


func _pen_taker(t: int) -> Player:
	var l: Array = teams[t].slice(1)
	l.sort_custom(func(a: Player, b: Player) -> bool: return a.st["tir"] > b.st["tir"])
	return l[pens["n"][t] % l.size()]


func _pen_ask() -> void:
	_pen_prompt(pens["turn"], _pen_taker(pens["turn"]), false)


## Rigore durante la partita: tira il migliore in campo.
func _penalty(t: int) -> void:
	var p := _best_at(t, "tir")
	p.pos = goal_of(t) - Vector2(dir_of(t) * 170.0, 0)
	keeper(1 - t).pos = goal_of(t) - Vector2(dir_of(t) * 10.0, 0)
	for tm in 2:                               # gli altri fuori dall'area
		for q: Player in teams[tm].slice(1):
			if q != p and in_area(q.pos, 1 - t):
				q.pos.x = goal_of(t).x - dir_of(t) * (AREA.x + rng.randf_range(12, 60))
	_give(p)
	shots[t] += 1
	_pen_prompt(t, p, true)


func _pen_prompt(t: int, p: Player, game: bool) -> void:
	var gk := keeper(1 - t)
	_pk = {"t": t, "p": p, "game": game, "ai_dir": rng.randi() % 3}
	var seen: int = _pk["ai_dir"] if rng.randf() < 0.6 else rng.randi() % 3
	var w: String = ["a sinistra", "al centro", "a destra"][seen]
	var ops: Array = []
	for i in 3:
		ops.append({"type": "pen", "tech": "", "label": ["Sinistra", "Centro", "Destra"][i], "dir": i, "cost": 0, "mult": 1.0, "enabled": true})
	if human[t]:
		_ask(t, "pen_shoot", p, gk, ops, "%s sembra sbilanciarsi %s." % [gk.short, w])
	elif human[1 - t]:
		_ask(1 - t, "pen_save", gk, p, ops, "%s guarda %s..." % [p.short, w])
	else:
		_pen_resolve(rng.randi() % 3)


func _pen_resolve(dir: int) -> void:
	var t: int = _pk["t"]
	var p: Player = _pk["p"]
	var gk := keeper(1 - t)
	var same: bool = dir == _pk["ai_dir"]
	var pr := 0.95 if not same else 0.55 * _odds(p.st["tir"], gk.st["par"], 2.0)
	var ok := rng.randf() < pr
	var shot_dir: int = dir if human[t] else _pk["ai_dir"]
	var gk_dir: int = _pk["ai_dir"] if human[t] else dir
	_emit("pen", {"p": p, "gk": gk, "ok": ok, "team": t, "shot_dir": shot_dir, "gk_dir": gk_dir})
	if _pk["game"]:
		phase = Phase.RUN
		if ok:
			score[t] += 1
			p.goals += 1
			if t == 0:
				feats["early"] += int(half == 1)
			_emit("goal", {"p": p, "team": t, "minute": int(clock) + 1})
			_restart(1 - t)
			return
		if same:
			gk.saves += 1
			if rng.randf() < 0.4:
				_corner(t, H if shot_dir == 2 else 0.0)
				return
		_give(gk)
		return
	pens["n"][t] += 1
	if ok:
		pens["s"][t] += 1
	(pens["log"][t] as Array).append(ok)
	pens["turn"] = 1 - t
	var n: Array = pens["n"]
	var s: Array = pens["s"]
	var over := false
	if n[0] <= 5 and n[1] <= 5:
		over = s[0] > s[1] + (5 - n[1]) or s[1] > s[0] + (5 - n[0])
	if n[0] >= 5 and n[0] == n[1] and s[0] != s[1]:
		over = true
	if over:
		phase = Phase.DONE
		_emit("end")
	else:
		_pen_ask()


func winner() -> int:      # -1 pareggio
	if score[0] != score[1]:
		return 0 if score[0] > score[1] else 1
	if not pens.is_empty() and pens["s"][0] != pens["s"][1]:
		return 0 if pens["s"][0] > pens["s"][1] else 1
	return -1
