extends Prop
## A credenza with a lid that lifts on a mirrored bar: three decanters, glasses,
## a bucket of ice that has not melted, and a siphon.

const WELL := 0.56
const DRINKS: Array[Dictionary] = [
	{"name": "scotch", "tag": "SCOTCH", "color": "#8f4208", "taste": ["Smoke and good carpet.", "It goes down like an old agreement."]},
	{"name": "brandy", "tag": "BRANDY", "color": "#5c1606", "taste": ["Warm all the way to the parking garage.", "Plums, oak, a handshake."]},
	{"name": "Gene's", "tag": "GENE'S", "color": "#a08c34", "taste": ["Gene should see someone.", "Furniture polish, with notes of furniture."]}]

var is_open := false

var _lid: Node3D
var _lid_handle: Interactable
var _light: OmniLight3D
var _glow: MeshInstance3D
var _things: Array[Interactable] = []
var _decanters: Array[Node3D] = []
var _tongs: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.8, -0.235))
	Office80Brandt.clad(rounded(Vector3(1.44, 0.03, 0.5), 0.008, Vector3(0, 0.015, 0.24), "trim", _lid))
	box(Vector3(1.24, 0.004, 0.38), Vector3(0, -0.002, 0.23), "#c8d0d0 r0.04 m1", _lid)
	for i: int in 2:
		box(Vector3(0.006, 0.006, 0.38), Vector3(-0.207 + i * 0.414, -0.003, 0.23), Office80Brandt.BRASS, _lid)
	rounded(Vector3(0.12, 0.01, 0.014), 0.004, Vector3(0, 0.012, 0.495), Office80Brandt.BRASS, _lid)
	_lid_handle = handle("", Vector3(1.44, 0.05, 0.5), Vector3(0, 0.015, 0.24), func(_player: Player) -> void: _lift(not is_open), _lid)
	_glow = box(Vector3(1.0, 0.008, 0.012), Vector3(0, 0.776, -0.19), "#ffe2a8 r0.6 g2.5")
	_light = lamp(Vector3(0, 0.95, -0.02), Color(1, 0.82, 0.55), 0.35, 1.6)
	for i: int in DRINKS.size():
		_decanters.append(_decanter(i))
	var tumblers := pivot(Vector3(0.12, WELL + 0.004, 0.06))
	for i: int in 4:
		_tumbler(tumblers).position = Vector3((i % 2) * 0.095, 0, (i / 2) * 0.095 - 0.03)
	_use("Take a glass", Vector3(0.21, 0.12, 0.2), Vector3(0.047, 0.05, 0.015), _take_glass, tumblers)
	_ice()
	_siphon()
	_lift(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_lift(bool(state), true)


func _lift(open: bool, instant := false) -> void:
	is_open = open
	_lid_handle.prompt = "Close the bar" if open else "Lift the lid"
	for thing: Interactable in _things:
		thing.collision_layer = Interactable.LAYER if open else 0
	_light.visible = open
	_glow.visible = open
	var turn := -1.72 if open else 0.0
	if instant:
		_lid.rotation.x = turn
		return
	sound("office80_desk_drawer_open" if open else "office80_desk_drawer_close", Vector3(0, 0.8, 0), -8.0, 0.85)
	Office80Brandt.ease_in(_lid, ^"rotation:x", turn, 0.8)


func _use(prompt: String, size: Vector3, at: Vector3, action: Callable, parent: Node3D) -> Interactable:
	var made := handle(prompt, size, at, action, parent)
	_things.append(made)
	return made


func _decanter(which: int) -> Node3D:
	var root := pivot(Vector3(-0.56 + which * 0.17, WELL + 0.004, -0.06))
	var drink := DRINKS[which]
	lathe([Vector2(0, 0.006), Vector2(0.044, 0.006), Vector2(0.046, 0.012), Vector2(0.046, 0.08 - which * 0.012), Vector2(0, 0.08 - which * 0.012)], Vector3.ZERO, String(drink.color) + " r0.1", root)
	Office80Brandt.fuse(root)
	var crystal := "#dfe8ea r0.03 a0.28"
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.006), Vector2(0.05, 0.1), Vector2(0.036, 0.122), Vector2(0.016, 0.134), Vector2(0.015, 0.165), Vector2(0.024, 0.172)]), Blocks.material(crystal), 8), Vector3.ZERO, root)
	var stopper := part(Shapes.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.013, 0.01), Vector2(0.008, 0.014), Vector2(0.021, 0.03), Vector2(0.019, 0.043), Vector2(0, 0.055)]), Blocks.material("#dfe8ea r0.03 a0.5"), 8), Vector3(0, 0.166, 0), root)
	stopper.name = "Stopper"
	var hang := pivot(Vector3(0, 0.092, 0.0535), root)
	rounded(Vector3(0.05, 0.022, 0.0015), 0.0007, Vector3.ZERO, Office80Brandt.PLAQUE, hang)
	words(drink.tag, 0.0115, Vector3(0, 0, 0.0012), Office80Brandt.ENGRAVED, "serif_bold", hang)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.022, 0.009, 0), Vector3(side * 0.017, 0.045, -0.036)], 0.0007, Office80Brandt.BRASS, hang)
	_use("Pour " + String(drink.name), Vector3(0.12, 0.25, 0.12), Vector3(0, 0.11, 0), _pour.bind(which), root)
	return root


