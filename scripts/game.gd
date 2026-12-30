extends Node
## Stato della partita salvata: capitolo, livelli, tecniche, modulo, opzioni.

const VERSION := 1
const MASTERY: Array[int] = [8, 24]      # usi per portare una tecnica al grado 2 e al grado 3
const MAX_HEARTS := 5
const INVITE := 60            # quanto costa offrire il gelato
const NATIONAL := 10         # da questo capitolo si gioca con la nazionale
const SLOTS := 3              # partite salvate
var save_path := "user://save.json"   # la prima; le altre hanno un numero in fondo al nome

var chapter := 0:           # capitolo da giocare (quanti sono i capitoli = storia finita)
	set(v):
		chapter = v
		recruit()
var sessions := 0           # allenamenti disponibili
var formation := "4-3-3"
var tactic := "equilibrio"     # vedi data/tactics.json
var order: Array = []       # id dei titolari, nell'ordine delle posizioni del modulo
var roster: Dictionary = {} # id -> {lv, xp, bonus, techs}
var wins := 0
var losses := 0
var goals: Dictionary = {}
var tutorial_done := false
var coins := 0
var bag: Dictionary = {}    # oggetti che nessuno indossa: id -> quanti
var gear: Dictionary = {}   # giocatore -> {scarpe, difesa, fortuna}
var banned: Array = []       # squalificati: saltano la prossima partita, di qualunque tipo
var cup: Dictionary = {}    # Coppa della Cometa in corso, vedi Cup
var cards: Dictionary = {}  # carte trovate: id -> quante, vedi Cards
var daily: Dictionary = {}   # sfida del giorno, vedi Daily
var tally: Dictionary = {}   # conti per i traguardi, vedi Awards
var awards: Dictionary = {}  # gradini gia' ritirati di ogni traguardo
var stars := 0              # stella piu' alta vinta nella coppa
var step := 0               # tappa del capitolo; dopo l'ultima si gioca la partita
var stage: String:          # intro = ci sono ancora tappe, match = si gioca
	get:
		return "match" if not finished() and step >= DB.chapters[chapter]["steps"].size() else "intro"
	set(v):
		step = DB.chapters[chapter]["steps"].size() if v == "match" and not finished() else 0
var flags: Dictionary = {}  # scelte, incarichi, figurine, intesa con i compagni
var area := "paese"         # dove si trova Leo sulla mappa
var pos := Vector2(330, 450)
var season := 1              # quante volte si e' cominciata la storia con la stessa squadra
var vault: Dictionary = {}  # chi deve ancora rientrare in questa stagione, con i suoi livelli
var options := {"music": 0.7, "sfx": 0.9, "half": 1, "difficulty": 1, "fast": false, "vibrate": true, "flash": true, "shake": true, "radio": true, "timing": true, "run_duels": true, "talk": true,
	"slot": 0, "diffs": []}     # partita in uso, e difficolta' scelta in ognuna


func _ready() -> void:
	new_game()
	load_options()


func new_game() -> void:
	roster = {}
	vault = {}
	season = 1
	chapter = 0
	sessions = 0
	formation = "4-3-3"
	tactic = "equilibrio"
	order = []
	wins = 0
	losses = 0
	goals = {}
	coins = 0
	bag = {}
	gear = {}
	banned = []
	cup = {}
	stars = 0
	cards = {}
	daily = {}
	tally = {}
	awards = {}
	tutorial_done = false
	flags = {}
	step = 0
	area = "paese"
	pos = Vector2(330, 450)
	for p: Dictionary in DB.teams["cometa"]["players"]:
		order.append(p["id"])
		roster[p["id"]] = _fresh(p["id"], 1)


