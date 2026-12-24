class_name RestKitchenSauces
extends RestKitchenWork
## The saucier's bench. Tip things from the jars into the copper pan, whisk, and taste.
## Five sauces are mothers and the rest are their daughters, as on the chart above.
## Everything is in data/restaurant/kitchen_sauces.json.

const PAN := Vector3(0.0, 0.945, 0.1)
const SPOON := Vector3(0.34, 0.905, 0.2)
const SLOPS := Vector3(-0.4, 0.902, 0.16)
const EYE := Vector3(0, 1.68, 1.02)

## What is in the pan, in the order it went in, and how smooth it is.
var parts: Array[String] = []
var smooth := 0.0
var found: Array[String] = []

var _data: Dictionary = {}
var _jars: Dictionary[String, Node3D] = {}
var _homes: Dictionary[String, Vector3] = {}
var _colors: Dictionary[String, Color] = {}
var _sauce: MeshInstance3D
var _paint: StandardMaterial3D
var _lumps: Array[MeshInstance3D] = []
var _whisk: Node3D
var _spoon: Node3D
var _slate: Label3D
var _flame: MeshInstance3D
var _simmer: AudioStreamPlayer3D
var _busy := false
var _swish := 0.0
var _beat := 0.0


func _ready() -> void:
	remember()
	_data = Building.read_json("res://data/restaurant/kitchen_sauces.json")
	top = 1.06
	reach = Rect2(-1.15, -0.3, 2.3, 0.65)
	var jars: Array = _data.jars
	for i: int in jars.size():
		var jar: Dictionary = jars[i]
		_colors[jar.id] = Color(String(jar.color).split(" ")[0])
		_add_jar(jar, Vector3(-1.0 + (i % 9) * 0.25, 1.63 if i < 9 else 1.33, -0.235), i)
	await FloorManager.breathe(self)
	_build()
	open_station("Make a sauce", Vector3(2.2, 0.95, 0.3), Vector3(0, 1.42, 0.05), EYE, Vector3(0, 1.22, -0.1), 62.0)
	for jar: Dictionary in jars:
		thing(jar.id, jar.name, _homes[jar.id] + Vector3(0, 0.08, 0), 0.11)
	thing("pan", "", PAN + Vector3(0, 0.08, 0), 0.14)
	thing("spoon", "Tasting spoon", SPOON + Vector3(0.02, 0.04, 0), 0.09)
	thing("slops", "Slops", SLOPS + Vector3(0, 0.06, 0), 0.1)
	Blocks.light_from_probes(self)
	_show()


func capture() -> Variant:
	return {"parts": parts, "smooth": smooth, "found": found}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	parts.assign(was.get("parts", []))
	smooth = float(was.get("smooth", 0.0))
	found.assign(was.get("found", []))
	_show()


## The sauce these parts make, or an empty dictionary.
func recipe() -> Dictionary:
	for sauce: Dictionary in _data.sauces:
		if _missing(sauce).is_empty() and (sauce.parts as Array).size() == parts.size():
			return sauce
	return {}


func _missing(sauce: Dictionary) -> Array:
	return (sauce.parts as Array).filter(func(id: String) -> bool: return not parts.has(id))


# --- Building


func _add_jar(jar: Dictionary, at: Vector3, i: int) -> void:
	var node := pivot(at)
	var paint := String(jar.color)
	var wet: bool = jar.id in ["milk", "white_stock", "brown_stock", "cream", "white_wine", "red_wine"]
	if wet: # Liquids stand in bottles and jugs.
		part(RestKitchen.turned([0, 0, 0.042, 0, 0.045, 0.01, 0.045, 0.1, 0.02, 0.135, 0.017, 0.165, 0.021, 0.17, 0, 0.172], paint, 16), Vector3.ZERO, node)
		part(RestKitchen.turned([0, 0.17, 0.014, 0.17, 0.016, 0.19, 0, 0.195], "#a8825a r0.9", 10), Vector3.ZERO, node)
	else:
		part(RestKitchen.turned([0, 0, 0.05, 0, 0.054, 0.01, 0.054, 0.095, 0.049, 0.11, 0.046, 0.11], RestKitchen.CHINA, 18), Vector3.ZERO, node)
		part(RestKitchen.turned([0.047, 0.1, 0.03, 0.115, 0, 0.12], paint, 16), Vector3.ZERO, node)
	var wide := 0.046 if wet else 0.055
	part(RestKitchen.turned([wide, 0.03, wide, 0.075], RestKitchen.CREAM, 18), Vector3.ZERO, node)
	var label := words(String(jar.name).replace(" ", "\n"), 0.017 if String(jar.name).length() < 9 or " " in String(jar.name) else 0.0145, Vector3(0, 0.053, wide + 0.001), Color("2a1c14"), "serif", node)
	label.line_spacing = -14.0
	label.visibility_range_end = 5.0
	node.rotation.y = 0.06 * sin(i * 2.4)
	_jars[jar.id] = node
	_homes[jar.id] = at


