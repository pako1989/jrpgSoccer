class_name Cup
## La Coppa della Cometa: tre partite a eliminazione contro squadre gia' battute, da rigiocare quante volte si vuole.
## Tra una partita e l'altra si sceglie un aiuto che vale fino alla fine. Ogni stella vinta ne apre una piu' difficile.

const OPEN := 5               # dal capitolo in cui comincia il Torneo delle Stelle
const ROUNDS: Array[String] = ["Quarti", "Semifinale", "Finale"]
## stats = quota in piu' per tutta la squadra; "who" limita l'aiuto a un giocatore.
const PERKS := {
	"fuoco": {"name": "Scarpini di fuoco", "desc": "Tiro +12%", "col": "c8452a", "stats": {"tir": 0.12}},
	"ali": {"name": "Vento in poppa", "desc": "Dribbling e velocità +10%", "col": "2f8fc0", "stats": {"dri": 0.1, "vel": 0.1}},
	"scoglio": {"name": "Cuore di scoglio", "desc": "Contrasto e blocco +12%", "col": "7a6a5a", "stats": {"con": 0.12, "blo": 0.12}},
	"bussola": {"name": "Occhio di faro", "desc": "Passaggio e intercetto +12%", "col": "35a86a", "stats": {"pas": 0.12, "int": 0.12}},
	"guanti": {"name": "Guanti nuovi", "desc": "Parata +15%", "col": "2f9aa8", "stats": {"par": 0.15}},
	"panini": {"name": "Panini di nonna Ada", "desc": "Grinta massima +25%", "col": "d0a020", "stats": {"gri": 0.25}},
	"capitano": {"name": "Trascinatore", "desc": "Leo: +15% in tutto", "col": "e0702a", "who": "leo",
		"stats": {"dri": 0.15, "pas": 0.15, "tir": 0.15, "con": 0.15, "int": 0.15, "blo": 0.15, "vel": 0.15, "gri": 0.15}},
	"oro": {"name": "Salvadanaio", "desc": "Premio finale raddoppiato", "col": "b8902a", "stats": {}},
}


static func open() -> bool:
	return Game.chapter >= OPEN


static func active() -> bool:
	return not Game.cup.is_empty()


## Le squadre che si possono incontrare: quelle gia' battute nella storia.
static func pool() -> Array:
	var out: Array = []
	for i in mini(Game.chapter, DB.chapters.size()):
		if not DB.chapters[i]["opponent"] in out:
			out.append(DB.chapters[i]["opponent"])
	return out


static func start(star: int, rng := RandomNumberGenerator.new()) -> void:
	var from := pool()
	var teams: Array = []
	for i in 3:
		teams.append(from.pop_at(rng.randi() % from.size()))
	teams.sort_custom(func(a: String, b: String) -> bool: return DB.teams[a]["level"] < DB.teams[b]["level"])
	Game.cup = {"star": star, "round": 0, "teams": teams, "perks": [], "offer": []}


static func rival() -> String:
	return Game.cup["teams"][int(Game.cup["round"])]


static func level(r := int(Game.cup["round"])) -> int:
	return maxi(1, int(Game.avg_level()) - 4 + int(Game.cup["star"]) + r)


## Le squadre dei primi capitoli sono piu' deboli a parita' di livello: qui valgono tutte quanto la migliore gia' battuta,
## ma non piu' dell'Eclissi.
static func even(team: String) -> float:
	return minf(power("eclissi"), pool().map(power).max()) / power(team)


static func power(team: String) -> float:
	var s := 0.0
	for p: Dictionary in DB.teams[team]["players"]:
		for i in 8:
			s += p["s"][i]
	return s


static func prize(star: int) -> int:
	return (400 + 200 * star) * (2 if active() and "oro" in Game.cup["perks"] else 1)


## Applica gli aiuti scelti alle statistiche preparate da MatchSetup.
static func boost(team: Dictionary) -> Dictionary:
	for p: Dictionary in team["players"] + team["bench"]:
		var add := {}
		for k: String in Game.cup["perks"]:
			if PERKS[k].get("who", p["id"]) == p["id"]:
				for s: String in PERKS[k]["stats"]:
					add[s] = add.get(s, 0.0) + PERKS[k]["stats"][s]
		for s: String in add:
			p["stats"][s] = roundi(p["stats"][s] * (1.0 + add[s]))
	return team


## Segna il risultato. Restituisce "avanti", "coppa" oppure "fuori".
static func played(won: bool, rng := RandomNumberGenerator.new()) -> String:
	if not won:
		Game.cup = {}
		return "fuori"
	Game.cup["round"] = int(Game.cup["round"]) + 1
	if int(Game.cup["round"]) >= ROUNDS.size():
		var star := int(Game.cup["star"])
		Game.coins += prize(star)
		Game.sessions += 2
		Game.stars = maxi(Game.stars, star)
		Game.cup = {}
		return "coppa"
	var left: Array = PERKS.keys().filter(func(k: String) -> bool: return not k in Game.cup["perks"])
	var offer: Array = []
	for i in 3:
		offer.append(left.pop_at(rng.randi() % left.size()))
	Game.cup["offer"] = offer
	return "avanti"


static func take(k: String) -> void:
	if k in Game.cup["offer"]:
		Game.cup["perks"].append(k)
		Game.cup["offer"] = []


## Coppa letta da un salvataggio: solo se e' intera e le squadre esistono.
static func valid(c: Variant) -> bool:
	if not (c is Dictionary and c.get("teams") is Array and c.get("perks") is Array and c.get("offer") is Array):
		return false
	return c["teams"].size() == 3 and c["teams"].all(func(t: Variant) -> bool: return DB.styles.has(t)) \
		and (c["perks"] + c["offer"]).all(func(k: Variant) -> bool: return PERKS.has(k)) \
		and int(c.get("round", 9)) in [0, 1, 2] and int(c.get("star", 0)) > 0