## Ricomincia la storia con la stessa squadra: restano livelli, tecniche, monete, oggetti e intesa.
## Chi si unisce piu' avanti aspetta nel "vault" e ritorna al suo capitolo.
func new_season() -> void:
	season += 1
	var first: Array = DB.teams["cometa"]["players"].map(func(p: Dictionary) -> String: return p["id"])
	for id: String in roster.keys():
		if not id in first:
			for slot: String in gear.get(id, {}):
				bag[gear[id][slot]] = int(bag.get(gear[id][slot], 0)) + 1
			gear.erase(id)
			vault[id] = roster[id]
			roster.erase(id)
	order = first
	var keep := {}
	for k: String in flags:
		if ["i_", "gelati_", "stile_", "meteo_", "sogno"].any(func(x: String) -> bool: return k.begins_with(x)) or k in ["inviti", "sa_camminare"]:
			keep[k] = flags[k]
	flags = keep
	cup = {}
	banned = []
	step = 0
	place("paese", 330, 450)
	chapter = 0


## Quanto sono piu' forti gli avversari della storia dalla seconda stagione: tutti al passo di una squadra da finale.
func foe_boost(team: String) -> float:
	if season == 1:
		return 1.0
	return maxf(1.0, Cup.power("eclissi") / Cup.power(team)) * (0.94 + 0.004 * chapter + 0.03 * mini(season - 2, 5))


func _fresh(id: String, lv: int) -> Dictionary:
	return {"lv": lv, "xp": 0, "bonus": {}, "techs": DB.techs_at(id, lv), "uses": {}}


## Le riserve entrano in squadra al capitolo "join", con un livello vicino a quello dei titolari.
func recruit() -> void:
	if roster.is_empty():
		return
	for p: Dictionary in DB.teams["cometa"]["bench"]:
		if chapter >= int(p["join"]) and not roster.has(p["id"]) and (not p.has("flag") or flags.has(p["flag"])):
			roster[p["id"]] = vault.get(p["id"], _fresh(p["id"], maxi(1, int(avg_level()))))
			vault.erase(p["id"])


## Chi e' in squadra ma non tra i titolari.
func bench() -> Array:
	return roster.keys().filter(func(id: String) -> bool: return not id in order)


func finished() -> bool:
	return chapter >= DB.chapters.size()


func national() -> bool:
	return chapter >= NATIONAL


## Nome e colori con cui si gioca adesso.
func club() -> Dictionary:
	var c: Dictionary = DB.teams["cometa"]
	return c["nazionale"] if national() else c


## Livello dell'avversario del capitolo.
func rival_level(ch: Dictionary) -> int:
	var lv := int(ch.get("level", DB.teams[ch["opponent"]]["level"]))
	return lv if season == 1 else clampi(int(avg_level()), lv, DB.MAX_LEVEL)


## Chi chiede di entrare in nazionale se si vince la rivincita contro la sua squadra.
func at_stake(team: String) -> Array:
	if not national() or not DB.joins.has(team) or flags.has("rec_" + team):
		return []
	return DB.teams["cometa"]["bench"].filter(func(p: Dictionary) -> bool: return p.get("flag", "") == "rec_" + team)


func stats(id: String) -> Dictionary:
	var b: Dictionary = roster[id]["bonus"].duplicate()
	for slot: String in gear.get(id, {}):
		var add: Dictionary = DB.items[gear[id][slot]]["bonus"]
		for s: String in add:
			b[s] = int(b.get(s, 0)) + int(add[s])
	return DB.stats_at(id, roster[id]["lv"], b)


# --- monete ed equipaggiamento -----------------------------------------------

func worn(id: String, slot: String) -> String:
	return gear.get(id, {}).get(slot, "")


func can_wear(id: String, item: String) -> bool:
	return roster.has(id) and DB.items[item].get("role", DB.people[id]["role"]) == DB.people[id]["role"]


func buy(item: String) -> bool:
	if coins < int(DB.items[item]["price"]):
		return false
	coins -= int(DB.items[item]["price"])
	bag[item] = int(bag.get(item, 0)) + 1
	return true


func sell_price(item: String) -> int:
	return int(DB.items[item]["price"]) / 2


func _take(item: String) -> bool:
	if int(bag.get(item, 0)) <= 0:
		return false
	bag[item] -= 1
	if bag[item] == 0:
		bag.erase(item)
	return true


func sell(item: String) -> bool:
	if not _take(item):
		return false
	coins += sell_price(item)
	return true