func _build() -> void:
	part(RestKitchen.kept("sauce_stove", func() -> Mesh:
		var ring: Array = [[RestKitchen.turned([0.1, 0, 0.125, 0, 0.125, 0.012, 0.1, 0.012], RestKitchen.IRON, 24), Vector3(0, 0.02, 0)], [RestKitchen.turned([0, 0, 0.05, 0, 0.055, 0.012, 0, 0.012], RestKitchen.BRASS, 18), Vector3.ZERO]]
		for i: int in 3:
			var side := Vector3(cos(i * TAU / 3.0 + 0.5), 0, sin(i * TAU / 3.0 + 0.5))
			ring.append([RestKitchen.bar([side * 0.13, side * 0.11 + Vector3(0, 0.028, 0), side * 0.055 + Vector3(0, 0.03, 0)], 0.005, RestKitchen.IRON), Vector3.ZERO])
		return RestKitchen.join(ring)), PAN - Vector3(0, 0.043, 0))
	_flame = part(RestKitchen.flames(), PAN - Vector3(0, 0.034, 0))
	_flame.scale = Vector3(0.6, 0.6, 0.6)
	_flame.hide()
	part(RestKitchen.kept("sauce_pan", func() -> Mesh:
		return RestKitchen.join([[RestKitchen.turned([0, 0, 0.09, 0, 0.1, 0.012, 0.118, 0.085, 0.123, 0.088], RestKitchen.COPPER, 28), Vector3.ZERO], [RestKitchen.turned([0.122, 0.088, 0.112, 0.082, 0.094, 0.012, 0, 0.008], RestKitchen.TIN, 28), Vector3.ZERO],
			[RestKitchen.bar([Vector3(-0.09, 0.07, 0.06), Vector3(-0.13, 0.085, 0.09), Vector3(-0.27, 0.105, 0.17)], 0.0085, RestKitchen.IRON), Vector3.ZERO]])), PAN)
	_paint = RestKitchen.wet(Color.WHITE, 0.16)
	_sauce = cylinder(0.098, 0.004, PAN + Vector3(0, 0.03, 0), RestKitchen.CHINA)
	_sauce.material_override = _paint
	for i: int in 9:
		_lumps.append(part(RestKitchen.orb(Vector3(0.02, 0.012, 0.018), "#efe4c8 r0.6", 8), PAN + Vector3(cos(i * 2.4) * 0.028 * sqrt(float(i)), 0.03, sin(i * 2.4) * 0.028 * sqrt(float(i)))))
	_whisk = pivot(PAN + Vector3(0.05, 0.02, 0.02))
	var wires: Array = [[Blocks.cylinder_mesh(Vector3(0.014, 0.15, 0.014), RestKitchen.OAK), Vector3(0, 0.185, 0)]]
	for i: int in 4:
		var side := Vector3(cos(i * PI / 4.0), 0, sin(i * PI / 4.0))
		wires.append([RestKitchen.bar([Vector3(0, 0.12, 0), side * 0.024 + Vector3.UP * 0.045, side * 0.018 + Vector3.UP * 0.004, side * -0.018 + Vector3.UP * 0.004, side * -0.024 + Vector3.UP * 0.045, Vector3(0, 0.12, 0)], 0.0015, RestKitchen.TIN, 4), Vector3.ZERO])
	part(RestKitchen.join(wires), Vector3.ZERO, _whisk)
	_spoon = pivot(SPOON)
	part(RestKitchen.join([[RestKitchen.turned([0, 0, 0.018, 0.004, 0.025, 0.011, 0.023, 0.011, 0.016, 0.006, 0, 0.002], RestKitchen.SILVER, 14), Vector3.ZERO], [RestKitchen.bar([Vector3(0.024, 0.01, 0), Vector3(0.07, 0.016, 0), Vector3(0.17, 0.006, 0.02)], 0.0035, RestKitchen.SILVER), Vector3.ZERO]]), Vector3.ZERO, _spoon)
	part(RestKitchen.turned([0, 0, 0.055, 0, 0.07, 0.1, 0.066, 0.1, 0.05, 0.006, 0, 0.006], RestKitchen.COPPER), SLOPS)
	# The slate that keeps count.
	var slate := pivot(Vector3(0.86, 1.03, 0.08))
	slate.rotation = Vector3(-0.2, -0.25, 0)
	part(RestKitchen.block(Vector3(0.36, 0.25, 0.012), RestKitchen.DARK, 0.004), Vector3.ZERO, slate)
	box(Vector3(0.33, 0.22, 0.004), Vector3(0, 0, 0.006), "#1b2220 r0.9", slate)
	_slate = words("", 0.027, Vector3(0, 0, 0.009), Color(0.92, 0.92, 0.86), "hand", slate)
	_slate.width = 0.31 / _slate.pixel_size
	_slate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slate.line_spacing = -6.0
	_simmer = loop("loop_hotel_simmer", PAN, -22.0, 6.0)


