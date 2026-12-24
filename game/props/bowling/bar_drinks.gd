class_name BarDrinks
## The lounge's bottles, recipes and names for everything that isn't one.

const PATH := "res://data/bowling_drinks.json"
const LABELS := "res://art/textures/bowling/bar_labels.png"
const BOTTLE := preload("res://game/props/bowling/bar_bottle.gdshader")
const MADE := "bowling_bar.made"
const CLOSE := 0.45 # Ounces off that still count.

## Outline, label from and to, half the label's width, radius there, where the cap starts, height.
const BOTTLES: Dictionary[String, Array] = {
	"round": [[[0, 0], [0.036, 0], [0.039, 0.004], [0.039, 0.165], [0.034, 0.19], [0.016, 0.215], [0.0135, 0.225], [0.0135, 0.262], [0.0155, 0.264], [0.0155, 0.288], [0, 0.288]], 0.04, 0.125, 0.034, 0.258],
	"tall": [[[0, 0], [0.033, 0], [0.036, 0.004], [0.036, 0.195], [0.028, 0.222], [0.0145, 0.245], [0.0135, 0.29], [0.0155, 0.292], [0.0155, 0.318], [0, 0.318]], 0.055, 0.145, 0.034, 0.287],
	"slim": [[[0, 0], [0.028, 0], [0.031, 0.004], [0.031, 0.15], [0.025, 0.2], [0.0135, 0.25], [0.0125, 0.3], [0.0145, 0.302], [0.0145, 0.325], [0, 0.325]], 0.045, 0.125, 0.030, 0.296],
	"squat": [[[0, 0], [0.044, 0], [0.048, 0.005], [0.05, 0.06], [0.047, 0.115], [0.036, 0.14], [0.016, 0.16], [0.0145, 0.2], [0.017, 0.202], [0.0175, 0.228], [0, 0.23]], 0.022, 0.1, 0.036, 0.197],
	"square": [[[0, 0], [0.036, 0], [0.041, 0.004], [0.041, 0.175], [0.037, 0.187], [0.017, 0.197], [0.0145, 0.203], [0.0145, 0.228], [0.0175, 0.23], [0.0175, 0.256], [0, 0.256]], 0.045, 0.14, 0.037, 0.224],
	"beer": [[[0, 0], [0.028, 0], [0.0305, 0.004], [0.0305, 0.115], [0.026, 0.14], [0.0145, 0.17], [0.0125, 0.205], [0.0145, 0.207], [0.015, 0.216], [0, 0.217]], 0.03, 0.1, 0.030, 0.206],
	"carafe": [[[0, 0], [0.04, 0], [0.044, 0.004], [0.044, 0.09], [0.036, 0.125], [0.02, 0.15], [0.019, 0.175], [0.026, 0.195], [0.024, 0.195], [0, 0.18]], 0.03, 0.085, 0.036, 0.5],
	"siphon": [[[0, 0], [0.042, 0], [0.047, 0.005], [0.049, 0.05], [0.047, 0.15], [0.038, 0.19], [0.02, 0.212], [0.018, 0.222], [0.02, 0.224], [0.021, 0.25], [0.016, 0.268], [0, 0.27]], -2.0, -1.0, 0.01, 0.222],
}

static var _data: Dictionary = {}
static var _meshes: Dictionary[String, Mesh] = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func bottle(id: String) -> Dictionary:
	return _find(data().bottles, id)


static func recipe(id: String) -> Dictionary:
	return _find(data().recipes, id)


static func made() -> Array:
	return Facts.value(MADE, [])


## What a finished glass is called. `mix` has parts, method, glass, garnish and ice, and may have the order poured.
static func judge(mix: Dictionary) -> Dictionary:
	var parts: Dictionary = mix.parts
	for entry: Dictionary in data().recipes:
		if not _same_parts(entry.parts, parts):
			continue
		var missing := ""
		if bool(entry.ice) and not bool(mix.ice):
			missing = "The card says to use ice."
		elif String(entry.method) != String(mix.method):
			missing = {"stir": "The card says to stir it.", "shake": "The card says to shake it.", "build": "The card says to build it in the glass."}[entry.method]
		elif entry.has("order") and entry.order != mix.get("order", entry.order):
			missing = "The card gives a different order."
		elif String(entry.glass) != String(mix.glass):
			missing = "The card says a " + String(data().glasses[entry.glass]) + "."
		for what: String in ["cherry", "lemon"]:
			var wanted := int((entry.garnish as Dictionary).get(what, 0))
			var there := int((mix.garnish as Dictionary).get(what, 0))
			if missing.is_empty() and wanted != there:
				var one := "slice of lemon" if what == "lemon" else "cherry"
				missing = ("It needs a " + one if there == 0 else "It needs another " + one) + "." if wanted > there else "One %s too many." % one
		if missing.is_empty():
			return {"id": entry.id, "name": entry.name, "taste": entry.taste, "note": ""}
		return {"id": "", "name": "Almost " + _with_article(entry.name), "taste": "It is not quite right.", "note": missing}
	return {"id": "", "name": _invent(mix), "taste": _pick(data().invented.tastes, _seed(parts)), "note": ""}


static func remember(id: String) -> void:
	var list := made().duplicate()
	if id not in list:
		list.append(id)
		Facts.put(MADE, list)


## A bottle mesh drawn with its glass and label. Bottles that share a shape share the mesh.
static func bottle_mesh(shape: String) -> Mesh:
	if not _meshes.has(shape):
		_meshes[shape] = Shapes.lathe(_outline(shape), null, 20)
	return _meshes[shape]


