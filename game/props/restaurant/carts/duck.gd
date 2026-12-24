class_name RestCartsDuck
extends RestCartsTrolley
## The silver duck press. Lift the breasts, press what is left until the juice runs, thicken
## the juice over a spirit flame, add cognac, and spoon it over. There is always another duck
## under the cloche. Every one gets a number, as it has since 1900.

enum { COVERED, WHOLE, CARVED, LOADED, SAUCE, NAPPED }

const LONG := 1.9
const DEEP := 0.62
const TURNS := 4.2 # Of the wheel, from the top to the bottom.
const SCREW_FROM := 0.42 # The plate at the end of the screw, above the trolley's top.
const SCREW_TO := 0.18
const DRUM := Vector3(0, TOP + 0.105, -0.06)
const PLATTER := Vector3(0.44, TOP + 0.007, -0.08)
const DISH := Vector3(0.5, TOP, 0.155)
const BOAT := Vector3(0, TOP, 0.155)
const PAN := Vector3(-0.52, TOP + 0.12, 0.02)
const COGNAC := Vector3(-0.83, TOP, -0.1)
const SPOON := Vector3(-0.25, TOP + 0.012, 0.13)
const WHEEL_WIDE := 0.17
const REDUCES_IN := 17.0 # Seconds until the sauce is right.

var step := COVERED
## How far the press is down, and how much of the juice has reached the pan.
var pressed := 0.0
var juice := 0.0
## How far the sauce is reduced. 1 is right.
var sauce := 0.0
var cognac := 0
var smooth := 0.0
var lit := false
var number := 0

var _press_parts: Node3D
var _wheel: Node3D
var _screw: Node3D
var _spin := 0.0
var _tooth := 0
var _groaned := 0
var _last_way := Vector2.ZERO
var _cloche: Node3D
var _bird: Node3D
var _carcass: Node3D
var _slices: Node3D
var _boat: Node3D
var _boat_fill: MeshInstance3D
var _drip: MeshInstance3D
var _pan: Node3D
var _sauce: MeshInstance3D
var _paint: ShaderMaterial
var _flame: MeshInstance3D
var _flare: Array[MeshInstance3D] = []
var _flaring := 0.0
var _spoon: Node3D
var _bottle: Node3D
var _card: Node3D
var _served: Node3D
var _steam: MeshInstance3D
var _smoke: MeshInstance3D
var _simmer: AudioStreamPlayer3D
var _thick: AudioStreamPlayer3D
var _dripping: AudioStreamPlayer3D
var _burning: AudioStreamPlayer3D
var _swirl := 0.0
var _stirred := 0.0


func _ready() -> void:
	remember()
	_set_up(LONG, DEEP)
	paper("restaurant_carts/duck", Vector3(-0.2, 0.545, DEEP / 2.0 + 0.012))
	_build_press()
	await FloorManager.breathe(self)
	_build_birds()
	await FloorManager.breathe(self)
	_build_pan()
	_add_station("Work the duck press", Vector3(1.6, 0.8, 0.5), Vector3(-0.05, TOP + 0.42, 0), Vector3(0, 1.74, 1.16), Vector3(0, 1.08, -0.05))
	thing("wheel", "The wheel", _wheel, Vector3(0, TOP + 0.86, -0.06), Vector2(0.42, 0.13), true)
	thing("cloche", "Silver cloche", _cloche, PLATTER + Vector3(0, 0.08, 0), Vector2(0.32, 0.2))
	thing("bird", "Duck, roasted and rested", _bird, PLATTER + Vector3(0, 0.05, 0), Vector2(0.3, 0.14))
	thing("carcass", "What is left of the duck", _carcass, PLATTER + Vector3(0, 0.04, 0), Vector2(0.28, 0.11))
	thing("boat", "Sauceboat", _boat, BOAT + Vector3(0, 0.03, 0.02), Vector2(0.17, 0.09))
	thing("burner", "Spirit lamp", _flame.get_parent() as Node3D, Vector3(PAN.x, TOP + 0.05, 0.08), Vector2(0.18, 0.09))
	thing("pan", "Copper pan", _pan, PAN + Vector3(0, 0.02, 0), Vector2(0.27, 0.09)).lift = 0.13
	thing("cognac", "Cognac", _bottle, COGNAC + Vector3(0, 0.12, 0), Vector2(0.11, 0.27))
	thing("spoon", "Sauce spoon", _spoon, SPOON + Vector3(0, 0.01, 0), Vector2(0.24, 0.08), true)
	thing("dish", "The plate", _slices.get_parent() as Node3D, DISH + Vector3(0, 0.02, 0.0), Vector2(0.28, 0.1)).lift = 0.12
	Blocks.light_from_probes(self)
	_refresh()


# --- Building