# --- At work


func _begin() -> void:
	work.say_hint("Click a jar to add it.  Hold over the pan to whisk.  Then taste      [Q]  Step back")


func _end() -> void:
	_simmer.stop()
	_flame.hide()


func _offers(id: String) -> String:
	if _busy:
		return ""
	match id:
		"pan":
			return "Hold to whisk" if not parts.is_empty() and smooth < 1.0 else ""
		"spoon":
			return "Taste" if not parts.is_empty() else ""
		"slops":
			return "Start again" if not parts.is_empty() else ""
	return "" if parts.has(id) else "Add"


func _click(id: String) -> void:
	if _busy or id.is_empty():
		return
	match id:
		"pan":
			return
		"spoon":
			taste()
		"slops":
			parts.clear()
			smooth = 0.0
			sound("splat", SLOPS, -12.0, 0.8)
			_show()
		_:
			if not parts.has(id):
				add(id)


func add(id: String) -> void:
	_busy = true
	var jar := _jars[id]
	var home := _homes[id]
	var over := PAN + Vector3(0.1, 0.19, -0.02)
	var tip := create_tween().set_trans(Tween.TRANS_SINE)
	tip.tween_property(jar, "position", (home + over) / 2.0 + Vector3(0, 0.05, 0.12), 0.18)
	tip.tween_property(jar, "position", over, 0.18)
	tip.tween_property(jar, "rotation:z", 2.0, 0.2)
	tip.tween_callback(func() -> void:
		parts.append(id)
		smooth = 0.0 if parts.size() > 1 else 1.0
		sound("hotel_pour" if id in ["milk", "white_stock", "brown_stock", "cream", "white_wine", "red_wine"] else "splat", PAN, -14.0, randf_range(1.1, 1.3))
		_show())
	tip.tween_interval(0.25)
	tip.tween_property(jar, "rotation:z", 0.0, 0.18)
	tip.tween_property(jar, "position", (home + over) / 2.0 + Vector3(0, 0.05, 0.12), 0.16)
	tip.tween_property(jar, "position", home, 0.16)
	tip.tween_callback(func() -> void:
		_busy = false
		sound("hotel_china", home, -24.0, 1.2))


