class_name MatchGoals
## Obiettivi facoltativi di una partita: tre per volta, ognuno con un premio in monete.

const COINS := {"clean": 120, "three": 80, "who": 100, "tech": 80, "duo": 90, "air": 100, "fair": 60, "early": 70, "glove": 70, "margin": 90}


## Gli stessi finche' la partita non viene finita: uscire e rientrare non li cambia.
static func pick(team: String, friendly: bool) -> Array:
	if Game.chapter == 0:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d %d" % [team, Game.wins, Game.losses])
	var hard: Array = ["clean", "who", "air", "margin", "duo", "glove"]
	var easy: Array = ["three", "tech", "fair", "early"]
	var order: Array = MatchSetup.ours(team)["players"].map(func(p: Dictionary) -> String: return p["id"])
	var mine: Array = order.map(func(id: String) -> Array: return Game.roster[id]["techs"]).reduce(func(a: Array, b: Array) -> Array: return a + b, [])
	if not mine.any(func(t: String) -> bool: return DB.techs[t].has("duo") and DB.techs[t]["duo"] in order):
		hard.erase("duo")
	if not Game.roster[order[0]]["techs"].any(func(t: String) -> bool: return DB.techs[t]["type"] == "save"):
		hard.erase("glove")
	if not mine.any(func(t: String) -> bool: return DB.techs[t]["type"] == "shot"):
		easy.erase("tech")
	var out: Array = []
	for pool: Array in [easy, hard, hard]:
		var k: String = pool.pop_at(rng.randi() % pool.size())
		var g := {"k": k, "coins": COINS[k] / (2 if friendly else 1)}
		if k == "who":           # qualcuno che non sia Leo
			var f: Array = order.slice(5).filter(func(id: String) -> bool: return id != "leo")
			g["who"] = f[rng.randi() % f.size()]
		out.append(g)
	return out


static func text(g: Dictionary) -> String:
	match g["k"]:
		"clean": return "Non subire gol"
		"three": return "Segna almeno 3 gol"
		"who": return "Fai segnare %s" % DB.people[g["who"]]["short"]
		"tech": return "Segna con una tecnica speciale"
		"duo": return "Usa una tecnica combinata"
		"air": return "Segna al volo o di testa"
		"fair": return "Non più di 2 falli"
		"early": return "Segna nel primo tempo"
		"glove": return "Para con una tecnica"
	return "Vinci con 2 gol di scarto"


## Raggiunto adesso? Quelli che si possono ancora perdere valgono solo a partita finita.
static func met(g: Dictionary, sim: MatchSim) -> bool:
	var over := sim.phase == MatchSim.Phase.DONE
	match g["k"]:
		"clean": return over and sim.score[1] == 0
		"three": return sim.score[0] >= 3
		"who": return sim.played(0).any(func(p: MatchSim.Player) -> bool: return p.id == g["who"] and p.goals > 0)
		"fair": return over and sim.stats["fouls"][0] <= 2
		"margin": return over and sim.score[0] - sim.score[1] >= 2
	return sim.feats[g["k"]] > 0


## Ormai impossibile?
static func lost(g: Dictionary, sim: MatchSim) -> bool:
	match g["k"]:
		"clean": return sim.score[1] > 0
		"fair": return sim.stats["fouls"][0] > 2
		"early": return sim.half > 1 and sim.feats["early"] == 0
	return sim.phase == MatchSim.Phase.DONE and not met(g, sim)


static func row(g: Dictionary, sim: MatchSim, side := 17) -> Label:
	var ok := met(g, sim)
	var no := lost(g, sim)
	return UI.label("%s  +%d%s" % [text(g), g["coins"], "  Fatto!" if ok else ("  Mancato" if no else "")], side, UI.GREEN if ok else (UI.GREY if no else UI.CREAM), 4)