func _build_press() -> void:
	var silver := Blocks.material(RestCartsKit.SILVER)
	var gilt := Blocks.material(RestCartsKit.GILT)
	_press_parts = pivot(Vector3(0, TOP, -0.06))
	_screw = pivot(Vector3.ZERO, _press_parts)
	# The plate, and a screw with a thread that can be seen to turn.
	var parts: Array = [[RestCartsKit.turned([Vector2(0, 0), Vector2(0.074, 0), Vector2(0.077, 0.004), Vector2(0.077, 0.014), Vector2(0.05, 0.02), Vector2(0.026, 0.045), Vector2(0.016, 0.05), Vector2(0.016, 0.42), Vector2(0, 0.42)], silver, 28), Vector3.ZERO]]
	var thread := PackedVector3Array()
	for i: int in 241:
		thread.append(Vector3(cos(i * TAU / 20.0) * 0.0165, 0.05 + 0.36 * i / 240.0, sin(i * TAU / 20.0) * 0.0165))
	parts.append([Shapes.tube(thread, 0.0036, silver, 5), Vector3.ZERO])
	part(RestCartsKit.gather(parts), Vector3.ZERO, _screw)
	_wheel = pivot(Vector3(0, 0.42, 0), _screw)
	parts = []
	var rim := PackedVector3Array()
	for i: int in 41:
		rim.append(Vector3(cos(TAU * i / 40.0), 0, sin(TAU * i / 40.0)) * WHEEL_WIDE)
	parts.append([Shapes.tube(rim, 0.0115, silver, 10), Vector3.ZERO])
	for i: int in 5: # Spokes like the stems of lilies, and a bud on the rim between each pair.
		var turn := Basis(Vector3.UP, TAU * i / 5.0)
		var stem: Array[Vector3] = [turn * Vector3(0.02, 0.012, 0), turn * Vector3(0.07, 0.02, 0.03), turn * Vector3(0.12, 0.012, 0.022), turn * Vector3(WHEEL_WIDE, 0, 0)]
		parts.append([Shapes.tube(RestCartsKit.bend(stem, 5), 0.0075, silver, 8), Vector3.ZERO])
		var curl: Array[Vector3] = [turn * Vector3(0.085, 0.02, 0.031), turn * Vector3(0.11, 0.022, 0.06), turn * Vector3(0.13, 0.018, 0.055), turn * Vector3(0.125, 0.018, 0.04)]
		parts.append([Shapes.tube(RestCartsKit.bend(curl, 4), 0.0035, gilt, 6), Vector3.ZERO])
		var knob := Basis(Vector3.UP, TAU * (i + 0.5) / 5.0) * Vector3(WHEEL_WIDE + 0.012, 0, 0)
		parts.append([RestCartsKit.orb(Vector3(0.034, 0.03, 0.034), silver, 14), knob])
	parts.append([RestCartsKit.turned([Vector2(0, -0.01), Vector2(0.026, -0.01), Vector2(0.034, 0.004), Vector2(0.028, 0.022), Vector2(0.012, 0.032), Vector2(0.018, 0.045), Vector2(0.012, 0.062), Vector2(0, 0.07)], gilt, 20), Vector3.ZERO])
	part(RestCartsKit.gather(parts), Vector3.ZERO, _wheel).visibility_range_end = 0.0
	_boat = pivot(BOAT)
	part(RestCartsKit.gather([
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.004), Vector2(0.014, 0.012), Vector2(0.03, 0.022), Vector2(0.047, 0.045), Vector2(0.051, 0.055), Vector2(0.048, 0.055), Vector2(0.03, 0.026), Vector2(0, 0.02)]), silver, 24, Vector2(0.95, 1.35)), Vector3.ZERO],
		[Shapes.tube(RestCartsKit.bend([Vector3(0.04, 0.05, 0), Vector3(0.075, 0.075, 0), Vector3(0.088, 0.05, 0), Vector3(0.062, 0.03, 0), Vector3(0.036, 0.034, 0)] as Array[Vector3], 5), 0.004, silver, 7), Vector3.ZERO]]), Vector3.ZERO, _boat)
	_boat_fill = part(Shapes.lathe(PackedVector2Array([Vector2(1, 0), Vector2(0, 0.0005)]), Blocks.material("#7a2a1c r0.12"), 24, Vector2(0.95, 1.35)), Vector3(0, 0.024, 0), _boat)
	_drip = cylinder(0.0035, 1.0, Vector3.ZERO, "#8c3322 r0.1")
	_drip.hide()
	_dripping = loop("loop_restaurant_carts_drip", BOAT, -10.0, 9.0)


