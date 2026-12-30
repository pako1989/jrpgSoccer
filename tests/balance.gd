extends SceneTree
## Simula le partite della storia con un giocatore medio e stampa le medie per difficolta'.
## godot --headless --path . --script res://tests/balance.gd -- [squadra...] [coppa=capitolo:livello] [n=24] [caso=0.25] [negozio]
## Il giocatore medio segue le percentuali mostrate, tranne una quota di scelte a caso.

const ALL := ["tiro_cometa", "cometa_gemella", "supernova"]
const NAZ := ALL + ["cometa_due_mari"]
## I titolari piu' probabili dopo le convocazioni.
const BEST := {6: "lara", 8: "edda", 10: "tancredi", 4: "saverio"}
const ROWS := [["molo", 2, 1, []], ["tigri", 5, 4, ["tiro_cometa"]], ["lago", 7, 7, ["tiro_cometa", "cometa_gemella"]],
	["volpi", 9, 10, ["tiro_cometa", "cometa_gemella"]], ["falco", 12, 13, ["tiro_cometa", "cometa_gemella", "supernova"]],
	["tori", 16, 16, ALL], ["lupi", 19, 19, ALL], ["draghi", 21, 22, ALL], ["giaguari", 24, 25, ALL], ["eclissi", 25, 27, ALL + ["cometa_due_mari"]],
	["eclissi", 28, 29, NAZ], ["corallo", 30, 31, NAZ], ["kamari", 32, 33, NAZ + ["zanna_mare"]],
	["albione", 34, 35, NAZ + ["zanna_mare", "volpe_ghiaccio"]], ["auravia", 36, 37, NAZ + ["zanna_mare", "volpe_ghiaccio", "muro_due_mari"]],
	["sogno", 38, 39, NAZ + ["zanna_mare", "volpe_ghiaccio", "muro_due_mari"]]]
var luck := RandomNumberGenerator.new()
var gear := false             # con "negozio" spende le monete delle vittorie precedenti
var tactic := "equilibrio"    # con "tattica=nome"
var season := 1              # con "stagione=n": storia ricominciata, tutti al livello 39
var sky := "sereno"           # con "meteo=nome"
var dashes := true           # "piano" = senza scatti
var on_run := false           # "corsa" = duelli lontani dalle porte senza fermarsi
var quick := false            # "rapido" = passa spesso al volo a chi e' libero
var timing := true           # "fermo" = senza tocchi a tempo
var daily := ""               # con "sfida=regola": partita della sfida del giorno, al livello che avrebbe
var sloppy := 0.25            # quota di scelte a caso


