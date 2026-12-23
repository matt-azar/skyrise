extends Prop
## The wall of bottles: lit shelves with a switch, two cupboards, a set of drawers and one bottle nobody pours.

const SHELF := 0.028 # From a shelf's underside to what the bottles stand on.
const WARM := Color("ffb469")
const LOW: Array[float] = [1.06, 1.42, 1.78]
## Shape, glass and label of everything on the shelves.
const STOCK: Array[Array] = [
	["round", "#8a3f12", 1], ["round", "#6e2e0c", 8], ["round", "#a8661a", 10], ["round", "#5a1f0c", 15], ["tall", "#3a0d10", 3], ["tall", "#1c469c", 5],
	["tall", "#2c4a34", 13], ["tall", "#54300f", 8], ["slim", "#8a1020", 6], ["slim", "#4a2c66", 9], ["slim", "#28503a", 11], ["slim", "#b98a2a", 14],
	["squat", "#a8641c", 2], ["squat", "#b8541a", 4], ["squat", "#64240f", 10], ["square", "#54806c", 0], ["square", "#8d9f9c", 13], ["square", "#9a7a2c", 14],
]

var lit := true

var _paints: Array[ShaderMaterial] = []
var _glow: StandardMaterial3D
var _lamps: Array[OmniLight3D] = []
var _switch: Interactable
var _leaves: Array[Dictionary] = [] # Doors and drawers: node, handle, open, what it does.


func _ready() -> void:
	remember()
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = Color("ffd9a0")
	_glow.emission_enabled = true
	_glow.emission = Color("ffc27a")
	for bay: Vector2 in [Vector2(-2.69, -0.93), Vector2(0.93, 2.69)]:
		for y: float in LOW:
			_light_shelf(bay, y)
	_light_shelf(Vector2(-0.87, 0.87), LOW[2])
	_strip(Vector3(5.3, 0.012, 0.05), Vector3(0, 2.264, 0.06))
	_stock_shelves()
	_set_glasses()
	for x: float in [-1.8, 1.8]:
		_lamps.append(lamp(Vector3(x, 1.75, 0.45), WARM, 0.9, 3.2))
	box(Vector3(0.07, 0.11, 0.008), Vector3(0.9, 1.2, 0.055), "#b08a3c r0.28 m1")
	box(Vector3(0.012, 0.026, 0.018), Vector3(0.9, 1.2, 0.063), "#efe2c6 r0.5")
	_switch = handle("", Vector3(0.1, 0.16, 0.06), Vector3(0.9, 1.2, 0.07), func(_player: Player) -> void:
		sound("click", Vector3(0.9, 1.2, 0.07), -10.0)
		_light(not lit))
	_make_cupboards()
	_reserve()
	_light(true)


func capture() -> Variant:
	return {"lit": lit, "open": _leaves.map(func(leaf: Dictionary) -> bool: return leaf.open)}


func restore(state: Variant) -> void:
	_light(bool(state.lit))
	for i: int in mini(_leaves.size(), (state.open as Array).size()):
		_move(_leaves[i], bool(state.open[i]), true)


func _light(now: bool) -> void:
	lit = now
	_switch.prompt = "Turn off the shelf lights" if now else "Turn on the shelf lights"
	_glow.emission_energy_multiplier = 0.95 if now else 0.0
	_glow.albedo_color = Color("ffd9a0") if now else Color("8a7a62")
	for paint: ShaderMaterial in _paints:
		paint.set_shader_parameter(&"shelf_light", 1.0 if now else 0.0)
	for light: OmniLight3D in _lamps:
		light.visible = now


func _light_shelf(bay: Vector2, y: float) -> void:
	_strip(Vector3(bay.y - bay.x - 0.02, 0.006, 0.25), Vector3((bay.x + bay.y) / 2.0, y + SHELF - 0.003, -0.09))


func _strip(size: Vector3, at: Vector3) -> void:
	box(size, at, "#ffd9a0").material_override = _glow


