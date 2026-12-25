extends Node
## Dati statici: squadre, tecniche, storia, moduli.

const STATS: Array[String] = ["dri", "pas", "tir", "con", "int", "blo", "vel", "par", "gri"]
const STAT_NAMES := {"dri": "Dribbling", "pas": "Passaggio", "tir": "Tiro", "con": "Contrasto", "int": "Intercetto",
	"blo": "Blocco", "vel": "Velocità", "par": "Parata", "gri": "Grinta"}
const ROLE_NAMES := {"GK": "Portiere", "DF": "Difensore", "MF": "Centrocampista", "FW": "Attaccante"}
const SLOTS := {"scarpe": "Scarpini", "difesa": "Protezioni", "fortuna": "Portafortuna"}
const EXPR: Array[String] = ["normal", "happy", "determined", "shout", "shock", "sad"]
const MAX_LEVEL := 40
const HEAVY: Array[String] = ["portraits_hd", "bodies", "specials"]
const HEAVY_MB := 64.0
## Crescita: ogni livello aggiunge una quota fissa del valore base.
const GROWTH := 0.075

## Posizioni (x verso la porta avversaria, y) in ordine: portiere, difesa, centrocampo, attacco.
const FORMATIONS := {
	"4-3-3": [[0.03, 0.5], [0.2, 0.14], [0.17, 0.38], [0.17, 0.62], [0.2, 0.86], [0.36, 0.25], [0.32, 0.5], [0.36, 0.75], [0.47, 0.18], [0.49, 0.5], [0.47, 0.82]],
	"4-4-2": [[0.03, 0.5], [0.2, 0.14], [0.17, 0.38], [0.17, 0.62], [0.2, 0.86], [0.36, 0.14], [0.33, 0.38], [0.33, 0.62], [0.36, 0.86], [0.48, 0.38], [0.48, 0.62]],
	"3-5-2": [[0.03, 0.5], [0.18, 0.25], [0.16, 0.5], [0.18, 0.75], [0.35, 0.1], [0.32, 0.35], [0.4, 0.5], [0.32, 0.65], [0.35, 0.9], [0.48, 0.38], [0.48, 0.62]],
	"5-3-2": [[0.03, 0.5], [0.22, 0.1], [0.17, 0.3], [0.15, 0.5], [0.17, 0.7], [0.22, 0.9], [0.35, 0.28], [0.33, 0.5], [0.35, 0.72], [0.48, 0.38], [0.48, 0.62]],
}

var teams: Dictionary = {}
var techs: Dictionary = {}
var chapters: Array = []
var bonds: Dictionary = {}    # gelati con i compagni, vedi data/bonds.json
var tactics: Dictionary = {}  # tattiche da scegliere, vedi data/tactics.json
var banter: Dictionary = {}    # battute in campo, vedi scripts/banter.gd
var radio: Dictionary = {}     # frasi della radiocronaca, vedi scripts/radio.gd
var guide: Array = []         # argomenti della guida, vedi data/guide.json
var weather: Dictionary = {}  # meteo in partita, vedi data/weather.json
var styles: Dictionary = {}   # come giocano le squadre avversarie
var items: Dictionary = {}    # negozio di Gino
var people: Dictionary = {}
var joins: Dictionary = {}    # scena di chi entra in nazionale dopo una rivincita vinta
var dream: Dictionary = {}    # la partita segreta, dopo il finale
var map: Dictionary = {}      # geometria delle zone
var world: Dictionary = {}    # persone, cose e incarichi sulla mappa
var _tex: Dictionary = {}
var _big: Dictionary = {}     # immagini pesanti in memoria -> MB, dalla meno usata di recente
var action_order: Array = []
## Pose anime: posizione e rotazione della testa (vuoto finche' i corpi non ci sono tutti).
var bodies: Dictionary = {}


func _init() -> void:
	teams = _json("res://data/teams.json")
	techs = _json("res://data/techniques.json")
	techs.erase("_comment")
	teams.erase("_comment")
	items = _json("res://data/items.json")
	items.erase("_comment")
	styles = _json("res://data/styles.json")
	styles.erase("_comment")
	tactics = _json("res://data/tactics.json")
	tactics.erase("_comment")
	banter = _json("res://data/banter.json")
	radio = _json("res://data/radio.json")
	guide = _json("res://data/guide.json")["topics"]
	weather = _json("res://data/weather.json")
	weather.erase("_comment")
	bonds = _json("res://data/bonds.json")
	bonds.erase("_comment")
	var story := _json("res://data/story.json")
	chapters = story["chapters"]
	joins = story["joins"]
	dream = story["dream"]
	map = _json("res://data/map.json")
	world = _json("res://data/world.json")
	action_order = _json("res://data/action_atlas.json")["order"]
	if FileAccess.file_exists("res://data/bodies.json"):
		bodies = _json("res://data/bodies.json")
	for k: String in teams:
		for p: Dictionary in teams[k]["players"] + teams[k].get("bench", []):
			p["team"] = k
			people[p["id"]] = p