## A cut-glass tumbler, with its drink and ice hidden until poured.
static func _tumbler(home: Node3D) -> Node3D:
	var root := Node3D.new()
	home.add_child(root)
	for shape: Array in [
			[[Vector2(0, 0.0005), Vector2(0.034, 0.0005), Vector2(0.036, 0.004), Vector2(0.039, 0.085), Vector2(0.0365, 0.085), Vector2(0.034, 0.014), Vector2(0, 0.013)], "#dfe8ea r0.03 a0.26", "Glass"],
			[[Vector2(0, 0), Vector2(0.0335, 0), Vector2(0.0345, 0.03), Vector2(0, 0.03)], "#8f4208 r0.08 a0.9", "Drink"]]:
		var node := MeshInstance3D.new()
		node.name = shape[2]
		node.mesh = Shapes.lathe(PackedVector2Array(shape[0]), Blocks.material(shape[1]), 10 if shape[2] == "Glass" else 20)
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(node)
	(root.get_node(^"Drink") as Node3D).position.y = 0.0145
	(root.get_node(^"Drink") as Node3D).hide()
	for i: int in 3:
		var cube := MeshInstance3D.new()
		cube.name = "Ice%d" % i
		cube.mesh = Blocks.rounded_mesh(Vector3.ONE * 0.021, 0.004, "#e8f2f6 r0.05 a0.5")
		cube.position = Vector3(cos(i * 2.1) * 0.014, 0.03 + i * 0.008, sin(i * 2.1) * 0.014)
		cube.rotation = Vector3(i * 0.7, i, i * 0.4)
		cube.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(cube)
		cube.hide()
	return root


func _ice() -> void:
	var bucket := pivot(Vector3(0.41, WELL + 0.004, -0.02))
	lathe([Vector2(0, 0), Vector2(0.062, 0), Vector2(0.064, 0.005), Vector2(0.074, 0.12), Vector2(0.078, 0.124), Vector2(0.076, 0.128), Vector2(0.071, 0.124), Vector2(0.061, 0.03), Vector2(0, 0.03)], Vector3.ZERO, "#b8bcc0 r0.22 m1", bucket)
	for y: float in [0.03, 0.1]:
		lathe([Vector2(0.064 + y * 0.085, 0), Vector2(0.067 + y * 0.085, 0.002), Vector2(0.064 + y * 0.085, 0.004)], Vector3(0, y, 0), Office80Brandt.BRASS, bucket)
	Office80Brandt.fuse(bucket)
	var cubes := pivot(Vector3.ZERO, bucket)
	for i: int in 16:
		var cube := rounded(Vector3.ONE * 0.026, 0.005, Vector3(sin(i * 2.4) * 0.011 * sqrt(i), 0.088 + (i % 3) * 0.012, cos(i * 2.4) * 0.011 * sqrt(i)), "#e4f0f4 r0.06 a0.62", cubes)
		cube.rotation = Vector3(i, i * 1.7, i * 0.6)
	Office80Brandt.fuse(cubes)
	_tongs = pivot(Vector3(0.52, WELL + 0.008, 0.02))
	for side: float in [-1.0, 1.0]:
		var arm := pivot(Vector3.ZERO, _tongs)
		arm.name = "ArmA" if side < 0 else "ArmB"
		tube([Vector3(0, 0, -0.07), Vector3(side * 0.009, 0, -0.058), Vector3(side * 0.012, 0, 0.02), Vector3(side * 0.006, 0, 0.066)], 0.0026, "chrome", arm)
		rounded(Vector3(0.004, 0.014, 0.018), 0.0018, Vector3(side * 0.007, 0, 0.068), "chrome", arm)
		Office80Brandt.fuse(arm)
	_use("Add ice", Vector3(0.17, 0.17, 0.17), Vector3(0, 0.07, 0), _add_ice, bucket)
	_use("Click the tongs", Vector3(0.05, 0.04, 0.17), Vector3.ZERO, func(_player: Player) -> void:
		sound("office80_steel_tick", _tongs.position, -4.0)
		_squeeze(), _tongs)