func _build_birds() -> void:
	_cloche = pivot(PLATTER)
	part(RestCartsKit.gather([
		[RestCartsKit.turned([Vector2(0.158, 0), Vector2(0.162, 0.004), Vector2(0.154, 0.012), Vector2(0.152, 0.05), Vector2(0.135, 0.095), Vector2(0.095, 0.13), Vector2(0.04, 0.146), Vector2(0.012, 0.149), Vector2(0.009, 0.162), Vector2(0.019, 0.175), Vector2(0.012, 0.19), Vector2(0, 0.193)], Blocks.material(RestCartsKit.SILVER), 40), Vector3.ZERO],
		[RestCartsKit.turned([Vector2(0.1535, 0.018), Vector2(0.1565, 0.022), Vector2(0.153, 0.027)], Blocks.material(RestCartsKit.GILT), 40), Vector3.ZERO],
		[RestCartsKit.turned([Vector2(0, 0.14), Vector2(0.09, 0.125), Vector2(0.13, 0.09), Vector2(0.147, 0.045), Vector2(0.15, 0.002)], Blocks.material("#8d8c86 r0.35 m0.9"), 40), Vector3.ZERO]]), Vector3.ZERO, _cloche).visibility_range_end = 0.0
	# The platter: a flat oval, with a beaded rim.
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.14, 0), Vector2(0.182, 0.011), Vector2(0.184, 0.0145), Vector2(0.178, 0.0145), Vector2(0.138, 0.0055), Vector2(0, 0.0055)]), Blocks.material(RestCartsKit.SILVER), 40, Vector2(1, 0.72)), PLATTER - Vector3(0, 0.006, 0)).visibility_range_end = 0.0
	_bird = pivot(PLATTER)
	part(_bird_mesh(), Vector3.ZERO, _bird)
	_carcass = pivot(PLATTER)
	part(_carcass_mesh(), Vector3.ZERO, _carcass)
	var plate := pivot(DISH)
	RestDish._turned(plate, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.09, 0.006), Vector2(0.136, 0.02), Vector2(0.137, 0.023), Vector2(0.088, 0.011), Vector2(0, 0.009)], RestDish.PLATE)
	RestDish._turned(plate, [Vector2(0.121, 0.0195), Vector2(0.131, 0.0228)], RestDish.RIM)
	_slices = pivot(Vector3.ZERO, plate)
	RestCartsDishDuck.slices(_slices, 6, Vector3(0, 0.014, 0.012))
	var knife := pivot(Vector3(0.76, TOP + 0.006, 0.2))
	knife.rotation.y = 0.3
	part(RestCartsKit.gather([[Shapes.prism(PackedVector2Array([Vector2(-0.1, 0), Vector2(0.1, 0), Vector2(0.1, 0.012), Vector2(0.03, 0.02), Vector2(-0.06, 0.018)]), 0.002, Blocks.material(RestCartsKit.STEEL)), RestCartsKit.set_at(Vector3.ZERO, Vector3(-90, 0, 0))],
		[RestCartsKit.orb(Vector3(0.1, 0.014, 0.018), Blocks.material(RestCartsKit.DARK), 12), Vector3(0.145, 0.002, -0.006)]]), Vector3.ZERO, knife)


static func _bird_mesh() -> Mesh:
	var skin := RestCartsKit.food("roast")
	var parts: Array = [[RestCartsKit.orb(Vector3(0.23, 0.095, 0.135), skin, 24), Vector3(0, 0.05, 0)]]
	for side: float in [-1.0, 1.0]:
		parts.append([RestCartsKit.orb(Vector3(0.14, 0.05, 0.07), skin, 18), RestCartsKit.set_at(Vector3(-0.025, 0.076, side * 0.03), Vector3(side * 14, 0, -6))]) # Breast.
		parts.append([RestCartsKit.orb(Vector3(0.095, 0.06, 0.05), skin, 16), RestCartsKit.set_at(Vector3(0.065, 0.05, side * 0.062), Vector3(0, side * 16, 18))]) # Thigh.
		parts.append([RestCartsKit.orb(Vector3(0.075, 0.032, 0.03), skin, 14), RestCartsKit.set_at(Vector3(0.113, 0.068, side * 0.058), Vector3(0, side * -8, 26))])
		parts.append([RestCartsKit.turned([Vector2(0.006, 0), Vector2(0.007, 0.02), Vector2(0.015, 0.026), Vector2(0.012, 0.04), Vector2(0, 0.043)], Blocks.material("#f4f0e4 r0.9"), 10), RestCartsKit.set_at(Vector3(0.137, 0.08, side * 0.054), Vector3(0, 0, -62))]) # Paper frills.
		parts.append([RestCartsKit.orb(Vector3(0.09, 0.024, 0.034), skin, 14), RestCartsKit.set_at(Vector3(-0.05, 0.05, side * 0.07), Vector3(side * 20, side * -14, -10))]) # Wing.
	parts.append([RestCartsKit.orb(Vector3(0.05, 0.03, 0.036), skin, 12), RestCartsKit.set_at(Vector3(0.122, 0.04, 0), Vector3(0, 0, 20))])
	for i: int in 5:
		parts.append([RestCartsKit.sprig(8, 0.022), Vector3(-0.115 + (i % 2) * 0.016, 0.002, -0.06 + i * 0.03)])
	return RestCartsKit.gather(parts)


