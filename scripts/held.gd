class_name Held
## La partita lasciata a meta': se il telefono chiude l'app, al rientro si riprende da li'.
## Sta in un file accanto al salvataggio e sparisce quando la partita finisce o si abbandona.


static func path(slot: int = Game.options["slot"]) -> String:
	return Game.slot_path(slot) + ".ora"


## Vale solo per lo stesso punto della storia e la stessa versione del gioco.
static func _stamp() -> Array:
	return [ProjectSettings.get_setting("application/config/version", ""), Game.season, Game.chapter, Game.wins, Game.losses]


static func write(d: Dictionary) -> void:
	d["stamp"] = _stamp()
	var tmp := path() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	var ok := f.store_var(d)
	f.close()
	if ok:
		DirAccess.rename_absolute(tmp, path())


## Vuoto se non c'e' niente da riprendere.
static func read() -> Dictionary:
	if not FileAccess.file_exists(path()):
		return {}
	var f := FileAccess.open(path(), FileAccess.READ)
	var d: Variant = f.get_var() if f and f.get_length() > 8 else null
	if f:
		f.close()
	if d is Dictionary and d.get("stamp") == _stamp() and d.has("state") and (d["kind"] != "daily" or d["day"] == Daily.today()):
		return d
	drop()
	return {}


static func drop(slot: int = Game.options["slot"]) -> void:
	for e: String in ["", ".tmp"]:
		if FileAccess.file_exists(path(slot) + e):
			DirAccess.remove_absolute(path(slot) + e)


static func text(d: Dictionary) -> String:
	var s: Dictionary = d["state"]["sim"]
	return "Partita interrotta al %d'\n%s %d - %d %s\nVuoi riprenderla?" % [int(s["clock"]), s["names"][0], s["score"][0], s["score"][1], s["names"][1]]