func _squeeze() -> void:
	for arm: Node in _tongs.get_children():
		var side := -1.0 if arm.name == "ArmA" else 1.0
		if arm is Interactable:
			continue
		var click := create_tween()
		click.tween_property(arm, "rotation:y", -side * 0.07, 0.07)
		click.tween_property(arm, "rotation:y", 0.0, 0.1)


func _siphon() -> void:
	var root := pivot(Vector3(0.61, WELL + 0.004, -0.09))
	root.scale = Vector3.ONE * 0.92
	lathe([Vector2(0, 0), Vector2(0.041, 0), Vector2(0.043, 0.006), Vector2(0.043, 0.14), Vector2(0.03, 0.175), Vector2(0.017, 0.19)], Vector3.ZERO, "#2f6a66 r0.12", root)
	lathe([Vector2(0.018, 0), Vector2(0.02, 0.004), Vector2(0.018, 0.03), Vector2(0.01, 0.04), Vector2(0, 0.042)], Vector3(0, 0.188, 0), "chrome", root)
	tube([Vector3(0, 0.212, 0), Vector3(0, 0.215, 0.035), Vector3(0, 0.205, 0.05), Vector3(0, 0.18, 0.055)], 0.0055, "chrome", root)
	tube([Vector3(0, 0.23, -0.004), Vector3(0, 0.238, -0.03), Vector3(0, 0.22, -0.06)], 0.004, "chrome", root)
	Office80Brandt.fuse(root)
	words("SODA", 0.018, Vector3(0, 0.09, 0.0436), Color("e8dcc0"), "serif_bold", root).shaded = true
	_use("Add soda", Vector3(0.11, 0.25, 0.13), Vector3(0, 0.12, 0), func(player: Player) -> void:
		sound("office80_siphon", root.position, -8.0)
		var glass := Hands.of(player).item
		if _is_glass(glass):
			var drink: Dictionary = glass.data
			drink["soda"] = true
			_fill(glass, float(drink.get("level", 0.0)) + 0.3)
		else:
			Captions.say(self, "It fizzes at nobody.", 1.5), root)


func _is_glass(held: Held) -> bool:
	return held != null and held.id == &"office80_glass"


func _take_glass(player: Player) -> void:
	sound("office80_glass", Vector3(0.15, WELL, 0), -14.0)
	if _is_glass(Hands.of(player).item):
		Hands.of(player).discard()
		return
	var held := Held.new(&"office80_glass", "Glass", Vector3(0.08, 0.086, 0.08))
	_tumbler(held)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.15, -0.21, -0.4))
	held.on_use = _drink.bind(held)
	Hands.of(player).take(held)


func _pour(player: Player, which: int) -> void:
	if _busy:
		return
	var glass := Hands.of(player).item
	if not _is_glass(glass):
		Captions.say(self, "It wants a glass.", 1.5)
		return
	if float(glass.data.get("level", 0.0)) > 0.95:
		Captions.say(self, "Full. He would have kept going.", 1.6)
		return
	_busy = true
	var bottle := _decanters[which]
	var home := bottle.transform
	var stopper := bottle.get_node(^"Stopper") as Node3D
	stopper.hide()
	sound("office80_glass", bottle.position, -20.0, 1.3)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(bottle, "position", home.origin + Vector3(0, 0.12, 0.05), 0.3)
	tween.tween_property(bottle, "rotation:x", 1.35, 0.3)
	tween.tween_callback(func() -> void:
		sound("office80_desk_pour", bottle.position, -6.0)
		if is_instance_valid(glass):
			glass.data["drink"] = which
			_fill(glass, float(glass.data.get("level", 0.0)) + 0.4, 1.4))
	tween.tween_interval(1.5)
	tween.tween_property(bottle, "rotation:x", 0.0, 0.25)
	tween.tween_property(bottle, "transform", home, 0.3)
	tween.tween_callback(func() -> void:
		stopper.show()
		_busy = false)