static func _carcass_mesh() -> Mesh:
	var meat := RestCartsKit.food("carcass")
	var parts: Array = [[RestCartsKit.orb(Vector3(0.18, 0.065, 0.095), meat, 18), Vector3(0, 0.036, 0)], [RestCartsKit.orb(Vector3(0.05, 0.03, 0.034), meat, 10), Vector3(0.095, 0.034, 0)]]
	var bone := Blocks.material("#d9c3a0 r0.6")
	for i: int in 6:
		var path: Array[Vector3] = []
		for j: int in 7:
			var angle := PI * j / 6.0
			path.append(Vector3(-0.06 + i * 0.02, 0.03 + sin(angle) * 0.044 * (1.0 - absf(i - 2.5) * 0.06), cos(angle) * 0.049))
		parts.append([Shapes.tube(RestCartsKit.bend(path, 2), 0.0027, bone, 5), Vector3.ZERO])
	parts.append([Shapes.tube(PackedVector3Array([Vector3(-0.085, 0.066, 0), Vector3(0, 0.077, 0), Vector3(0.075, 0.062, 0)]), 0.0045, bone, 6), Vector3.ZERO])
	return RestCartsKit.gather(parts)


func _build_pan() -> void:
	var copper := Blocks.material(RestCartsKit.COPPER)
	_pan = pivot(PAN)
	part(RestCartsKit.gather([
		[RestCartsKit.turned([Vector2(0, 0), Vector2(0.115, 0), Vector2(0.123, 0.008), Vector2(0.129, 0.045), Vector2(0.133, 0.047), Vector2(0.1255, 0.048)], copper, 36), Vector3.ZERO],
		[RestCartsKit.turned([Vector2(0.1255, 0.048), Vector2(0.119, 0.01), Vector2(0.112, 0.004), Vector2(0, 0.0036)], Blocks.material("#a9a49a r0.28 m0.85"), 36), Vector3.ZERO],
		[Shapes.tube(RestCartsKit.bend([Vector3(-0.09, 0.034, 0.088), Vector3(-0.12, 0.045, 0.118), Vector3(-0.17, 0.056, 0.165), Vector3(-0.215, 0.056, 0.21)] as Array[Vector3], 4), 0.0075, Blocks.material("#5d4a30 r0.45 m0.8"), 8), Vector3.ZERO]]), Vector3.ZERO, _pan)
	_sauce = RestCartsKit.sauce(0.118)
	_paint = (_sauce.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial
	_pan.add_child(_sauce)
	var fire := pivot(Vector3(PAN.x, TOP + 0.066, PAN.z))
	_flame = RestCartsKit.flame(0.016, 0.034, 0.062, 4.0, 0.12)
	fire.add_child(_flame)
	for i: int in 3:
		var ring := RestCartsKit.flame([0.1, 0.066, 0.03][i], [0.075, 0.045, 0.012][i], [0.17, 0.24, 0.3][i], [7.0, 5.0, 3.0][i], 0.4)
		ring.position.y = 0.02
		ring.hide()
		_pan.add_child(ring)
		_flare.append(ring)
	_steam = RestCartsKit.steam(self, PAN + Vector3(0, 0.03, 0), 0.24, 0.34)
	_smoke = RestCartsKit.steam(self, PAN + Vector3(0, 0.02, 0), 0.26, 0.5, 0.75, Color("4a4540"))
	_simmer = loop("loop_restaurant_carts_simmer", PAN, -12.0, 9.0)
	_thick = loop("loop_restaurant_carts_thick", PAN, -80.0, 9.0)
	_burning = loop("loop_restaurant_carts_flame", PAN, -8.0, 9.0)
	_bottle = pivot(COGNAC)
	part(RestCartsKit.gather([
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.056, 0.008), Vector2(0.052, 0.06), Vector2(0.03, 0.12), Vector2(0.014, 0.15), Vector2(0.0135, 0.215), Vector2(0.017, 0.218), Vector2(0.017, 0.226), Vector2(0, 0.228)]), Blocks.material("#8a4a14 r0.06 g0.12"), 24, Vector2(1, 0.7)), Vector3.ZERO],
		[RestCartsKit.turned([Vector2(0, 0), Vector2(0.01, 0), Vector2(0.013, 0.012), Vector2(0.008, 0.026), Vector2(0, 0.028)], Blocks.material(RestCartsKit.GILT), 12), Vector3(0, 0.226, 0)],
		[Blocks.box_mesh(Vector3(0.05, 0.036, 0.001), "#efe3c4 r0.8"), Vector3(0, 0.045, 0.0385)]]), Vector3.ZERO, _bottle)
	words("COGNAC", 0.011, Vector3(0, 0.051, 0.0396), Color("14565c"), "deco", _bottle)
	words("très vieux", 0.01, Vector3(0, 0.037, 0.0396), Color("4b2440"), "script", _bottle)
	_spoon = pivot(SPOON)
	part(RestCartsKit.gather([
		[Shapes.tube(RestCartsKit.bend([Vector3(-0.1, 0.004, 0), Vector3(-0.04, 0.01, 0), Vector3(0.05, 0.006, 0), Vector3(0.12, 0.008, 0)] as Array[Vector3], 4), 0.0032, Blocks.material(RestCartsKit.SILVER), 7), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0, -0.012), Vector2(0.018, -0.007), Vector2(0.024, 0.003), Vector2(0.022, 0.003), Vector2(0.016, -0.004), Vector2(0, -0.008)]), Blocks.material(RestCartsKit.SILVER), 16, Vector2(1.4, 1)), Vector3(-0.125, 0.006, 0)]]), Vector3.ZERO, _spoon)
	var rest := pivot(Vector3(SPOON.x + 0.03, TOP, SPOON.z))
	part(RestCartsKit.turned([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.008), Vector2(0.028, 0.006), Vector2(0, 0.004)], Blocks.material(RestCartsKit.CHINA), 18), Vector3.ZERO, rest)
	# An easel for the card.
	tube([Vector3(0.2, TOP + 0.002, 0.225), Vector3(0.2, TOP + 0.008, 0.21), Vector3(0.212, TOP + 0.07, 0.185), Vector3(0.24, TOP + 0.085, 0.18), Vector3(0.268, TOP + 0.07, 0.185), Vector3(0.28, TOP + 0.008, 0.21), Vector3(0.28, TOP + 0.002, 0.225)], 0.0028, RestCartsKit.GILT)


