class_name MatchSetup
## Prepara le squadre per MatchSim.

const DIFF_NAMES: Array[String] = ["Facile", "Normale", "Difficile"]
const DIFF_DESC: Array[String] = [
	"Avversari più deboli e indizi quasi sempre veri.",
	"L'esperienza consigliata.",
	"Avversari più forti, più tecniche speciali e indizi meno sicuri.",
]
## stats = forza degli avversari, hint = quanto spesso l'indizio e' vero, tech = quanto usano le tecniche.
const DIFF := [
	{"stats": 0.85, "hint": 0.9, "tech": 0.6},
	{"stats": 0.98, "hint": 0.8, "tech": 0.9},
	{"stats": 1.04, "hint": 0.68, "tech": 1.2},
]


## Livello da cui gli avversari usano tecniche di grado 2 e 3.
const FOE_GRADE := [14, 26]


static func difficulty() -> Dictionary:
	return DIFF[clampi(int(Game.options["difficulty"]), 0, 2)]


static func enemy(team: String, level: int, boost := 1.0) -> Dictionary:
	var t: Dictionary = DB.teams[team]
	var style: Dictionary = DB.styles.get(team, {})
	var k: float = difficulty()["stats"] * style.get("k", 1.0) * boost
	var ps: Array = []
	for p: Dictionary in t["players"]:
		var st := DB.stats_at(p["id"], level)
		for s: String in st:
			if s != "gri":
				st[s] = maxi(1, roundi(st[s] * k))
		ps.append({"id": p["id"], "stats": st, "techs": DB.techs_at(p["id"], level), "grade": 1 + int(level >= FOE_GRADE[0]) + int(level >= FOE_GRADE[1])})
	return {"short": t["short"], "formation": t["formation"], "players": ps, "style": style}


## La nostra squadra. Chi in nazionale veniva da "team" stavolta gioca con loro, e chi e'
## squalificato guarda: al loro posto va una riserva. Senza riserve la squalifica non si applica.
static func ours(team := "") -> Dictionary:
	var gone := func(id: String) -> bool: return id in Game.banned or DB.people[id].has("art") and DB.people[DB.face(id)]["team"] == team
	var out: Array = []          # squalificati e chi li sostituisce
	var order: Array = Game.order.duplicate()
	var bench: Array = Game.bench().filter(func(id: String) -> bool: return not gone.call(id))
	for i in order.size():
		if gone.call(order[i]):
			var role: String = DB.people[order[i]]["role"]
			var fit: Array = bench.filter(func(id: String) -> bool: return DB.people[id]["role"] == role)
			if fit.is_empty():
				fit = bench.filter(func(id: String) -> bool: return DB.people[id]["role"] != "GK")
			if fit.is_empty():
				continue
			if order[i] in Game.banned:
				out.append([order[i], fit[0]])
			order[i] = fit[0]
			bench.erase(fit[0])
	return {"short": Game.club()["short"], "formation": Game.formation, "tactic": Game.tactic, "players": order.map(_mine), "bench": bench.map(_mine), "out": out}


static func _mine(id: String) -> Dictionary:
	var st := Game.stats(id)
	for s: String in st:                       # chi e' in sintonia con Leo rende un po' di piu'
		st[s] = roundi(st[s] * (1.0 + 0.02 * Game.hearts(id)))
	return {"id": id, "stats": st, "hearts": Game.hearts(id), "techs": Game.roster[id]["techs"].duplicate(), "grades": grades(id)}


static func grades(id: String) -> Dictionary:
	var g := {}
	for t: String in Game.roster[id]["techs"]:
		g[t] = Game.grade(id, t)
	return g
