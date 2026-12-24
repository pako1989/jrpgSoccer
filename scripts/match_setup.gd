class_name MatchSetup
## Prepara le squadre per MatchSim.

static func enemy(team: String, level: int) -> Dictionary:
	var t: Dictionary = DB.teams[team]
	var ps: Array = []
	for p: Dictionary in t["players"]:
		ps.append({"id": p["id"], "stats": DB.stats_at(p["id"], level), "techs": DB.techs_at(p["id"], level)})
	return {"short": t["short"], "formation": t["formation"], "players": ps}


static func ours() -> Dictionary:
	var ps: Array = []
	for id: String in Game.order:
		ps.append({"id": id, "stats": Game.stats(id), "techs": Game.roster[id]["techs"].duplicate()})
	return {"short": DB.teams["cometa"]["short"], "formation": Game.formation, "players": ps}