func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	var db: Node = root.get_node("DB")
	var setup: GDScript = load("res://scripts/match_setup.gd")
	var sim_s: GDScript = load("res://scripts/match_sim.gd")
	var n := 24
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("caso="):
			sloppy = float(a.substr(5))
		elif a.begins_with("stagione="):
			season = int(a.substr(9))
		elif a.begins_with("meteo="):
			sky = a.substr(6)
		elif a == "piano":
			dashes = false
		elif a == "rapido":
			quick = true
		elif a == "corsa":
			on_run = true
		elif a == "fermo":
			timing = false
		elif a.begins_with("sfida="):
			daily = a.substr(6)
		elif a.begins_with("tattica="):
			tactic = a.substr(8)
		elif a.begins_with("coppa="):
			await cups(game, db, setup, sim_s, int(a.substr(6).get_slice(":", 0)), int(a.get_slice(":", 1)), n)
			quit()
			return
		elif a == "negozio":
			gear = true
		else:
			only.append(a)
	for r in ROWS.size():
		var row: Array = ROWS[r]
		if not only.is_empty() and not row[0] in only:
			continue
		game.new_game()
		game.flags["riccardo"] = 1
		game.tactic = tactic
		game.chapter = r
		if game.national():
			game.fx_apply(["!flag:toni", "!flag:tancredi", "!flag:edda", "!flag:lara", "!flag:saverio"])
			for i: int in BEST:
				game.order[i] = BEST[i]
		for id: String in game.roster:
			game.roster[id]["lv"] = row[2]
			game.roster[id]["techs"] = db.techs_at(id, row[2])
			for t: String in db.techs:      # usi credibili a quel punto della storia
				game.roster[id]["uses"][t] = r * 3
		for t: String in row[3]:
			game.learn(t)
		if season > 1:
			game.season = season
			for id: String in game.roster:
				game.roster[id]["lv"] = 39
				game.roster[id]["techs"] = db.techs_at(id, 39)
				for t: String in db.techs:
					game.roster[id]["uses"][t] = 30
			for t: String in ROWS[14][3]:
				game.learn(t)
			row = [row[0], game.rival_level(db.chapters[r]) if r < 15 else 39]
		if gear:
			shop(game, db, r)
		for diff in 3:
			game.options["difficulty"] = diff
			var g := [0, 0]
			var s := [0, 0]
			var w := [0, 0, 0]
			var ev := {}
			for i in n:
				luck.seed = i + 1
				var m: Object = sim_s.new()
				m.hint_truth = setup.difficulty()["hint"]
				m.ai_tech = setup.difficulty()["tech"]
				m.knockout = r > 0
				m.setup(setup.ours(), setup.enemy(row[0], row[1], game.foe_boost(row[0])), i + 1)
				m.set_weather(sky)
				if daily != "":
					var d: GDScript = load("res://scripts/daily.gd")
					m.knockout = daily in ["golden", "rigori"]
					m.setup(setup.ours(), setup.enemy(row[0], d.level(), load("res://scripts/cup.gd").even(row[0]) * (1.1 if daily == "giganti" else 1.0)), i + 1)
					m.play_by(daily)
				play(m, ev)
				for k in 2:
					g[k] += m.score[k]
					s[k] += m.shots[k]
				w[m.winner() if m.winner() >= 0 else 2] += 1
			print("%-6s %-9s gol %.1f-%.1f tiri %.1f-%.1f  vinte %d%%  V/S/P %s" % [row[0], setup.DIFF_NAMES[diff], g[0] / float(n), g[1] / float(n), s[0] / float(n), s[1] / float(n), 100 * w[0] / n, w])
			print("       a partita: duelli %.1f di corsa %.1f passaggi %.1f falli %.1f rigori %.2f angoli %.1f fuorigioco %.1f gialli %.2f rossi %.2f rimesse %.1f" % ["duel", "corsa", "pass", "foul", "rigore", "corner", "offside", "giallo", "rosso", "throwin"].map(func(x: String) -> float: return ev.get(x, 0) / float(n)))
	quit()


## Compra come un giocatore sensato: per ogni titolare l'oggetto migliore che si puo' permettere.
func shop(game: Node, db: Node, r: int) -> void:
	game.coins = 200
	for i in r:
		game.coins += game.match_coins(ROWS[i][1], true, false, 3)
	var best := {"GK": ["par", "gri"], "DF": ["con", "int", "blo"], "MF": ["pas", "dri", "con"], "FW": ["tir", "dri", "vel"]}
	for slot: String in ["scarpe", "difesa", "fortuna"]:
		for id: String in ["leo", "nico", "dario", "mira", "bruno", "gemma", "elia", "pietro", "omar", "tino", "sandro"]:
			var pick_ := ""
			var bv := 0.0
			for it: String in db.items:
				var d: Dictionary = db.items[it]
				if d["slot"] != slot or r < int(d["ch"]) or int(d["price"]) > game.coins or not game.can_wear(id, it):
					continue
				var v := 0.0
				for s: String in d["bonus"]:
					v += d["bonus"][s] * (1.0 if s in best[db.people[id]["role"]] else 0.2) * (0.3 if s == "gri" else 1.0)
				if v > bv:
					bv = v
					pick_ = it
			if pick_ != "" and game.buy(pick_):
				game.wear(id, pick_)
	print("  oggetti indossati %d, monete rimaste %d" % [game.gear.values().map(func(g: Dictionary) -> int: return g.size()).reduce(func(a: int, b: int) -> int: return a + b, 0), game.coins])