# --- What it remembers


func _state() -> Dictionary:
	return {"step": step, "pressed": pressed, "juice": juice, "sauce": sauce, "cognac": cognac, "smooth": smooth, "number": number}


func _take_state(saved: Dictionary) -> void:
	step = clampi(int(saved.get("step", COVERED)), COVERED, NAPPED)
	pressed = clampf(float(saved.get("pressed", 0.0)), 0.0, 1.0)
	juice = float(saved.get("juice", 0.0))
	sauce = float(saved.get("sauce", 0.0))
	cognac = int(saved.get("cognac", 0))
	smooth = float(saved.get("smooth", 0.0))
	number = int(saved.get("number", 0))
	lit = false
	_spin = pressed * TURNS * TAU
	_refresh()


## The next duck's number. The book beside the press counts them too.
static func next_number(from: Node) -> int:
	var restaurant := Personne.of(from)
	var made: int = int(restaurant.memory.get("carts_ducks", 0)) if restaurant != null else 0
	return int(Building.read_json("res://data/restaurant/carts_ducks.json").first) + made


# --- Using it


func _started() -> void:
	_station.say_hint("Point and click, or WASD and Space.   [Q]  Step back")
	_look_where()
	_station.view.transform = _eye


func _stopped() -> void:
	# The floor may be going away around us, so nothing new is made here.
	lit = false
	_flaring = 0.0
	_flame.hide()
	for ring: MeshInstance3D in _flare:
		ring.hide()
	_drip.hide()
	_burning.stop()
	_dripping.stop()
	_show_sauce()


func _look_where() -> void:
	match step:
		LOADED:
			_look(Vector3(0, 1.98, 0.86), Vector3(0, 1.22, -0.02))
		SAUCE:
			_look(Vector3(-0.36, 1.52, 0.74), Vector3(-0.42, 0.95, 0.0))
		NAPPED:
			_look(Vector3(0.43, 1.32, 0.62), Vector3(0.44, 0.86, 0.1))
		_:
			_eye_at = _eye


func _is_there(which: Thing) -> bool:
	match which.id:
		"boat":
			return step <= LOADED
		"pan", "spoon", "burner", "cognac":
			return step != LOADED
		"cloche":
			return step == COVERED
	return super(which)


func _action_of(which: Thing) -> String:
	match which.id:
		"cloche":
			return "Lift it"
		"bird":
			return "Lift off the breasts" if step == WHOLE else ""
		"carcass":
			return "Into the press" if step == CARVED else ""
		"wheel":
			return "" if step != LOADED else "Hold to turn. Circle the mouse to turn faster" if pressed < 1.0 else "It will not go further"
		"boat":
			return "" if step != LOADED else "Pour it into the pan" if juice > 0.3 else "Waiting for the juice"
		"burner":
			return "Put it out" if lit else "Light it"
		"pan":
			return _look_of_sauce() if step == SAUCE else ""
		"cognac":
			return "Pour some in" if step == SAUCE else ""
		"spoon":
			return "Hold to stir" if step == SAUCE else ""
		"dish":
			return "Take the plate" if step == NAPPED else "Spoon the sauce over" if step == SAUCE else ""
	return ""


func _look_of_sauce() -> String:
	if sauce < 0.25:
		return "Red and thin" if lit else "Red and thin. It wants a flame"
	return "Coloring" if sauce < 0.6 else "Browning. The bubbles slow" if sauce < 0.88 else "Dark, glossy, and coats the spoon" if sauce < 1.2 else "Nearly too far" if sauce < 1.5 else "Tar, with a nice smell"