static func bottle_paint(shape: String, many := false) -> ShaderMaterial:
	var spec := BOTTLES[shape]
	var paint := ShaderMaterial.new()
	paint.shader = BOTTLE
	paint.set_shader_parameter(&"many", many)
	paint.set_shader_parameter(&"labels", load(LABELS))
	var radius := _outline(shape)[2].x
	paint.set_shader_parameter(&"label_at", Vector4(spec[1], spec[2], float(spec[3]) / radius, radius))
	paint.set_shader_parameter(&"neck", Vector2(spec[4], bottle_height(shape)))
	return paint


static func bottle_height(shape: String) -> float:
	return _outline(shape)[-1].y


static func one_bottle(shape: String, tint: Color, label: int, full := 0.8, light := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = bottle_mesh(shape)
	var paint := bottle_paint(shape)
	paint.set_shader_parameter(&"glass", tint)
	paint.set_shader_parameter(&"look", Vector4(label, full, light, 0))
	node.material_override = paint
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


## A drink to carry. F takes a sip, and the level goes down.
static func held(glass: BarGlass, title: String, taste: String, id := "") -> Held:
	var tall := BarGlass.height_of(glass.kind)
	var item := Held.new(StringName("drink:" + id), title, Vector3(0.09, tall, 0.09))
	item.pose = Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0.17, -0.18 - tall * 0.6, -0.42))
	item.add_child(glass)
	item.verb = "Sip"
	item.data = {"glass": glass, "taste": taste, "sips": 0}
	item.on_use = func(player: Player) -> void: _sip(item, player)
	return item


static func _sip(item: Held, player: Player) -> void:
	var glass := item.data.glass as BarGlass
	if glass.total() <= 0.0:
		return
	var left := glass.total()
	glass.sip(maxf(0.7, left * 0.22) if left > 1.0 else left)
	Sounds.play(player.camera, "bowling_bar_sip", Vector3(0, -0.1, -0.3), -10.0, randf_range(0.92, 1.08))
	if glass.ice > 0:
		Sounds.play(player.camera, "bowling_bar_clink", Vector3(0.1, -0.1, -0.3), -26.0, randf_range(1.2, 1.4))
	raise(item)
	item.data.sips = int(item.data.sips) + 1
	if int(item.data.sips) == 1:
		Captions.say(item, String(item.data.taste))
	if glass.total() <= 0.0:
		item.title = "Empty glass"
		item.verb = ""
		item.id = &"glass"
		Facts.announce(&"device_used", "drank_at_bar")
	Hands.of(player).describe()


## Brings the glass up and tips it, then lowers it again.
static func raise(item: Held) -> void:
	var still := Basis(Vector3.RIGHT, 0.1)
	var low: Vector3 = item.data.get("low", item.pose.origin)
	item.data["low"] = low
	var tween := item.create_tween().set_trans(Tween.TRANS_SINE)
	var move := func(part: float) -> void:
		item.pose.origin = low + Vector3(-0.08, 0.075, 0.1) * part
		item.basis = still * Basis(Vector3.RIGHT, 0.75 * part)
		if item.data.has("glass"):
			(item.data.glass as BarGlass).level_off()
	tween.tween_method(move, 0.0, 1.0, 0.28)
	tween.tween_interval(0.25)
	tween.tween_method(move, 1.0, 0.0, 0.4)


static func _outline(shape: String) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Array in BOTTLES[shape][0]:
		points.append(Vector2(point[0], point[1]))
	return points


static func _find(list: Array, id: String) -> Dictionary:
	for entry: Dictionary in list:
		if entry.id == id:
			return entry
	return {}


static func _same_parts(wanted: Dictionary, found: Dictionary) -> bool:
	for id: String in found:
		if not wanted.has(id) and float(found[id]) > 0.15:
			return false
	for id: String in wanted:
		var near := CLOSE if float(wanted[id]) >= 1.0 else 0.35
		if absf(float(found.get(id, 0.0)) - float(wanted[id])) > near or float(found.get(id, 0.0)) < 0.1:
			return false
	return true


static func _invent(mix: Dictionary) -> String:
	var words: Dictionary = data().invented
	var parts: Dictionary = mix.parts
	var ids := parts.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(parts[a]) > float(parts[b]))
	if ids.is_empty():
		return words.ice if bool(mix.ice) else words.cherries
	if ids.size() == 1:
		if (words.single as Dictionary).has(ids[0]):
			return words.single[ids[0]]
		return String(words.rocks if bool(mix.ice) else words.neat) % String(bottle(ids[0]).name)
	if ids.size() >= 6:
		return words.everything
	var number := _seed(parts) + int(mix.garnish.get("cherry", 0)) + 2 * int(mix.garnish.get("lemon", 0)) + String(mix.glass).length()
	return "The %s %s%s" % [_pick(words.first[ids[0]], number), _pick(words.second[ids[1]], number / 3), _pick(words.extra, number / 2)]


## The same mixture always gets the same name.
static func _seed(parts: Dictionary) -> int:
	var number := 0
	for id: String in parts:
		number += roundi(float(parts[id]) * 2.0) * (id.unicode_at(0) + id.length())
	return number


static func _pick(list: Array, number: int) -> String:
	return list[posmod(number, list.size())]


static func _with_article(title: String) -> String:
	if title.begins_with("The ") or title.contains("'s"):
		return title
	return ("an " if title[0] in "AEIOU" else "a ") + title


## The bar glass the player is carrying, or null.
static func glass_in_hand(from: Node) -> BarGlass:
	var item := Hands.carried(from)
	return item.data.get("glass") as BarGlass if item != null else null
