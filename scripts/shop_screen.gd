class_name ShopScreen
extends Control
## Sport da Gino: si sceglie un oggetto, si vede chi migliora e si compra gia' indossato.

const TABS := ["scarpe", "difesa", "fortuna", "vendi"]
const TAB_NAMES := {"scarpe": "Scarpini", "difesa": "Protezioni", "fortuna": "Portafortuna", "vendi": "Vendi"}
const HELLO := ["Tocca pure, ma con le mani pulite.", "Per voi prezzo speciale. Lo stesso di ieri.",
	"Tuo nonno comprava qui. Pagava sempre in ritardo.", "Provali, provali! Il negozio è lungo undici metri."]

var _tab := "scarpe"
var _item := ""
var _who := "leo"
var _line := ""
var _body: Control


func _ready() -> void:
	Snd.music("town")
	add_child(UI.bg("bg/shop" if DB.art("bg_hd/shop") else "bg/town_day", 0.25))
	_line = HELLO[randi() % HELLO.size()]
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full(_body))
	_refresh()


## Gli oggetti in vendita adesso in questo reparto.
func stock() -> Array:
	return DB.items.keys().filter(func(i: String) -> bool: return DB.items[i]["slot"] == _tab and Game.chapter >= int(DB.items[i]["ch"]))


func _refresh() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var sf := UI.safe(self)
	var m := UI.margin(12 + int(sf.x), 8, 12 + int(sf.y), 8)
	_body.add_child(UI.full(m))
	var v := UI.vbox(6)
	m.add_child(v)
	var top := UI.hbox(6)
	v.add_child(top)
	top.add_child(UI.button("Indietro", back, Vector2(88, 38), Color("5a648c")))
	for t: String in TABS:
		top.add_child(UI.button(TAB_NAMES[t], _open.bind(t), Vector2(84, 38), UI.ORANGE if t == _tab else Color("3f6fc0")))
	var money := UI.label("%d monete" % Game.coins, 22, UI.GOLD, 6)
	money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(money)
	var h := UI.hbox(8)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var list: Array = Game.bag.keys() if _tab == "vendi" else stock()
	if not _item in list:
		_item = list[0] if not list.is_empty() else ""
	var sc := UI.scroll()
	sc.custom_minimum_size.x = 268
	h.add_child(sc)
	var l := UI.vbox(5)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(l)
	for i: String in list:
		l.add_child(_row(i))
	var right := UI.vbox(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	var gino := UI.hbox(8)
	right.add_child(gino)
	gino.add_child(UI.pic(DB.portrait("gino", "happy"), Vector2(64, 64)))
	var say := PanelContainer.new()
	say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gino.add_child(say)
	var sl := UI.label("Gino: " + _line, 18)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say.add_child(sl)
	var pc := PanelContainer.new()
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(pc)
	var d := UI.vbox(4)
	pc.add_child(d)
	if _item == "":
		d.add_child(UI.label("Non hai oggetti da vendere." if _tab == "vendi" else "Torna più avanti: arrivano cose nuove.", 20))
	elif _tab == "vendi":
		_sell_box(d)
	else:
		_buy_box(d)


func _open(t: String) -> void:
	_tab = t
	_refresh()


func _row(i: String) -> Button:
	var it: Dictionary = DB.items[i]
	var b := UI.button("", func() -> void:
		_item = i
		_refresh(), Vector2(256, 50), UI.ORANGE if i == _item else Color("3a4a8a"))
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := UI.hbox(8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(UI.full(h))
	h.offset_left = 6
	h.offset_right = -8
	h.add_child(ItemIcon.make(i, 40))
	var v := UI.vbox(-2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(UI.label(it["name"], 18, Color.WHITE, 4))
	if _tab == "vendi":
		v.add_child(UI.label("%d monete   ne hai %d" % [Game.sell_price(i), Game.bag[i]], 16, UI.GOLD, 4))
	else:
		v.add_child(UI.label("%d monete" % it["price"], 16, UI.GOLD if Game.coins >= int(it["price"]) else Color("ffb0a0"), 4))
	return b


func _buy_box(d: VBoxContainer) -> void:
	var it: Dictionary = DB.items[_item]
	d.add_child(UI.label("%s   %s" % [it["name"], Game.bonus_text(_item)], 18, UI.GOLD))
	var ds := UI.label(it["desc"], 16)
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_child(ds)
	var able: Array = (Game.order + Game.bench()).filter(func(id: String) -> bool: return Game.can_wear(id, _item))
	if not _who in able:
		_who = able[0]
	var sc := UI.scroll()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.add_child(sc)
	var g := GridContainer.new()
	g.columns = 5
	sc.add_child(g)
	for id: String in able:
		var b := UI.button("", func() -> void:
			_who = id
			_refresh(), Vector2(56, 50), UI.ORANGE if id == _who else Color("3a4468"))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.clip_contents = true
		var p := UI.pic(DB.portrait(id), Vector2(46, 46))
		p.position = Vector2(5, 1)
		b.add_child(p)
		if Game.worn(id, it["slot"]) != "":
			var mark := ItemIcon.make(Game.worn(id, it["slot"]), 18)
			mark.size = Vector2(18, 18)
			mark.position = Vector2(36, 28)
			b.add_child(mark)
		g.add_child(b)
	d.add_child(UI.label(change_text(_who, _item), 17, Color.WHITE))
	var same := Game.worn(_who, it["slot"]) == _item
	var b := UI.button("Lo indossa già" if same else "COMPRA E INDOSSA", _buy, Vector2(200, 42))
	b.disabled = same or Game.coins < int(it["price"])
	if not same and b.disabled:
		b.text = "Ti mancano %d monete" % (int(it["price"]) - Game.coins)
	d.add_child(b)


## "Leo: Tiro 26 > 30, Velocità 18 > 16": tiene conto di cio' che si toglie.
static func change_text(id: String, item: String) -> String:
	var slot: String = DB.items[item]["slot"]
	var now := Game.stats(id)
	var old: Dictionary = DB.items[Game.worn(id, slot)]["bonus"] if Game.worn(id, slot) != "" else {}
	var add: Dictionary = DB.items[item]["bonus"]
	var out: Array = []
	for s in DB.STATS:
		var v := int(add.get(s, 0)) - int(old.get(s, 0))
		if v != 0:
			out.append("%s %d > %d" % [DB.STAT_NAMES[s], now[s], now[s] + v])
	return "%s: %s" % [DB.people[id]["short"], ", ".join(out) if not out.is_empty() else "nessun cambiamento"]


func _buy() -> void:
	if not Game.buy(_item):
		return
	Game.wear(_who, _item)
	Game.save_game()
	Snd.play("levelup")
	_line = "%s, ti sta che è una meraviglia!" % DB.people[_who]["short"]
	_refresh()


func _sell_box(d: VBoxContainer) -> void:
	var it: Dictionary = DB.items[_item]
	d.add_child(UI.label("%s   %s" % [it["name"], Game.bonus_text(_item)], 18, UI.GOLD))
	var ds := UI.label(it["desc"], 16)
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_child(ds)
	var gap := UI.label("Qui trovi solo gli oggetti che nessuno indossa.", 16, UI.GREY.lightened(0.3))
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_child(gap)
	d.add_child(UI.button("VENDI PER %d" % Game.sell_price(_item), func() -> void:
		if Game.sell(_item):
			Game.save_game()
			_line = "Affare fatto. Gli trovo una nuova casa."
			_refresh(), Vector2(200, 42)))


func back() -> void:
	get_parent().hub()