## Indossa un oggetto della borsa; quello che c'era prima torna nella borsa.
func wear(id: String, item: String) -> bool:
	if not can_wear(id, item) or not _take(item):
		return false
	unwear(id, DB.items[item]["slot"])
	if not gear.has(id):
		gear[id] = {}
	gear[id][DB.items[item]["slot"]] = item
	return true


func unwear(id: String, slot: String) -> void:
	var old := worn(id, slot)
	if old != "":
		bag[old] = int(bag.get(old, 0)) + 1
		gear[id].erase(slot)


func bonus_text(item: String) -> String:
	var b: Dictionary = DB.items[item]["bonus"]
	return "  ".join(b.keys().map(func(s: String) -> String: return "%s +%d" % [DB.STAT_NAMES[s], b[s]]))


func match_coins(enemy_level: int, won: bool, friendly: bool, scored: int) -> int:
	var c := 200.0 + 30.0 * enemy_level
	if not won:
		c *= 0.4
	if friendly:
		c *= 0.4
	return int(c) + 15 * mini(scored, 6)


func learn(t: String) -> bool:
	for id: String in DB.techs[t]["who"]:
		if roster.has(id) and not t in roster[id]["techs"]:
			roster[id]["techs"].append(t)
			return true
	return false


## Cuori di intesa con un compagno (0-5): arrivano dalla storia e dai gelati.
func hearts(id: String) -> int:
	return clampi(num("i_" + id), 0, MAX_HEARTS)


## Un invito dopo ogni vittoria.
func can_invite() -> bool:
	return wins > num("inviti") and coins >= INVITE


## Perche' non si puo' invitare adesso ("" = si puo').
func invite_problem(id: String) -> String:
	if wins <= num("inviti"):
		return "Il prossimo gelato dopo la prossima vittoria."
	if coins < INVITE:
		return "Non hai abbastanza monete."
	if id != "" and hearts(id) >= MAX_HEARTS:
		return "Più amici di così non si può!"
	return ""


## Paga e restituisce la scena; il cuore arriva quando la scena finisce.
func invite(id: String) -> Array:
	coins -= INVITE
	flags["inviti"] = wins
	var n := num("gelati_" + id)
	flags["gelati_" + id] = n + 1
	var own: Array = DB.bonds.get(id, [])
	var all: Array = DB.bonds["tutti"]
	return (own[n] if n < own.size() else all[(n + id.length()) % all.size()]) + ["!bond:%s:1" % id]


## Grado di una tecnica (1-3): cresce a forza di usarla in partita.
func grade(id: String, t: String) -> int:
	var n := int(roster[id]["uses"].get(t, 0))
	return 1 + int(n >= MASTERY[0]) + int(n >= MASTERY[1])


## Segna gli usi di una partita; restituisce le tecniche salite di grado.
func practise(id: String, used: Dictionary) -> Array:
	var up: Array = []
	for t: String in used:
		var before := grade(id, t)
		roster[id]["uses"][t] = int(roster[id]["uses"].get(t, 0)) + int(used[t])
		if grade(id, t) > before:
			up.append(t)
	return up


## Aggiunge esperienza; restituisce {levels, techs} guadagnati.
func add_xp(id: String, amount: int) -> Dictionary:
	var r: Dictionary = roster[id]
	var res := {"levels": 0, "techs": []}
	r["xp"] += amount
	while r["lv"] < DB.MAX_LEVEL and r["xp"] >= DB.xp_next(r["lv"]):
		r["xp"] -= DB.xp_next(r["lv"])
		r["lv"] += 1
		res["levels"] += 1
		for t in DB.techs_at(id, r["lv"]):
			if not t in r["techs"]:
				r["techs"].append(t)
				res["techs"].append(t)
	if r["lv"] >= DB.MAX_LEVEL:
		r["xp"] = 0
	return res


func add_bonus(id: String, stat: String, v: int) -> void:
	var b: Dictionary = roster[id]["bonus"]
	b[stat] = int(b.get(stat, 0)) + v


func avg_level() -> float:
	var s := 0.0
	for id: String in order:
		s += roster[id]["lv"]
	return s / order.size()


## Esperienza per una partita: di base circa tre livelli contro un avversario pari grado.
func match_xp(enemy_level: int, won: bool, friendly: bool) -> int:
	var x := 240.0 + 60.0 * enemy_level
	if not won:
		x *= 0.45
	if friendly:
		x *= 0.6
	return int(x)