func _fill(glass: Held, level: float, seconds := 0.5) -> void:
	level = clampf(level, 0.0, 1.0)
	glass.data["level"] = level
	var liquid := glass.get_child(0).get_node(^"Drink") as MeshInstance3D
	var tint := Color(String(DRINKS[int(glass.data.drink)].color)) if glass.data.has("drink") else Color("dfe8ea")
	if glass.data.has("soda"):
		tint = tint.lerp(Color("e8e4d0"), 0.35)
	liquid.material_override = Blocks.paint("#%s r0.08 a%.2f" % [tint.to_html(false), 0.88 if glass.data.has("drink") else 0.4])
	if not liquid.visible:
		liquid.scale.y = 0.02
		liquid.show()
	var tween := glass.create_tween()
	tween.tween_property(liquid, "scale:y", maxf(level * 1.9, 0.001), seconds)
	if level <= 0.0:
		tween.tween_callback(liquid.hide)
		glass.data.erase("drink")
		glass.data.erase("soda")
	glass.title = "Glass" if level <= 0.0 else ("Glass of " + (String(DRINKS[int(glass.data.drink)].name) if glass.data.has("drink") else "soda"))
	glass.verb = "" if level <= 0.0 else "Drink"
	var hands := glass.get_parent() as Hands
	if hands != null:
		hands.describe()


func _add_ice(player: Player) -> void:
	var glass := Hands.of(player).item
	if not _is_glass(glass):
		Captions.say(self, "Thirty-odd years, and it hasn't melted.", 2.0)
		return
	var count := int(glass.data.get("ice", 0))
	if count >= 3 or _busy:
		return
	_busy = true
	glass.data["ice"] = count + 1
	var home := _tongs.transform
	var over := Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 1.2), Vector3(0.43, WELL + 0.2, -0.01))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_tongs, "transform", over, 0.25)
	tween.tween_callback(func() -> void:
		_squeeze()
		sound("office80_tongs_ice", _tongs.position, -8.0))
	tween.tween_interval(0.3)
	tween.tween_callback(func() -> void:
		if is_instance_valid(glass):
			(glass.get_child(0).get_node("Ice%d" % count) as Node3D).show())
	tween.tween_property(_tongs, "transform", home, 0.3)
	tween.tween_callback(func() -> void: _busy = false)


func _drink(by: Player, glass: Held) -> void:
	var level := float(glass.data.get("level", 0.0))
	if level <= 0.0:
		return
	Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.2), -16.0, 0.75)
	if int(glass.data.get("ice", 0)) > 0:
		Sounds.play(by.camera, "office80_glass", Vector3(0, -0.1, -0.2), -20.0, 1.5)
	var sips := int(Facts.value("office80.sips", 0)) + 1
	Facts.put("office80.sips", sips)
	var taste := "Bubbles. Responsible bubbles."
	if glass.data.has("drink"):
		taste = (DRINKS[int(glass.data.drink)].taste as Array)[sips % 2]
	if sips == 9:
		taste = "Someone will want you at your best tomorrow."
	Captions.say(by, taste)
	var tip := glass.create_tween().set_trans(Tween.TRANS_SINE)
	var shape := glass.get_child(0) as Node3D
	tip.tween_property(shape, "rotation:x", 0.55, 0.25)
	tip.parallel().tween_property(shape, "position", Vector3(-0.1, 0.09, 0.1), 0.25)
	tip.tween_interval(0.35)
	tip.tween_callback(func() -> void: _fill(glass, level - 0.34 if level > 0.36 else 0.0, 0.2))
	tip.tween_property(shape, "rotation:x", 0.0, 0.25)
	tip.parallel().tween_property(shape, "position", Vector3.ZERO, 0.25)