func _json(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(d is Dictionary, "JSON non valido: " + path)
	return d


func tex(path: String) -> Texture2D:
	if path.begins_with("bg/"):
		var hd := art("bg_hd/" + path.trim_prefix("bg/"))
		if hd:
			return hd
	if not _tex.has(path):
		_tex[path] = load("res://assets/" + path + ".png")
	return _tex[path]


## Illustrazione in alta risoluzione, o null se non esiste.
func art(path: String) -> Texture2D:
	if not _tex.has(path):
		var f := "res://assets/" + path + ".webp"
		_tex[path] = load(f) if ResourceLoader.exists(f) else null
		if _tex[path] and path.get_slice("/", 0) in HEAVY:
			_forget(path)
	elif _big.has(path):       # usata adesso: torna in fondo alla fila
		var mb: float = _big[path]
		_big.erase(path)
		_big[path] = mb
	return _tex[path]


## In una partita lunga ritratti e pose si accumulano: oltre il limite si lasciano andare quelli
## usati da piu' tempo. Chi e' ancora sullo schermo tiene la sua immagine finche' gli serve.
func _forget(path: String) -> void:
	var t: Texture2D = _tex[path]
	_big[path] = t.get_width() * t.get_height() * 4 / 1048576.0
	var sum := 0.0
	for k: String in _big:
		sum += _big[k]
	for k: String in _big.keys():
		if sum <= HEAVY_MB or k == path:
			break
		sum -= _big[k]
		_big.erase(k)
		_tex.erase(k)


func free_textures() -> void:
	_tex.clear()
	_big.clear()


## Chi entra in nazionale usa i disegni che aveva nella vecchia squadra (campo "art").
func face(id: String) -> String:
	return people[id].get("art", id) if people.has(id) else id


## Ritratto illustrato (assets/portraits_hd/<id>_<espressione>.webp, un file per espressione);
## se manca l'espressione usa quella normale, se manca il personaggio il ritratto in pixel art.
func portrait(id: String, expr := "normal") -> AtlasTexture:
	id = face(id)
	var a := AtlasTexture.new()
	for e: String in [expr, "normal"]:
		var hd := art("portraits_hd/%s_%s" % [id, e])
		if hd:
			a.atlas = hd
			a.region = Rect2(Vector2.ZERO, hd.get_size())
			return a
	a.atlas = tex("portraits/" + id)
	a.region = Rect2(maxi(0, EXPR.find(expr)) * 112, 0, 112, 112)
	return a


## Foglio dello sprite piccolo in alta definizione, o null. In campo la nazionale ha la sua divisa.
func sheet(id: String, pitch := false) -> Texture2D:
	var naz: Texture2D = art("field_hd/naz_" + id) if pitch and Game.national() else null
	return naz if naz else art("field_hd/" + face(id))


## Veste uno sprite piccolo (8 colonne, 3 righe). L'offset e' in unita' di gioco, riferito alla cella 40x44.
func dress(s: Sprite2D, id: String, off: Vector2, pitch := false) -> void:
	var hd := sheet(id, pitch)
	s.texture = hd if hd else tex("field/" + face(id))
	s.hframes = 8
	s.vframes = 3
	if hd:
		# cella HD: 48x52 unita', con 8 unita' in piu' sopra la testa
		var k := hd.get_width() / 8.0 / 48.0
		s.scale = Vector2.ONE / k
		s.offset = (off + Vector2(0, -4)) * k
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	else:
		s.offset = off


func action(id: String, pose: String) -> AtlasTexture:
	var i := maxi(0, action_order.find(pose))
	var a := AtlasTexture.new()
	a.atlas = tex("action/" + face(id))
	a.region = Rect2((i % 8) * 176, (i / 8) * 168, 176, 168)
	return a


## Statistiche di un giocatore a un dato livello, con i bonus dell'allenamento.
func stats_at(id: String, level: int, bonus: Dictionary = {}) -> Dictionary:
	var out := {}
	var s: Array = people[id]["s"]
	for i in STATS.size():
		var b: float = s[i]
		var g := GROWTH if STATS[i] != "gri" else 0.03
		out[STATS[i]] = roundi(b * (1.0 + g * (level - 1))) + int(bonus.get(STATS[i], 0))
	return out


## Tecniche che un giocatore conosce a un dato livello (escluse quelle della storia, livello 0).
func techs_at(id: String, level: int) -> Array[String]:
	var out: Array[String] = []
	for t: String in techs:
		var who: Dictionary = techs[t]["who"]
		if who.has(id) and int(who[id]) > 0 and level >= int(who[id]):
			out.append(t)
	return out


func xp_next(level: int) -> int:
	return 60 + 20 * level