func _stock_shelves() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 62
	var by_shape: Dictionary[String, Array] = {}
	for shelf: Array in [[-2.69, -0.93, 0], [-2.69, -0.93, 1], [-2.69, -0.93, 2], [0.93, 2.69, 0], [0.93, 2.69, 1], [0.93, 2.69, 2], [-0.87, 0.87, 2]]:
		var x: float = shelf[0] + 0.075
		var last := -1
		while x < float(shelf[1]) - 0.06:
			var pick := random.randi_range(0, STOCK.size() - 1)
			if pick == last:
				pick = (pick + 4) % STOCK.size()
			last = pick
			for twin: int in (2 if random.randf() < 0.3 else 1): # Sometimes two of a kind, as bars keep them.
				if x > float(shelf[1]) - 0.06:
					break
				if shelf[2] != 2 or x < -0.12 or x > 0.12: # The reserve stands alone in the middle.
					var kind: Array = STOCK[pick]
					var turn := random.randf_range(-0.25, 0.25)
					var spot := Transform3D(Basis.IDENTITY, Vector3(x, LOW[int(shelf[2])] + SHELF, random.randf_range(-0.09, -0.02)))
					by_shape.get_or_add(kind[0], []).append([spot, Color(String(kind[1])), Color(kind[2], random.randf_range(0.35, 0.95), 0.55, turn)])
				x += random.randf_range(0.094, 0.125)
	for shape: String in by_shape:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = BarDrinks.bottle_mesh(shape)
		many.instance_count = by_shape[shape].size()
		for i: int in many.instance_count:
			many.set_instance_transform(i, by_shape[shape][i][0])
			many.set_instance_color(i, (by_shape[shape][i][1] as Color).srgb_to_linear())
			many.set_instance_custom_data(i, by_shape[shape][i][2])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = BarDrinks.bottle_paint(shape, true)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)
		_paints.append(node.material_override)


## Clean glasses in rows on the counter below the shelves.
func _set_glasses() -> void:
	for set_: Array in [["coupe", -2.5, 6], ["rocks", -1.75, 7], ["highball", 1.35, 7], ["pint", 2.05, 5]]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = Shapes.lathe(BarGlass.outline(set_[0], false), BarGlass.clear_glass(), 20)
		many.instance_count = int(set_[2]) * 2
		for i: int in many.instance_count:
			many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(float(set_[1]) + (i % int(set_[2])) * 0.102, 0.922, -0.13 + (i / int(set_[2])) * 0.1)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)


func _make_cupboards() -> void:
	for middle: float in [-1.65, 1.65]:
		for side: float in [-1.0, 1.0]:
			_make_door(middle, side)
	for i: int in 3:
		_make_drawer(-0.85, 0.755 - i * 0.255)
	# Left: spare glasses. Right: tins and a crate.
	for i: int in 8:
		_shade("highball" if i < 4 else "rocks", Vector3(-1.98 + (i % 4) * 0.21, 0.122 if i < 4 else 0.49, -0.02))
	for i: int in 5:
		cylinder(0.05, 0.12, Vector3(1.3 + i * 0.16, 0.182, -0.03 - 0.06 * (i % 2)), ["#a8322a r0.4 m0.3", "#d9a030 r0.4 m0.3", "#1d6b6e r0.4 m0.3"][i % 3])
	rounded(Vector3(0.5, 0.2, 0.3), 0.01, Vector3(1.65, 0.59, -0.02), "#a87c4c r0.8")
	words("EMPTIES", 0.05, Vector3(1.65, 0.59, 0.131), Color("2c1a10"), "bold")