func to_dict() -> Dictionary:
	return {"version": VERSION, "chapter": chapter, "stage": stage, "sessions": sessions, "formation": formation, "tactic": tactic, "order": order,
		"roster": roster, "season": season, "vault": vault, "wins": wins, "losses": losses, "goals": goals, "tutorial_done": tutorial_done,
		"step": step, "flags": flags, "coins": coins, "bag": bag, "gear": gear, "banned": banned, "cup": cup, "stars": stars, "cards": cards, "daily": daily, "tally": tally, "awards": awards, "area": area, "pos": [pos.x, pos.y]}


## Riporta in "to" i dati salvati di un giocatore, senza fidarsi di quello che c'e' nel file.
func _restore(to: Dictionary, id: String, r: Variant) -> void:
	if not r is Dictionary:
		return
	to["lv"] = clampi(int(r.get("lv", 1)), 1, DB.MAX_LEVEL)
	to["xp"] = int(r.get("xp", 0))
	for k: String in r.get("bonus", {}):
		to["bonus"][k] = int(r["bonus"][k])
	for t: String in r.get("uses", {}):
		if DB.techs.has(t):
			to["uses"][t] = int(r["uses"][t])
	for t: String in r.get("techs", []):
		if DB.techs.has(t) and not t in to["techs"]:
			to["techs"].append(t)
	for t: String in DB.techs_at(id, to["lv"]):     # tecniche aggiunte da una versione piu' nuova
		if not t in to["techs"]:
			to["techs"].append(t)


func _readable(d: Dictionary) -> bool:
	return int(d.get("version", 0)) == VERSION and d.get("roster") is Dictionary and d.get("order") is Array


func from_dict(d: Dictionary) -> bool:
	if not _readable(d):
		return false
	new_game()
	sessions = int(d.get("sessions", 0))
	tactic = d.get("tactic", "") if DB.tactics.has(d.get("tactic", "")) else "equilibrio"
	formation = d["formation"] if DB.FORMATIONS.has(d.get("formation")) else "4-3-3"
	wins = int(d.get("wins", 0))
	losses = int(d.get("losses", 0))
	goals = d.get("goals", {})
	tutorial_done = bool(d.get("tutorial_done", false))
	for p: Dictionary in DB.teams["cometa"]["bench"]:
		if d["roster"].has(p["id"]):
			roster[p["id"]] = _fresh(p["id"], 1)
	for id: String in roster:
		_restore(roster[id], id, d["roster"].get(id))
	season = maxi(1, int(d.get("season", 1)))
	if d.get("vault") is Dictionary:
		for p: Dictionary in DB.teams["cometa"]["bench"]:
			if d["vault"].has(p["id"]) and not roster.has(p["id"]):
				vault[p["id"]] = _fresh(p["id"], 1)
				_restore(vault[p["id"]], p["id"], d["vault"][p["id"]])
	coins = maxi(0, int(d.get("coins", wins * 250)))      # i salvataggi senza negozio ricevono gli arretrati
	if d.get("bag") is Dictionary:
		for i: String in d["bag"]:
			if DB.items.has(i) and int(d["bag"][i]) > 0:
				bag[i] = int(d["bag"][i])
	if d.get("gear") is Dictionary:
		for id: String in d["gear"]:
			for slot: String in d["gear"][id]:
				var i: String = str(d["gear"][id][slot])
				if DB.items.has(i) and DB.items[i]["slot"] == slot and can_wear(id, i):
					bag[i] = int(bag.get(i, 0)) + 1
					wear(id, i)
	if d.get("flags") is Dictionary:
		for k: String in d["flags"]:
			flags[k] = int(d["flags"][k])
	chapter = clampi(int(d.get("chapter", 0)), 0, DB.chapters.size())      # arruola le riserve mancanti
	if not finished():
		var n: int = DB.chapters[chapter]["steps"].size()
		# i salvataggi senza mappa hanno solo "stage"
		step = n if d.get("stage") == "match" else clampi(int(d.get("step", 0)), 0, n - 1)
	var xy: Variant = d.get("pos")
	if DB.map.has(d.get("area")) and xy is Array and xy.size() == 2:
		area = d["area"]
		pos = Vector2(xy[0], xy[1])
	stars = maxi(0, int(d.get("stars", 0)))
	daily = Daily.valid(d.get("daily"))
	for x: Array in [["tally", tally], ["awards", awards]]:
		if d.get(x[0]) is Dictionary:
			for k: String in d[x[0]]:
				x[1][k] = maxi(0, int(d[x[0]][k]))
	if d.get("cards") is Dictionary:
		for id: String in d["cards"]:
			if DB.people.has(id):
				cards[id] = maxi(1, int(d["cards"][id]))
	else:
		Cards.welcome(DB.chapters.size() if season > 1 else int(d.get("chapter", 0)))
	if d.get("banned") is Array:
		banned = d["banned"].filter(func(i: Variant) -> bool: return roster.has(i))
	cup = d["cup"] if Cup.valid(d.get("cup")) else {}
	var o: Array = d["order"]
	if o.size() == 11 and o.all(func(i: Variant) -> bool: return roster.has(i)) and DB.people[o[0]]["role"] == "GK":
		order = o
	return true


