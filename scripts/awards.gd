class_name Awards
## I traguardi: ognuno ha tre gradini (bronzo, argento, oro) con un premio in monete da ritirare nell'album.

const COINS := [40, 100, 250]
const METAL := [Color("d08a52"), Color("c8d4e8"), Color("ffd84a")]
## Chiave, nome, cosa si conta (%d = quanto serve), i tre gradini.
const LIST := [
	["wins", "Che squadra!", "Vinci %d partite", [5, 25, 100]],
	["goals", "Cannonieri", "Segna %d gol", [10, 60, 250]],
	["assists", "Ultimo passaggio", "Fai %d assist", [5, 30, 120]],
	["tech", "Colpi speciali", "Segna %d gol con una tecnica", [5, 40, 150]],
	["hat", "Pallone a casa", "Fai tre gol con lo stesso giocatore, volte: %d", [1, 8, 30]],
	["big", "Goleada", "Vinci con tre gol di scarto, volte: %d", [3, 15, 50]],
	["clean", "Porta chiusa", "Finisci senza subire gol, volte: %d", [3, 15, 50]],
	["saves", "Mani sicure", "Fai %d parate", [10, 60, 250]],
	["duels", "Duellanti", "Vinci %d duelli", [40, 250, 1000]],
	["perfect", "A tempo", "Fai %d tocchi perfetti", [5, 50, 200]],
	["daily", "Un giorno, una sfida", "Vinci %d sfide del giorno", [1, 7, 30]],
	["stars", "Collezione di stelle", "Vinci la Coppa della Cometa alla stella %d", [1, 3, 6]],
	["masters", "Maestri", "Porta %d tecniche al grado V3", [1, 6, 20]],
	["hearts", "Amici veri", "Riempi %d cuori di intesa", [5, 20, 50]],
	["cards", "Collezionisti", "Trova %d carte diverse", [20, 80, 150]],
	["quests", "Una mano a tutti", "Finisci %d incarichi", [3, 8, 13]],
	["level", "In crescita", "Porta la squadra al livello medio %d", [10, 22, 36]],
]


## A che punto e' un traguardo.
static func value(k: String) -> int:
	match k:
		"wins":
			return Game.wins
		"goals":
			var n := 0
			for id: String in Game.goals:
				n += int(Game.goals[id])
			return n
		"stars":
			return Game.stars
		"cards":
			return Game.cards.size()
		"hearts":
			var n := 0
			for id: String in Game.roster:
				n += Game.hearts(id)
			return n
		"masters":
			var n := 0
			for id: String in Game.roster:
				for t: String in Game.roster[id]["techs"]:
					n += int(Game.grade(id, t) == 3)
			return n
		"quests":
			return DB.world["quests"].filter(func(q: Dictionary) -> bool: return Game.cond(q["done"])).size()
		"level":
			return int(Game.avg_level())
	return int(Game.tally.get(k, 0))


## Gradini gia' ritirati, e quelli raggiunti.
static func taken(k: String) -> int:
	return clampi(int(Game.awards.get(k, 0)), 0, 3)


static func reached(a: Array) -> int:
	var v := value(a[0])
	return maxi(taken(a[0]), a[3].filter(func(n: int) -> bool: return v >= n).size())


## Quanti premi aspettano di essere ritirati.
static func waiting() -> int:
	var n := 0
	for a: Array in LIST:
		n += reached(a) - taken(a[0])
	return n


## Ritira tutti i premi pronti di un traguardo e restituisce le monete.
static func claim(a: Array) -> int:
	var c := 0
	for i in range(taken(a[0]), reached(a)):
		c += COINS[i]
	Game.awards[a[0]] = reached(a)
	Game.coins += c
	return c


## Somma quello che e' successo in una partita finita.
static func count(sim: MatchSim) -> void:
	var add := {"tech": sim.feats["tech"], "perfect": sim.feats["perfect"], "big": int(sim.score[0] - sim.score[1] >= 3),
		"clean": int(sim.score[1] == 0 and sim.rule != "rigori"), "assists": 0, "saves": 0, "duels": 0, "hat": 0}
	for p: MatchSim.Player in sim.played(0):
		add["assists"] += p.assists
		add["saves"] += p.saves
		add["duels"] += p.duels
		add["hat"] += int(p.goals >= 3)
	for k: String in add:
		Game.tally[k] = int(Game.tally.get(k, 0)) + add[k]
