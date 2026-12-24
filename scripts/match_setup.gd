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


static func difficulty() -> Dictionary:
	return DIFF[clampi(int(Game.options["difficulty"]), 0, 2)]


static func enemy(team: String, level: int) -> Dictionary:
	var t: Dictionary = DB.teams[team]
	var style: Dictionary = DB.styles.get(team, {})
	var k: float = difficulty()["stats"] * style.get("k", 1.0)
	var ps: Array = []
	for p: Dictionary in t["players"]:
		var st := DB.stats_at(p["id"], level)
		for s: String in st:
			if s != "gri":
				st[s] = maxi(1, roundi(st[s] * k))
		ps.append({"id": p["id"], "stats": st, "techs": DB.techs_at(p["id"], level)})
	return {"short": t["short"], "formation": t["formation"], "players": ps, "style": style}


static func ours() -> Dictionary:
	return {"short": DB.teams["cometa"]["short"], "formation": Game.formation,
		"players": Game.order.map(_mine), "bench": Game.bench().map(_mine)}


static func _mine(id: String) -> Dictionary:
	return {"id": id, "stats": Game.stats(id), "techs": Game.roster[id]["techs"].duplicate()}