func slot_path(i: int) -> String:
	return save_path if i == 0 else "%s%d.json" % [save_path.get_basename(), i + 1]


## Il salvataggio precedente resta da parte in un file .bak, per quando l'ultimo si rovina.
func save_game() -> void:
	var path := slot_path(options["slot"])
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("Salvataggio non riuscito: %s" % FileAccess.get_open_error())
		return
	var done := f.store_string(JSON.stringify(to_dict()))
	f.close()
	if not done:          # memoria del telefono piena: meglio tenere quello di prima
		push_warning("Salvataggio non riuscito: spazio finito")
		return
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".tmp", path)


func has_save(i: int = options["slot"]) -> bool:
	return FileAccess.file_exists(slot_path(i)) or FileAccess.file_exists(slot_path(i) + ".bak")


func any_save() -> bool:
	return range(SLOTS).any(func(i: int) -> bool: return has_save(i))


## Il primo posto libero, oppure -1.
func free_slot() -> int:
	for i in SLOTS:
		if not has_save(i):
			return i
	return -1


## Il file da leggere per una partita: l'ultimo, o quello prima se l'ultimo e' rovinato.
func _read(i: int) -> Dictionary:
	for path: String in [slot_path(i), slot_path(i) + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary and _readable(j.data):
			var d: Dictionary = j.data
			d["_time"] = FileAccess.get_modified_time(path)
			return d
	return {}


func load_game() -> bool:
	var d := _read(options["slot"])
	return not d.is_empty() and from_dict(d)


## Passa a un'altra partita, con la sua difficolta'.
func use_slot(i: int) -> void:
	options["slot"] = i
	options["difficulty"] = _diff(i)
	save_options()


func _diff(i: int) -> int:
	var a: Array = options["diffs"]
	return clampi(int(a[i]), 0, MatchSetup.DIFF_NAMES.size() - 1) if i < a.size() else 1


func erase(i: int) -> void:
	for e: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(slot_path(i) + e):
			DirAccess.remove_absolute(slot_path(i) + e)
	Held.drop(i)


## Che cosa c'e' in una partita salvata, senza caricarla. Vuoto se il posto e' libero.
func summary(i: int) -> Dictionary:
	if not has_save(i):
		return {}
	var d := _read(i)
	if d.is_empty():
		return {"broken": true}
	var ch := clampi(int(d.get("chapter", 0)), 0, DB.chapters.size())
	var s := 0.0
	var n := 0
	for id: Variant in d["order"]:
		var r: Variant = d["roster"].get(id)
		if r is Dictionary:
			s += int(r.get("lv", 1))
			n += 1
	var where := "Storia finita" if ch == DB.chapters.size() else "Capitolo %d" % (ch + 1)
	var season_n := int(d.get("season", 1))
	var t := Time.get_datetime_dict_from_unix_time(int(d["_time"]) + int(Time.get_time_zone_from_system()["bias"]) * 60)
	return {"title": "La squadra dei sogni" if ch == DB.chapters.size() else DB.chapters[ch]["title"],
		"where": where + (", stagione %d" % season_n if season_n > 1 else ""), "level": s / maxi(n, 1), "wins": int(d.get("wins", 0)),
		"when": "%d/%d/%d, %02d:%02d" % [t["day"], t["month"], t["year"], t["hour"], t["minute"]]}


func save_options() -> void:
	var a: Array = options["diffs"]
	while a.size() < SLOTS:
		a.append(1)
	a[options["slot"]] = options["difficulty"]
	var c := ConfigFile.new()
	for k: String in options:
		c.set_value("opzioni", k, options[k])
	c.save("user://options.cfg")


func load_options() -> void:
	var c := ConfigFile.new()
	if c.load("user://options.cfg") == OK:
		for k: String in options:
			var v: Variant = c.get_value("opzioni", k, options[k])
			if typeof(v) == typeof(options[k]):
				options[k] = v
	options["slot"] = clampi(options["slot"], 0, SLOTS - 1)
	if options["diffs"].is_empty():       # opzioni scritte quando la partita era una sola
		options["diffs"] = [options["difficulty"], 1, 1]


func vibrate(ms: int) -> void:
	if options["vibrate"] and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


## La prossima cosa da fare nella storia: una tappa oppure la partita (con "match").
func now() -> Dictionary:
	if finished():
		return {}
	var ch: Dictionary = DB.chapters[chapter]
	if step < ch["steps"].size():
		return ch["steps"][step]
	return ch["match"].merged({"match": true})


func place(a: String, x: float, y: float) -> void:
	area = a
	pos = Vector2(x, y)


## La squadra e' sull'Isola delle Stelle.
func away() -> bool:
	return not national() and (chapter > 5 or chapter == 5 and step > 3)


func num(k: String) -> int:
	match k:
		"ch": return chapter
		"step": return step
		"viaggio": return int(away())
		"fine": return int(national())       # finito il Torneo delle Stelle
		"fine2": return int(finished())      # finito anche il mondiale
	return int(flags.get(k, 0))


## Condizioni dei dati: "a&!b|ch>=5". Vuota = sempre vera.
func cond(c: String) -> bool:
	if c == "":
		return true
	for part in c.split("|"):
		var all := true
		for t in part.split("&"):
			all = all and _term(t)
		if all:
			return true
	return false


func _term(t: String) -> bool:
	for op: String in [">=", "<=", ">", "<", "="]:
		var i := t.find(op)
		if i > 0:
			var a := num(t.substr(0, i))
			var b := int(t.substr(i + op.length()))
			match op:
				">=": return a >= b
				"<=": return a <= b
				">": return a > b
				"<": return a < b
				_: return a == b
	return num(t.substr(1)) == 0 if t.begins_with("!") else num(t) != 0


## Effetti dei dialoghi: "!tipo:argomenti". fx_text() e' il messaggio, fx_apply() li applica.
func fx_text(e: String) -> String:
	var a := e.substr(1).split(":")
	match a[0]:
		"sessions": return "Allenamenti +%s" % a[1]
		"stat": return "%s: %s +%s" % [DB.people[a[1]]["short"], DB.STAT_NAMES[a[2]], a[3]]
		"xp": return "Esperienza +%s per tutti" % a[1]
		"coins": return "Monete +%s" % a[1]
		"bond": return "Intesa con %s +%s" % [DB.people[a[1]]["short"], a[2]]
	return ""


func fx_apply(list: Array) -> void:
	for e: String in list:          # prima i fatti: chi entra in squadra puo' poi ricevere bonus
		var a := e.substr(1).split(":")
		if a[0] == "flag":
			flags[a[1]] = 1
	recruit()
	for e: String in list:
		var a := e.substr(1).split(":")
		match a[0]:
			"sessions": sessions += int(a[1])
			"coins": coins += int(a[1])
			"learn": learn(a[1])
			"xp":
				for id: String in roster:
					add_xp(id, int(a[1]))
			"stat":
				if roster.has(a[1]):
					add_bonus(a[1], a[2], int(a[3]))
			"bond":
				flags["i_" + a[1]] = num("i_" + a[1]) + int(a[2])