func play(m: Object, ev: Dictionary) -> void:
	var half := 1
	m.on_run = on_run
	while m.phase != 3:
		if m.phase == 2:
			var o := pick(m.decision)
			if o["type"] in ["shot", "save"] and not m.decision["kind"] in ["pen_shoot", "pen_save"]:      # tocco a tempo: un terzo perfetti, un terzo buoni
				o["mult"] *= [1.0, 1.05, 1.12][luck.randi() % 3] if timing else 1.0
			m.choose(o)
			count(m, ev)
			continue
		m.tick(1.0 / 20.0)
		if dashes and m.can_dash(0) and luck.randf() < 0.1:
			m.start_dash(0)
		if quick and m.can_command() and luck.randf() < 0.06:
			var to: Object = m._best_target(m.carrier)
			if to and m.pass_risk(m.carrier, to, m.quick_mult()) < 0.2:
				m.quick_pass(to)
		if m.can_surge(0) and m.carrier and m.carrier.team == 0:      # come un giocatore attento: si parte con il pallone
			m.start_surge(0)
		if m.can_command() and m.carrier.pos.distance_to(m.goal_of(0)) < 260.0 and luck.randf() < 0.05:
			m.open_command()
		if m.half > half and m.phase == 0:
			half = 2
			rest(m)
		count(m, ev)


func count(m: Object, ev: Dictionary) -> void:
	for e: Dictionary in m.events:
		var k: String = e["type"]
		if k == "foul" and e["pen"]:
			k = "rigore"
		if e["type"] == "foul" and e["card"] > 0:
			var c: String = "giallo" if e["card"] == 1 else "rosso"
			ev[c] = int(ev.get(c, 0)) + 1
		ev[k] = int(ev.get(k, 0)) + 1
		if e.get("run", false):
			ev["corsa"] = int(ev.get("corsa", 0)) + 1
	m.events.clear()


func pick(d: Dictionary) -> Dictionary:
	var en: Array = d["options"].filter(func(o: Dictionary) -> bool: return o["enabled"] and o["type"] != "cancel")
	if d["kind"] in ["pen_shoot", "pen_save"] or luck.randf() < sloppy:
		return en[luck.randi() % en.size()]
	var best: Dictionary = en[0]
	var bs := -1.0
	for o: Dictionary in en:
		var c: float = o.get("chance", 0.3)
		if o["type"] == "shot":
			c *= 1.6                # un gol vale piu' di un duello vinto
		if c > bs:
			bs = c
			best = o
	return best


## All'intervallo escono i piu' stanchi, se c'e' una riserva dello stesso ruolo.
func rest(m: Object) -> void:
	for b: Object in m.bench[0].duplicate():
		var tired: Object = null
		for p: Object in m.teams[0]:
			if p.role == b.role and p.role != "GK" and p.id != "leo" and (tired == null or p.fresh < tired.fresh):
				tired = p
		if tired:
			m.substitute(tired, b)


## Coppa della Cometa a Normale: quante coppe si vincono per stella, e dove ci si ferma.
func cups(game: Node, db: Node, setup: GDScript, sim_s: GDScript, ch: int, lv: int, n: int) -> void:
	var cup: GDScript = load("res://scripts/cup.gd")
	game.new_game()
	game.flags["riccardo"] = 1
	game.chapter = ch
	if game.national():
		game.fx_apply(["!flag:toni", "!flag:tancredi", "!flag:edda", "!flag:lara", "!flag:saverio"])
		for i: int in BEST:
			game.order[i] = BEST[i]
	for id: String in game.roster:
		game.roster[id]["lv"] = lv
		game.roster[id]["techs"] = db.techs_at(id, lv)
	for t: String in ROWS[mini(ch, ROWS.size() - 1)][3]:
		game.learn(t)
	for star: int in [1, 3, 5, 8]:
		var stop := [0, 0, 0, 0]
		var rng := RandomNumberGenerator.new()
		for i in n:
			rng.seed = i + 1
			luck.seed = i + 1
			cup.start(star, rng)
			var res := "avanti"
			while res == "avanti":
				var team: String = cup.rival()
				var m: Object = sim_s.new()
				m.hint_truth = setup.difficulty()["hint"]
				m.ai_tech = setup.difficulty()["tech"]
				m.knockout = true
				m.setup(cup.boost(setup.ours(team)), setup.enemy(team, cup.level(), cup.even(team)), i + 1)
				play(m, {})
				var r: int = game.cup["round"]
				res = cup.played(m.winner() == 0, rng)
				if res == "avanti":
					cup.take(game.cup["offer"][0])
				else:
					stop[3 if res == "coppa" else r] += 1
		print("capitolo %d stella %d: coppe vinte %d%%, fuori ai quarti %d, in semifinale %d, in finale %d" % [ch, star, 100 * stop[3] / n, stop[0], stop[1], stop[2]])