func _shade(kind: String, at: Vector3) -> void:
	var glass := part(Shapes.lathe(BarGlass.outline(kind, false), BarGlass.clear_glass(), 18), at)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_door(middle: float, side: float) -> void:
	var hinge := pivot(Vector3(middle + side * 0.484, 0.49, 0.226))
	var center := Vector3(-side * 0.241, 0, 0)
	rounded(Vector3(0.476, 0.73, 0.02), 0.004, center, "bowling_walnut", hinge)
	tube([center + Vector3(-side * 0.19, -0.07, 0.01), center + Vector3(-side * 0.19, -0.06, 0.032), center + Vector3(-side * 0.19, 0.06, 0.032), center + Vector3(-side * 0.19, 0.07, 0.01)], 0.006, "#b08a3c r0.28 m1", hinge)
	var leaf := {"node": hinge, "open": false, "title": "the cupboard", "path": "rotation:y", "far": side * 1.75, "near": 0.0}
	leaf["handle"] = handle("", Vector3(0.47, 0.72, 0.05), center + Vector3(0, 0, 0.012), func(_player: Player) -> void: _move(leaf, not leaf.open), hinge)
	_leaves.append(leaf)
	_move(leaf, false, true)


func _make_drawer(x: float, y: float) -> void:
	var tray := pivot(Vector3(x, y, 0.226))
	rounded(Vector3(0.56, 0.235, 0.02), 0.004, Vector3.ZERO, "bowling_walnut", tray)
	rounded(Vector3(0.18, 0.014, 0.022), 0.005, Vector3(0, 0.04, 0.02), "#b08a3c r0.28 m1", tray)
	box(Vector3(0.52, 0.01, 0.38), Vector3(0, -0.09, -0.2), "maple", tray)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.14, 0.38), Vector3(side * 0.255, -0.03, -0.2), "maple", tray)
	box(Vector3(0.52, 0.14, 0.01), Vector3(0, -0.03, -0.385), "maple", tray)
	var leaf := {"node": tray, "open": false, "title": "the drawer", "path": "position:z", "far": 0.226 + 0.3, "near": 0.226}
	leaf["handle"] = handle("", Vector3(0.56, 0.23, 0.05), Vector3(0, 0, 0.015), func(_player: Player) -> void: _move(leaf, not leaf.open), tray)
	match _leaves.size():
		4:
			var note := Document.new()
			note.text = "bowling_bar/sal"
			note.position = Vector3(-0.08, -0.08, -0.2)
			note.rotation.y = 0.2
			note.enabled = false
			tray.add_child(note)
			leaf["inside"] = note
		5:
			for i: int in 6: # Coasters.
				cylinder(0.046, 0.004, Vector3(0.05, -0.08 + i * 0.0045, -0.15), "#efe2c6 r0.8" if i % 2 == 0 else "#1d6b6e r0.8", tray)
		6:
			for i: int in 3:
				rounded(Vector3(0.3, 0.02, 0.24), 0.008, Vector3(0, -0.075 + i * 0.021, -0.17), "#e8e0d0 r0.95", tray)
				box(Vector3(0.02, 0.0205, 0.242), Vector3(0.09, -0.075 + i * 0.021, -0.17), "#a8322a r0.95", tray)
	_leaves.append(leaf)
	_move(leaf, false, true)


func _move(leaf: Dictionary, now: bool, instant := false) -> void:
	leaf.open = now
	(leaf.handle as Interactable).prompt = ("Close " if now else "Open ") + String(leaf.title)
	if leaf.has("inside"):
		(leaf.inside as Interactable).enabled = now
	var node := leaf.node as Node3D
	if instant:
		node.set_indexed(NodePath(String(leaf.path)), leaf.far if now else leaf.near)
		return
	sound("door_open" if now else "door_close", node.position, -16.0, 1.5)
	create_tween().tween_property(node, NodePath(String(leaf.path)), leaf.far if now else leaf.near, 0.4).set_trans(Tween.TRANS_SINE)


## Mr. Pell's own bottle, sealed, on the middle of the top shelf.
func _reserve() -> void:
	var at := Vector3(0, LOW[2] + SHELF, -0.05)
	var bottle := BarDrinks.one_bottle("square", Color("#7a3210"), 15, 0.62, 0.5)
	bottle.position = at
	add_child(bottle)
	_paints.append(bottle.material_override)
	handle("Look at the reserve", Vector3(0.14, 0.3, 0.12), at + Vector3(0, 0.13, 0), func(_player: Player) -> void:
		sound("bowling_bar_clink", at, -16.0, 0.7)
		Captions.say(self, "Sealed in 1962. It is a third gone."))
