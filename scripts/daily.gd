class_name Daily
## La sfida del giorno: un avversario e una regola speciale, uguali fino a mezzanotte. Si riprova finche' non si vince.

const OPEN := 2                # dal terzo capitolo, quando ci sono almeno due squadre battute
const PRIZE := 250
const STREAK := 50             # monete in piu' per ogni giorno di fila, fino a sei
## Vedi MatchSim.play_by.
const RULES := {
	"rimonta": {"name": "La rimonta", "desc": "Si comincia dal secondo tempo, sotto di un gol. Ribaltala!"},
	"rigori": {"name": "Dal dischetto", "desc": "Niente partita: solo calci di rigore, fino all'ultimo."},
	"golden": {"name": "Chi segna vince", "desc": "Il primo gol chiude la partita. Al novantesimo si va ai rigori."},
	"slancio": {"name": "Tutto cuore", "desc": "La barra dello slancio si riempie tre volte più in fretta, per tutti."},
	"dieci": {"name": "Uno in meno", "desc": "Un difensore resta in panchina: si gioca in dieci dall'inizio."},
	"giganti": {"name": "I giganti", "desc": "Avversari più forti del solito. Stavolta anche il pareggio vale."},
	"piedi": {"name": "Solo piedi buoni", "desc": "Nessuna tecnica speciale, da una parte e dall'altra."},
}


static func open() -> bool:
	return Game.chapter >= OPEN


static func today() -> String:
	return Time.get_date_string_from_system()


static func _before(day: String) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(day) - 86400)


static func rule(day := today()) -> String:
	var k: Array = RULES.keys()
	return k[posmod(int(Time.get_unix_time_from_datetime_string(day)) / 86400 * 3, k.size())]      # tutte prima di ripetersi


## La squadra e' decisa la prima volta che si guarda, cosi' andare avanti nella storia non la cambia.
static func rival(day := today()) -> String:
	if Game.daily.get("day", "") != day:
		var pool := Cup.pool()
		Game.daily["day"] = day
		Game.daily["team"] = pool[posmod(hash("sfida " + day), pool.size())]
	return Game.daily["team"]


static func level() -> int:
	return maxi(1, roundi(Game.avg_level()) - 2)


static func boost() -> float:
	return Cup.even(rival()) * (1.1 if rule() == "giganti" else 1.0)


static func done(day := today()) -> bool:
	return Game.daily.get("won", "") == day


## Giorni di fila con la sfida vinta, contando solo se ieri non si e' saltato.
static func streak(day := today()) -> int:
	return int(Game.daily.get("streak", 0)) if Game.daily.get("won", "") in [day, _before(day)] else 0


static func prize(day := today()) -> int:
	return PRIZE + STREAK * mini(streak(day), 6)


static func beaten(sim: MatchSim) -> bool:
	return sim.winner() == 0 or sim.rule == "giganti" and sim.winner() < 0


## Segna la vittoria e restituisce le monete. Vale una volta al giorno.
static func win(day := today()) -> int:
	if done(day):
		return 0
	var c := prize(day)
	Game.daily["streak"] = streak(day) + 1
	Game.daily["won"] = day
	Game.coins += c
	Game.tally["daily"] = int(Game.tally.get("daily", 0)) + 1
	return c


static func valid(d: Variant) -> Dictionary:
	if not d is Dictionary or not DB.teams.has(d.get("team", "")):
		return {}
	return {"day": str(d.get("day", "")), "team": d["team"], "won": str(d.get("won", "")), "streak": maxi(0, int(d.get("streak", 0)))}
