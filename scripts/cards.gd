class_name Cards
extends RefCounted
## Carte da collezione: i giocatori delle squadre incontrate. Una bustina dopo ogni partita.

const WIN := 4                 # carte nella bustina di chi vince
const LOSE := 1
const DOUBLE := 5              # monete per ogni doppione
const FULL := 150              # monete quando si completa una squadra


## Le squadre con le carte, nell'ordine in cui si incontrano nella storia.
static func teams() -> Array:
	var out: Array = []
	for ch: Dictionary in DB.chapters:
		if not ch["opponent"] in out:
			out.append(ch["opponent"])
	return out + [DB.dream["team"]]


static func ids(team: String) -> Array:
	return DB.teams[team]["players"].map(func(p: Dictionary) -> String: return p["id"])


static func have(team: String) -> int:
	return ids(team).filter(func(id: String) -> bool: return Game.cards.has(id)).size()


## La stella della squadra ha la carta dorata.
static func gold(id: String) -> bool:
	var t: Dictionary = DB.teams[DB.people[id]["team"]]
	return id == t.get("star", t["players"][9]["id"])


## Apre una bustina. Chi vince trova sempre almeno una carta nuova della squadra battuta, finche' ne mancano.
## Torna {"cards": [{id, new}], "coins": monete, "full": squadre appena completate}.
static func open(team: String, won: bool) -> Dictionary:
	var out := {"cards": [], "coins": 0, "full": []}
	if not team in teams():
		return out
	var met: Array = teams().filter(func(t: String) -> bool: return t == team or have(t) > 0)
	var was := {}
	for t: String in met:
		was[t] = have(t)
	for i in WIN if won else LOSE:
		var from: Array = ids(team if i < 3 else met.pick_random())
		if won and i == 0:
			var lack := from.filter(func(id: String) -> bool: return not Game.cards.has(id))
			from = lack if not lack.is_empty() else from
		var left := from.filter(func(id: String) -> bool: return out["cards"].all(func(c: Dictionary) -> bool: return c["id"] != id))
		var id: String = left.pick_random()
		var fresh: bool = not Game.cards.has(id)
		Game.cards[id] = int(Game.cards.get(id, 0)) + 1
		out["cards"].append({"id": id, "new": fresh})
		if not fresh:
			out["coins"] += DOUBLE
	for t: String in met:
		if was[t] < 11 and have(t) == 11:
			out["full"].append(t)
			out["coins"] += FULL
	Game.coins += out["coins"]
	return out


## Chi arriva da una versione senza carte trova qualcosa per ogni squadra gia' battuta.
static func welcome(chapters: int) -> void:
	for c in mini(chapters, DB.chapters.size()):
		var l := ids(DB.chapters[c]["opponent"])
		l.shuffle()
		for id: String in l.slice(0, 3):
			Game.cards[id] = 1


## Il disegno di una carta. Chi manca resta una sagoma.
static func make(id: String, w := 94.0, known := true) -> PanelContainer:
	var p: Dictionary = DB.people[id]
	var t: Dictionary = DB.teams[p["team"]]
	var star := gold(id)
	var c := PanelContainer.new()
	var col := Color(t["shirt"])
	var bg := col.lerp(Color("16224f"), 0.55) if known else Color("0e1634")
	c.add_theme_stylebox_override("panel", UI.box(bg, (UI.GOLD if star else Color.WHITE) if known else Color("3a4670"), 3 if star and known else 2, 6, 4))
	c.custom_minimum_size.x = w
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UI.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(v)
	if known:
		var f := UI.pic(DB.portrait(id), Vector2(w - 12, w - 22))
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(f)
	else:
		var q := UI.label("?", int(w * 0.5), Color("3a4670"))
		q.custom_minimum_size = Vector2(w - 12, w - 22)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_child(q)
	var n := UI.label("%d %s" % [p["num"], p["short"]] if known else "%d" % p["num"], 16, Color.WHITE if known else Color("5a6690"), 4 if known else 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.clip_text = true
	v.add_child(n)
	return c