## Chef Odile's verdict, though she isn't here.
func taste() -> void:
	var lift := create_tween().set_trans(Tween.TRANS_SINE)
	lift.tween_property(_spoon, "position", PAN + Vector3(0.02, 0.05, 0.03), 0.2)
	lift.tween_property(_spoon, "position", EYE + Vector3(0.03, -0.16, -0.28), 0.35)
	lift.tween_property(_spoon, "position", SPOON, 0.35)
	sound("hotel_clink", PAN, -20.0, 1.3)
	if parts.size() > 1 and smooth < 0.7:
		Captions.say(self, "Odile: “Lumps. The whisk is right there.”")
		return
	var sauce := recipe()
	if not sauce.is_empty():
		var first := not found.has(String(sauce.id))
		if first:
			found.append(String(sauce.id))
			sound("hotel_bell_3", PAN, -18.0)
		Captions.say(self, "%s. Odile: “%s”" % [sauce.name, sauce.verdict], 6.5)
		_show()
		return
	if parts.size() == 1 and (_data.plain as Dictionary).has(parts[0]):
		Captions.say(self, "Odile: “%s”" % _data.plain[parts[0]], 5.0)
		return
	# Something near? She says what it wants, never how to do it.
	for each: Dictionary in _data.sauces:
		var wants := _missing(each)
		if wants.size() == 1 and (each.parts as Array).size() == parts.size() + 1:
			Captions.say(self, "Odile: “It is nearly %s. It is waiting for one more thing.”" % each.name, 5.0)
			return
	Captions.say(self, "Odile: “%s”" % (_data.odd as Array).pick_random(), 5.0)


func _work(delta: float) -> void:
	_beat += delta
	var over := Vector2(hand.x - PAN.x, hand.z - PAN.z).length() < 0.2
	var whisks := over and is_working() and not parts.is_empty() and not _busy
	if whisks:
		var before := smooth
		smooth = minf(smooth + effort * 0.55, 1.0)
		_swish -= effort
		if _swish < 0.0:
			_swish = 0.26
			sound("restaurant_kitchen_whisk", PAN, -14.0, randf_range(1.0, 1.25))
		if before < 1.0 and smooth >= 1.0:
			Captions.say(self, "Smooth.")
		var way := Vector3(hand.x - PAN.x, 0, hand.z - PAN.z).limit_length(0.06)
		if not down:
			way = Vector3(cos(_beat * 9.0), 0, sin(_beat * 9.0)) * 0.05
		_whisk.position = PAN + way + Vector3(0, 0.015, 0)
		_whisk.rotation = Vector3(way.z * 3.0, 0, -way.x * 3.0)
		_show()
	else:
		_whisk.position = _whisk.position.lerp(PAN + Vector3(0.05, 0.012, 0.02), minf(delta * 6.0, 1.0))
		_whisk.rotation = Vector3(0.25, 0, -0.45)
	RestKitchen.play(_simmer, not parts.is_empty())
	_flame.visible = not parts.is_empty()


func _show() -> void:
	var full := 0.02 + 0.011 * minf(parts.size(), 5)
	_sauce.visible = not parts.is_empty()
	_sauce.position.y = PAN.y + full
	_sauce.scale = Vector3.ONE * (0.97 + 0.16 * full / 0.075)
	var colors: Array[Color] = []
	for id: String in parts:
		colors.append(_colors.get(id, Color.WHITE))
	if not colors.is_empty():
		var sauce := recipe()
		var mixed := RestKitchen.blend(colors)
		_paint.albedo_color = mixed.lerp(Color(String(sauce.color)), smooth) if not sauce.is_empty() else mixed
	for i: int in _lumps.size():
		_lumps[i].visible = parts.size() > 1 and smooth < 0.95 - i * 0.05
		_lumps[i].position.y = PAN.y + full + 0.003
		_lumps[i].material_override = Blocks.material("#" + colors[i % colors.size()].to_html(false) + " r0.6") if not colors.is_empty() else null
	var last := ""
	for sauce: Dictionary in _data.sauces:
		if not found.is_empty() and sauce.id == found[-1]:
			last = sauce.name
	_slate.text = "Sauces met: %d of %d\nLast: %s" % [found.size(), (_data.sauces as Array).size(), last] if not found.is_empty() else "Sauces met: none.\nBegin with butter and flour."
