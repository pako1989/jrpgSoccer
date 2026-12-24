class_name AnimeBody
## Figura intera in stile anime: corpo della posa colorato con la divisa, piu' la testa del personaggio.
## Vive dentro un nodo ospite (Sprite2D o Control), cosi' scala, colore e copie dell'ospite valgono anche qui.

const CELL := Vector2(176, 168)
const SKIN: Array[Color] = [Color("f8d2b0"), Color("eebb92"), Color("cf9468"), Color("8a5a3c")]
## Larghezza del viso nella figura, in unita' della cella; nelle teste salvate il viso occupa meta' del lato.
const FACE := 27.0
const FEEL := {"shout": "shout", "pain": "sad", "happy": "happy"}

static var _shader: Shader


## Vero se per questo personaggio esistono testa e corpi; altrimenti si usano gli sprite in pixel art.
static func has(id: String) -> bool:
	return not DB.bodies.is_empty() and DB.people[id].get("role", "") != "" and DB.art("heads/%s_normal" % DB.face(id)) != null


static func pose(host: CanvasItem, id: String, p: String, center: Vector2) -> void:
	var root: Node2D = host.get_node_or_null("Anime")
	if not root:
		root = Node2D.new()
		root.name = "Anime"
		root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		host.add_child(root)
		var b := Sprite2D.new()
		b.name = "Corpo"
		b.region_enabled = true
		b.material = _kit(id)
		root.add_child(b)
		var h := Sprite2D.new()
		h.name = "Testa"
		root.add_child(h)
	root.position = center
	var key := "gk_" + p if DB.people[id]["role"] == "GK" and DB.bodies.has("gk_" + p) else p
	var d: Dictionary = DB.bodies[key]
	var body: Sprite2D = root.get_node("Corpo")
	body.texture = DB.art("bodies/" + key)
	var half := Vector2(body.texture.get_width() / 2.0, body.texture.get_height())
	body.region_rect = Rect2(Vector2.ZERO, half)
	body.scale = CELL / half
	var head: Sprite2D = root.get_node("Testa")
	var t := DB.art("heads/%s_%s" % [DB.face(id), FEEL.get(d["e"], "determined")])
	head.texture = t if t else DB.art("heads/%s_normal" % DB.face(id))
	var side := head.texture.get_width()
	head.offset = Vector2(0, -side * 0.05)
	head.scale = Vector2.ONE * FACE / (side * 0.5)
	head.rotation_degrees = d["rot"]
	head.position = (Vector2(d["head"][0], d["head"][1]) - Vector2(0.5, 0.5)) * CELL


static func _kit(id: String) -> ShaderMaterial:
	if not _shader:
		_shader = load("res://assets/body.gdshader")
	var who: Dictionary = DB.people[id]
	var team: Dictionary = Game.club() if who["team"] == "cometa" else DB.teams[who["team"]]
	var gk: bool = who["role"] == "GK"
	var shirt := Color(team["gk"] if gk else team["shirt"])
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("shirt", shirt)
	m.set_shader_parameter("shorts", shirt.darkened(0.45) if gk else Color(team["shorts"]))
	m.set_shader_parameter("socks", shirt if gk else Color(team["socks"]))
	m.set_shader_parameter("skin", SKIN[int(who["look"][0])])
	return m