func _press(which: Thing) -> void:
	match which.id:
		"cloche":
			_uncover()
		"bird":
			if step == WHOLE:
				_carve()
		"carcass":
			if step == CARVED:
				_load()
		"boat":
			if step == LOADED and juice > 0.3:
				_pour_juice()
			elif step == LOADED:
				Captions.say(self, "Nothing in it yet. The wheel comes first.")
		"burner":
			lit = not lit
			if lit:
				sound("hotel_match", PAN, -10.0)
			_refresh()
		"cognac":
			if step == SAUCE:
				_add_cognac()
			else:
				Captions.say(self, "For the sauce. Mostly.")
		"dish":
			if step == NAPPED:
				_take()
			elif step == SAUCE:
				_nap()
		"spoon", "wheel":
			_stirred = 0.0


func _uncover() -> void:
	step = WHOLE
	sound("hotel_cloche", PLATTER, -8.0)
	_refresh()
	_cloche.show()
	_cloche.position = PLATTER
	fly(_cloche, RestCartsKit.set_at(PLATTER + Vector3(0.05, 0.42, -0.02), Vector3(0, 0, -16)), 0.55, 0.0, func() -> void:
		_cloche.hide()
		_label())
	var puff := RestCartsKit.steam(self, PLATTER + Vector3(0, 0.04, 0), 0.34, 0.4, 0.0)
	puff.show()
	var tween := create_tween()
	for strength: float in [0.9, 0.0]:
		tween.tween_method(func(now: float) -> void: ((puff.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"strength", now), 0.9 - strength, strength, 0.5 if strength > 0.0 else 2.5)
	tween.tween_callback(puff.queue_free)
	_point_at(find("bird"))


func _carve() -> void:
	step = CARVED
	sound("penthouse_kitchen_cut", PLATTER, -6.0)
	get_tree().create_timer(0.25, false).timeout.connect(sound.bind("restaurant_carts_cut", PLATTER, -10.0))
	_refresh()
	_slices.position = PLATTER - DISH
	_slices.scale = Vector3.ONE * 0.5
	fly(_slices, Transform3D.IDENTITY, 0.55, 0.12)
	_point_at(find("carcass"))


func _load() -> void:
	step = LOADED
	pressed = 0.0
	juice = 0.0
	_spin = 0.0
	_tooth = 0
	_groaned = 0
	_refresh()
	_look_where()
	_carcass.show()
	_carcass.transform = Transform3D(Basis.IDENTITY, PLATTER)
	fly(_carcass, RestCartsKit.set_at(DRUM + Vector3(0, 0.04, 0), Vector3(0, 40, 78), Vector3(0.88, 0.95, 0.95)), 0.75, 0.24, func() -> void:
		sound("restaurant_carts_plop", DRUM, -10.0, 0.7)
		_show_press())
	_point_at(find("wheel"))
	_station.say_hint("Hold to turn the wheel, or hold and circle the mouse.   [Q]  Step back")


## Turns the wheel by an angle. The further down it is, the less it gives.
func turn(angle: float) -> void:
	if step != LOADED:
		return
	var before := pressed
	var given := angle / (1.0 + 5.0 * pressed * pressed)
	pressed = clampf(pressed + given / (TURNS * TAU), 0.0, 1.0)
	_spin = pressed * TURNS * TAU
	juice = maxf(juice, smoothstep(0.42, 1.0, pressed))
	var player := _station.player
	if player != null:
		player.rumble = 0.0018 * smoothstep(0.35, 1.0, pressed)
	if int(_spin / (TAU / 9.0)) != _tooth:
		_tooth = int(_spin / (TAU / 9.0))
		sound("restaurant_carts_tick", DRUM + Vector3(0, 0.4, 0), lerpf(-18.0, -9.0, pressed), lerpf(1.15, 0.8, pressed))
	for i: int in 5:
		var at: float = [0.16, 0.34, 0.55, 0.76, 0.93][i]
		if before < at and pressed >= at and _groaned <= i:
			_groaned = i + 1
			sound("restaurant_carts_crunch" if i in [0, 1, 3] else "restaurant_carts_creak", DRUM, -5.0 - i, 1.05 - i * 0.05)
	if before < 1.0 and pressed >= 1.0:
		sound("restaurant_carts_creak", DRUM, -4.0, 0.75)
		Captions.say(self, "That is all of it. The boat is full.")
	_show_press()


func _hold(which: Thing, delta: float) -> void:
	if which.id == "wheel":
		turn(delta * 5.2)
	elif which.id == "spoon" and step == SAUCE:
		_stirred += delta
		_swirl += delta * 5.0
		smooth = minf(smooth + delta / 4.0, 1.0)
		var over := PAN + Vector3(0.115 + cos(_swirl) * 0.05, 0.05, 0.01 + sin(_swirl) * 0.05)
		_spoon.transform = _spoon.transform.interpolate_with(RestCartsKit.set_at(over, Vector3(0, 0, 14)), 1.0 - exp(-12.0 * delta))
		if int(_stirred * 1.6) != int((_stirred - delta) * 1.6):
			sound("hotel_silver", PAN, -26.0, randf_range(0.9, 1.1))


## Circling the mouse round the wheel turns it.
func _drag(event: InputEventMouseMotion) -> void:
	if _busy.id != "wheel":
		return
	var middle := get_viewport().get_camera_3d().unproject_position(_wheel.global_position)
	var way := event.position - middle
	way.y *= 2.0 # The wheel is seen from the side, so its circle is a flat one.
	if _last_way.length() > 8.0 and way.length() > 8.0:
		turn(clampf(maxf(_last_way.angle_to(way), 0.0), 0.0, 0.5) * 1.6)
	_last_way = way


func _let_go(which: Thing) -> void:
	_last_way = Vector2.ZERO
	if _station.player != null:
		_station.player.rumble = 0.0
	if which.id == "spoon":
		fly(_spoon, Transform3D(Basis.IDENTITY, SPOON), 0.3, 0.05)
		if step == SAUCE and _stirred > 0.3:
			Captions.say(self, "It runs off the spoon like rain." if sauce < 0.5 else "It clings to the spoon, then changes its mind." if sauce < 0.88 else "It coats the spoon. A finger leaves a line." if sauce < 1.25 else "The spoon stands up by itself.")


func _pour_juice() -> void:
	step = SAUCE
	sauce = 0.0
	cognac = 0
	smooth = 0.0
	sound("hotel_pour", PAN, -10.0)
	fly(_boat, RestCartsKit.set_at(PAN + Vector3(0.09, 0.09, 0), Vector3(0, 90, -40)), 0.6, 0.2, func() -> void:
		_show_sauce()
		fly(_boat, Transform3D(Basis.IDENTITY, BOAT), 0.5, 0.16)
		_boat_fill.hide())
	_refresh(false)
	_look_where()
	_point_at(find("burner") if not lit else find("spoon"))
	_station.say_hint("Judge the sauce by its color and its bubbles.   [Q]  Step back")


func _add_cognac() -> void:
	cognac += 1
	sauce = maxf(sauce - 0.1, 0.0)
	var over := PAN + Vector3(-0.02, 0.16, 0)
	fly(_bottle, RestCartsKit.set_at(over + Vector3(-0.17, 0.04, 0), Vector3(0, 0, -112)), 0.5, 0.1, func() -> void:
		sound("hotel_pour", PAN, -14.0, 1.3)
		if lit:
			_flaring = 1.0
			sound("restaurant_carts_ignite", PAN, -3.0)
		get_tree().create_timer(0.35, false).timeout.connect(func() -> void: fly(_bottle, Transform3D(Basis.IDENTITY, COGNAC), 0.5, 0.1)))
	if not lit:
		Captions.say(self, "It goes in quietly. Over a flame it would not.")
	elif cognac == 3:
		Captions.say(self, "The duck has had enough. So has the bottle.")


func _nap() -> void:
	if sauce < 0.2:
		Captions.say(self, "Still only juice. Give it some fire first.")
		return
	step = NAPPED
	lit = false
	_flaring = 0.0
	number = next_number(self)
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.memory["carts_ducks"] = int(restaurant.memory.get("carts_ducks", 0)) + 1
	sound("hotel_silver", DISH, -10.0)
	sound("page", Vector3(0.24, TOP, 0.2), -14.0, 1.2)
	fly(_spoon, RestCartsKit.set_at(DISH + Vector3(0.12, 0.08, 0), Vector3(0, 0, 18)), 0.5, 0.14, func() -> void:
		_refresh()
		fly(_spoon, Transform3D(Basis.IDENTITY, SPOON), 0.5, 0.1))
	_look_where()
	_point_at(find("dish"))
	Captions.say(self, "Duck number %s. The card is written." % RestCartsDishDuck.written(number))


func quality() -> float:
	var reduced := 1.0 - clampf(absf(sauce - 1.02) - 0.14, 0.0, 0.8) / 0.8
	var spirit := 1.0 if cognac in [1, 2] else 0.35 if cognac > 2 else 0.0
	return clampf(0.18 * juice + 0.5 * reduced + 0.16 * spirit + 0.16 * smooth, 0.0, 1.0)


func _take() -> void:
	var player := _station.player
	var made := RestDish.held("duck", quality(), {"sauce": snappedf(sauce, 0.01), "cognac": cognac, "number": number})
	step = COVERED
	pressed = 0.0
	juice = 0.0
	_spin = 0.0
	sound("hotel_china", DISH, -8.0)
	fact("duck_pressed")
	_refresh()
	if player != null:
		_station.leave()
		Hands.of(player).take(made)
	else:
		made.free()


# --- What it looks like


func _work(delta: float) -> void:
	if step == SAUCE and lit:
		sauce = minf(sauce + delta / REDUCES_IN, 2.2)
	if step == SAUCE:
		_show_sauce()
	if _flaring > 0.0:
		_flaring = maxf(_flaring - delta / 2.6, 0.0)
	for i: int in _flare.size():
		_flare[i].visible = _flaring > 0.0
		if _flaring > 0.0:
			RestCartsKit.heat(_flare[i], &"strength", smoothstep(0.0, 0.5, _flaring) * smoothstep(1.0, 0.92, _flaring) * 1.25)
	_play(_burning, _flaring > 0.05)
	var runs := step == LOADED and _busy != null and _busy.id == "wheel" and pressed > 0.42 and pressed < 1.0
	_drip.visible = runs
	_play(_dripping, runs)
	if runs:
		_pour_between(_drip, Vector3(0, TOP + 0.075, 0.112), TOP + 0.03)


func _refresh(all := true) -> void:
	_cloche.visible = step == COVERED
	_cloche.transform = Transform3D(Basis.IDENTITY, PLATTER)
	_bird.visible = step == WHOLE
	_carcass.visible = step in [CARVED, LOADED]
	_carcass.transform = Transform3D(Basis.IDENTITY, PLATTER) if step == CARVED else RestCartsKit.set_at(DRUM + Vector3(0, 0.04, 0), Vector3(0, 40, 78), Vector3(0.88, 0.95, 0.95))
	_slices.visible = step in [CARVED, LOADED, SAUCE]
	_slices.transform = Transform3D.IDENTITY
	if _served != null:
		_served.free()
		_served = null
	if _card != null:
		_card.free()
		_card = null
	if step == NAPPED:
		_served = RestDish.draw(self, {"course": "duck", "quality": 1.0, "left": 1.0, "sauce": sauce, "number": number})
		_served.position = DISH
		_card = RestCartsDishDuck.card(self, number, RestCartsKit.set_at(Vector3(0.24, TOP + 0.012, 0.208), Vector3(-16, 0, 0)), 0.105)
	_flame.visible = lit
	if all:
		_show_sauce()
	_show_press()


func _show_press() -> void:
	_screw.position.y = lerpf(SCREW_FROM, SCREW_TO, pressed)
	_wheel.rotation.y = -_spin
	_screw.get_child(0).set(&"rotation", Vector3(0, -_spin, 0))
	if step == LOADED and _carcass.position.y < PLATTER.y + 0.5 and absf(_carcass.position.x) < 0.01:
		var room := clampf((_screw.position.y - 0.12) / 0.15, 0.3, 1.0) # Flatter as the plate comes down.
		_carcass.scale = Vector3(0.88 * room, 0.95, 0.95)
		_carcass.position.y = DRUM.y + 0.07 * room - 0.02
	find("wheel").middle.y = TOP + _screw.position.y + 0.44
	_boat_fill.visible = step == LOADED and juice > 0.02
	_boat_fill.position.y = lerpf(0.024, 0.045, juice)
	_boat_fill.scale = Vector3(1, 1, 1) * lerpf(0.026, 0.043, juice)


func _show_sauce() -> void:
	_sauce.visible = step == SAUCE
	var bubbling := step == SAUCE and lit
	_steam.visible = bubbling and sauce < 1.3
	_smoke.visible = bubbling and sauce > 1.4
	_play(_simmer, bubbling)
	_play(_thick, bubbling)
	if step != SAUCE:
		return
	var thickness := clampf(sauce, 0.0, 1.0)
	_simmer.volume_db = lerpf(-10.0, -34.0, smoothstep(0.35, 1.05, sauce))
	_thick.volume_db = lerpf(-44.0, -8.0, smoothstep(0.35, 0.95, sauce))
	_sauce.position.y = lerpf(0.03, 0.012, minf(sauce, 1.4) / 1.4) * (0.75 + 0.25 * juice)
	var dark := RestCartsDishDuck.shade(sauce)
	_paint.set_shader_parameter(&"color", dark)
	_paint.set_shader_parameter(&"froth", dark.lerp(Color("d69a6a"), lerpf(0.55, 0.16, thickness)))
	_paint.set_shader_parameter(&"boil", clampf(lerpf(0.95, 0.5, thickness) - maxf(sauce - 1.3, 0.0) * 0.5, 0.1, 1.0) if lit else 0.0)
	_paint.set_shader_parameter(&"thick", thickness)
	_paint.set_shader_parameter(&"swirl", _swirl)


## Goes to a moment of the work, for pictures. See data/views.json.
func moment(which: String) -> void:
	_put_down()
	var at: int = {"whole": WHOLE, "carved": CARVED, "press": LOADED, "sauce": SAUCE, "flare": SAUCE, "done": NAPPED}[which]
	step = at
	pressed = 0.62
	_spin = pressed * TURNS * TAU
	juice = 0.6
	sauce = 0.55 if which == "sauce" else 1.0
	number = 20417
	lit = which in ["sauce", "flare"]
	_flaring = 0.8 if which == "flare" else 0.0
	_refresh()
	_look_where()
	_station.view.transform = _eye_at
	_point_at(find({"whole": "bird", "carved": "carcass", "press": "wheel", "sauce": "pan", "flare": "cognac", "done": "dish"}[which]))
