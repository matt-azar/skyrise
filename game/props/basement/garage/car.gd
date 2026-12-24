class_name GarageCar
extends Prop
## A car in the garage. Any of them can be sat in, and its horn, lights, radio and
## glove box used. Those that `drives` can be taken anywhere on both decks: see
## GarageDriver for the seat and `_drive` for how it moves.
##
## The body and its measurements come from tools/garage/cars.py. It faces +Z.

const GROUP := &"garage_cars"
const MODELS := "res://data/garage/models.json"
const ART := "res://art/textures/garage/"
## Seen by the cameras and never by the player.
const ONLY_ON_CAMERA := 6
const PLATE := "#d9a32e r0.5"
const INK := Color("1f3566")
const HOOK := "key:"

@export var model := "boxy"
@export var paint := "7a7f80"
@export var second := "e8e2d0"
@export_range(0.0, 1.0) var dust := 0.55
@export_range(0.0, 1.0) var rust := 0.2
@export var plate := ""
## The number painted on its bay and stamped on its key.
@export var bay := ""
## True if it runs. The others only turn over, if that.
@export var drives := false
## Where the key is: "in" the lock, over the "visor", on the "board", or "" for gone.
@export var key := ""
## "good", "weak" or "dead".
@export var battery := "good"
## What the radio is tuned to, an index of GarageRadio.STATIONS.
@export var tuned := 0
## What the glove box holds, as something to read about.
@export var glove := ""
## Somebody was just here.
@export var warm := false
## Its radio comes on when the power goes out.
@export var restless := false
@export var only_on_camera := false
## Hangs from something, so no shade and no doors.
@export var lifted := false

static var _specs: Dictionary = {}
static var _meshes: Dictionary[String, Mesh] = {}
static var _paint_material: ShaderMaterial
static var _glass_material: ShaderMaterial
static var _shade: Mesh

var spec: Dictionary
var driver: GarageDriver
var motion := GarageMotion.new()
var engine_on := false
var lights_on := false
var key_in := false
var home: Transform3D
var miles := 0.0
var ticketed := false
## True while the hoist has it.
var held_up := false
## A floor with cars of another time may change these before _ready.
var plate_paint := PLATE
var plate_ink := INK
var cluster := "cluster.webp"
var radio_face := "radio.webp"
var stations: Array[Array] = GarageRadio.STATIONS

var _visual: Node3D # Between physics steps.
var _shell: Node3D # Leans and dips on its springs.
var _wheels: Array[Node3D] = []
var _steering: Node3D
var _painted: Array[MeshInstance3D] = []
var _seats: Array[Seat] = []
var _cabin: Node3D
var _doors: Array[Interactable] = []
var _handles: Array[Interactable] = []
var _ignition: Interactable
var _dash: Array[MeshInstance3D] = []
var _needles: Array[Node3D] = []
var _odometer: Label3D
var _radio: GarageRadio
var _beam: SpotLight3D
var _dome := 0.0
var _taken: Array[Player] = [] # Whoever sits in it.
var _idle: AudioStreamPlayer3D
var _run: AudioStreamPlayer3D
var _squeal: AudioStreamPlayer3D
var _roll: AudioStreamPlayer3D
var _scrape: AudioStreamPlayer3D
var _starting := 0.0
var _was := Transform3D.IDENTITY
var _ticket: Node3D


static func specs() -> Dictionary:
	if _specs.is_empty():
		_specs = Building.read_json(MODELS)
	return _specs


func _ready() -> void:
	spec = specs()[model]
	add_to_group(GROUP)
	add_to_group(&"hollow")
	home = global_transform
	miles = 100.0 * (absi(plate.hash()) % 900) + 1204.6
	key_in = key == "in"
	_set_up_materials()
	_visual = pivot(Vector3.ZERO)
	_shell = pivot(Vector3.ZERO, _visual)
	_build_body()
	if only_on_camera:
		for node: Node in find_children("*", "VisualInstance3D", true, false):
			(node as VisualInstance3D).layers = 1 << (ONLY_ON_CAMERA - 1)
		_show_lamps()
		set_process(false)
		set_physics_process(false)
		FloorManager.when_complete(func() -> void:
			for player: Node in get_tree().get_nodes_in_group(&"player") if is_inside_tree() else []:
				(player as Player).camera.set_cull_mask_value(ONLY_ON_CAMERA, false))
		return
	_build_solid()
	if not lifted:
		_build_cabin()
	remember()
	if restless:
		Basement.of(self).power_changed.connect(_on_power_changed)
	if warm:
		handle("Touch the hood", Vector3(1.3, 0.3, 0.7), Vector3(0, spec.hood - 0.02, spec.engine), func(_player: Player) -> void:
			Captions.say(self, "Warm. The dust around it is an inch deep."))
		loop("loop_garage_tick", Vector3(0, 0.7, spec.engine), 4.0, 9.0).play()
	set_process(false)
	set_physics_process(false)


# Building --------------------------------------------------------------------------------


func _set_up_materials() -> void:
	if _paint_material == null:
		var grain := load(ART + "grain.webp") as Texture2D
		_paint_material = ShaderMaterial.new()
		_paint_material.shader = load("res://game/props/basement/garage/car.gdshader")
		_paint_material.set_shader_parameter(&"grain", grain)
		_glass_material = ShaderMaterial.new()
		_glass_material.shader = load("res://game/props/basement/garage/car_glass.gdshader")
		_glass_material.set_shader_parameter(&"grain", grain)
	if not _meshes.has(model + "Body"):
		var scene := (load("res://art/models/garage_cars/%s.glb" % model) as PackedScene).instantiate()
		for part_name: String in ["Body", "Glass", "Wheel", "Steering"]:
			_meshes[model + part_name] = (scene.find_child(part_name) as MeshInstance3D).mesh
		scene.free()


func _paint_part(part_name: String, parent: Node3D) -> MeshInstance3D:
	var made := part(_meshes[model + part_name], Vector3.ZERO, parent)
	made.visibility_range_end = 0.0
	made.material_override = _glass_material if part_name == "Glass" else _paint_material
	_painted.append(made)
	return made


func _build_body() -> void:
	_paint_part("Body", _shell)
	_paint_part("Glass", _shell)
	_steering = pivot(_at(spec.wheel), _shell)
	_steering.rotation = Vector3(-float(spec.tilt), PI, 0)
	_paint_part("Steering", _steering).visibility_range_end = 16.0
	for spot: Array in spec.wheels:
		for side: float in [1.0, -1.0]:
			var hub := pivot(Vector3(side * float(spot[0]), spec.radius, spot[1]), _visual)
			hub.set_meta(&"front", float(spot[1]) > 0.0)
			hub.set_meta(&"side", side)
			hub.rotation.y = 0.0 if side > 0.0 else PI
			_paint_part("Wheel", pivot(Vector3.ZERO, hub))
			_wheels.append(hub)
	_repaint()
	if not lifted:
		var shade := MeshInstance3D.new()
		shade.name = "Shade"
		shade.mesh = _shade_mesh()
		shade.scale = Vector3(float(spec.half) * 2.0 + 0.55, 1.0, float(spec.length) + 0.5)
		shade.position.y = 0.012
		_visual.add_child(shade)
	var number := plate if not plate.is_empty() else _made_up_plate()
	for i: int in 2:
		var at := _at(spec.plates[i])
		var facing := pivot(at, _shell)
		facing.rotation.y = 0.0 if i == 0 else PI
		box(Vector3(0.305, 0.155, 0.006), Vector3.ZERO, plate_paint, facing).visibility_range_end = 30.0
		var letters := words(number, 0.105, Vector3(0, -0.008, 0.0045), plate_ink, "sign", facing)
		letters.visibility_range_end = 14.0


static func _shade_mesh() -> Mesh:
	if _shade == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		GarageMarks.quad(tool, GarageMarks.SHADE, Color(0.03, 0.03, 0.03, 0.0), Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(0, 0, 0.5))
		tool.set_material(GarageMarks.material())
		_shade = tool.commit()
	return _shade


func _made_up_plate() -> String:
	var hash_of := absi(String(name).hash())
	const LETTERS := "ABCDEFGHJKLMNPRSTUVWXYZ"
	return "%d%d%d-%s%s%s" % [hash_of % 9 + 1, hash_of / 9 % 10, hash_of / 90 % 10,
			LETTERS[hash_of / 900 % 23], LETTERS[hash_of / 20700 % 23], LETTERS[hash_of / 476100 % 23]]


func _build_solid() -> void:
	var half: float = spec.half
	var long: float = spec.length / 2.0
	var lower := CollisionShape3D.new()
	lower.name = "Lower"
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for x: float in [-half, half]:
		for z: float in [-long, long]:
			points.append(Vector3(x * 0.93, 0.34, z * 1.02))
			points.append(Vector3(x, 0.42, z * 0.94))
			points.append(Vector3(x * 0.93, spec.shoulder - 0.06, z * 1.02))
			points.append(Vector3(x * 0.97, spec.shoulder, z * 0.92))
	hull.points = points
	lower.shape = hull
	add_child(lower)
	if spec.get("open", false): # No roof.
		return
	var upper := CollisionShape3D.new()
	upper.name = "Upper"
	var cabin := ConvexPolygonShape3D.new()
	points = PackedVector3Array()
	for x: float in [-half, half]:
		points.append(Vector3(x * 0.93, spec.shoulder, spec.cabin[0]))
		points.append(Vector3(x * 0.93, spec.shoulder, spec.cabin[1]))
		points.append(Vector3(x * 0.66, spec.roof, float(spec.cabin[0]) - 0.75))
		points.append(Vector3(x * 0.66, spec.roof, float(spec.cabin[1]) + 0.4))
	cabin.points = points
	upper.shape = cabin
	add_child(upper)


func _build_cabin() -> void:
	_cabin = pivot(Vector3.ZERO, _shell)
	for i: int in 2:
		var seat := Seat.new()
		seat.name = "Seat%d" % (i + 1)
		var eye := _at(spec.eye if i == 0 else spec.passenger)
		seat.position = eye - Seat.EYE
		seat.size = Vector3(0.1, 0.1, 0.1)
		seat.collision_layer = 0
		_shell.add_child(seat)
		_seats.append(seat)
		var side := 1.0 if i == 0 else -1.0
		var door := handle("Get in", Vector3(0.12, 0.95, 1.5), Vector3(side * (float(spec.half) + 0.03), 0.85, eye.z + 0.25), _get_in.bind(i))
		door.name = "DriverDoor" if i == 0 else "PassengerDoor"
		_doors.append(door)
	if drives:
		_build_driver()
	# What the driver and passenger can reach.
	_build_reach()


func _build_driver() -> void:
	driver = GarageDriver.new()
	driver.name = "Driver"
	driver.car = self
	driver.collision_layer = 0 # Reached through the door.
	driver.position = Vector3(float(spec.half) + 0.03, 0.85, _seats[0].position.z + 0.25)
	driver.rotation.y = PI / 2.0
	add_child(driver)
	Blocks.add_shape(driver, "Shape", Vector3(1.5, 0.95, 0.1), Vector3.ZERO)
	driver.view = Marker3D.new()
	_shell.add_child(driver.view)
	driver.view.position = _at(spec.eye)


func _build_reach() -> void:
	var wheel := _at(spec.wheel)
	_reach("Horn", Vector3(0.17, 0.17, 0.08), wheel + Vector3(0, 0, -0.03), honk)
	_reach("Headlights", Vector3(0.07, 0.07, 0.07), _at(spec.light), toggle_lights)
	_ignition = _reach("Ignition", Vector3(0.07, 0.07, 0.07), _at(spec.key), _turn_key)
	var radio := _at(spec.radio)
	_reach("Radio", Vector3(0.1, 0.1, 0.06), radio + Vector3(0.09, 0, 0), func(_player: Player) -> void: _with_battery(radio_player().toggle))
	_reach("Tune the radio", Vector3(0.14, 0.1, 0.06), radio - Vector3(0.05, 0, 0), func(_player: Player) -> void: _with_battery(radio_player().tune))
	_reach("Glove box", Vector3(0.34, 0.14, 0.06), _at(spec.glove), _open_glove)
	# The dials.
	var lean := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -float(spec.lean))
	_dash.append(_card(cluster, Vector2(0.4, 0.145), Transform3D(lean, _at(spec.dial) + Vector3(0, 0, -0.002)), 6.0))
	_dash.append(_card(radio_face, Vector2(0.18, 0.055), Transform3D(lean, radio + Vector3(0, 0, -0.002)), 5.0))


func _reach(prompt: String, size: Vector3, at: Vector3, action: Callable) -> Interactable:
	var made := handle(prompt, size, at, action, _cabin)
	made.name = prompt.to_pascal_case()
	made.enabled = false
	made.collision_layer = 0
	_handles.append(made)
	return made


func _card(picture: String, size: Vector2, at: Transform3D, seen: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = _card_material(picture)
	var made := part(quad, Vector3.ZERO, _shell)
	made.transform = at
	made.visibility_range_end = seen
	return made


static var _cards: Dictionary[String, StandardMaterial3D] = {}


static func _card_material(picture: String, lit := false) -> StandardMaterial3D:
	var id := picture + str(lit)
	if not _cards.has(id):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(picture if picture.begins_with("res://") else ART + picture)
		made.roughness = 0.35
		if lit:
			made.emission_enabled = true
			made.emission_texture = made.albedo_texture
			made.emission = Color("ffe2b0")
			made.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			made.emission_energy_multiplier = 1.3
		_cards[id] = made
	return _cards[id]


func _needle(at: Vector3, length: float) -> Node3D:
	var hub := pivot(at, _dash[0])
	box(Vector3(0.0022, length, 0.001), Vector3(0, length * 0.42, 0.003), "#e8542c r0.4 g0.6", hub)
	cylinder(0.006, 0.003, Vector3(0, 0, 0.003), "plastic_black", hub).rotation.x = PI / 2.0
	return hub


func _at(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])


func _repaint(wet := 0.0) -> void:
	for node: MeshInstance3D in _painted:
		node.set_instance_shader_parameter(&"dust", dust)
		node.set_instance_shader_parameter(&"wet", wet)
		if node.material_override == _paint_material:
			node.set_instance_shader_parameter(&"paint", Color(paint))
			node.set_instance_shader_parameter(&"second", Color(second))
			node.set_instance_shader_parameter(&"rust", rust)


## Used by the car wash.
func wash(new_dust: float, wet: float) -> void:
	dust = new_dust
	_repaint(wet)


# Sitting in it -----------------------------------------------------------------------------


func occupied() -> bool:
	return not _taken.is_empty()


func driven() -> bool:
	return driver != null and driver.player != null


func _get_in(player: Player, seat: int) -> void:
	if occupied():
		return
	if held_up:
		Captions.say(self, "It's up in the air.")
		return
	sound("garage_door", Vector3(0, 0.8, 0), -4.0)
	if seat == 0 and drives and _has_key():
		_enter(player)
		driver.use(player)
		return
	_seats[seat].use(player)
	if battery == "good":
		_dome = 6.0
	_enter(player)
	player.hint_changed.emit("Walk to get out" if seat == 1 or not drives else "Look for the key. Walk to get out.")


func _has_key() -> bool:
	return key_in or Hands.has(self, HOOK + bay)


## The body must not hide the dashboard from whoever is inside it.
func _enter(player: Player) -> void:
	_taken.append(player)
	player.add_collision_exception_with(self)
	if not driven():
		collision_layer = 0
	for door: Interactable in _doors:
		door.enabled = false
	for spot: Interactable in _handles:
		spot.enabled = true
		spot.collision_layer = Interactable.LAYER
	_build_needles()
	_label_ignition()
	_show_lamps()
	set_process(true)
	set_physics_process(true)


func _left() -> void:
	for player: Player in _taken:
		player.remove_collision_exception_with(self)
	_taken.clear()
	collision_layer = 1
	for door: Interactable in _doors:
		door.enabled = true
	for spot: Interactable in _handles:
		spot.enabled = false
		spot.collision_layer = 0
	_slam.call_deferred()
	_dome = 3.0 if battery == "good" else 0.0


## A step late, since the floor itself may be on its way out.
func _slam() -> void:
	if is_inside_tree():
		sound("garage_door", Vector3(0, 0.8, 0), -6.0, 0.94)


func _build_needles() -> void:
	if not _needles.is_empty():
		return
	# Speed, turns, fuel and heat, measured from the middle of the picture.
	for spot: Array in [[400, 218, 0.056], [830, 218, 0.056], [120, 235, 0.026], [1108, 235, 0.026]]:
		_needles.append(_needle(Vector3((spot[0] - 600.0) / 3000.0, (217.5 - spot[1]) / 3000.0, 0.0), spot[2]))
	_odometer = words("", 0.0095, Vector3((400 - 600.0) / 3000.0, (217.5 - 329) / 3000.0, 0.002), Color("d9d4c0"), "terminal", _dash[0])
	_show_dials(0.0, 0.0)


func _show_dials(mph: float, rpm: float) -> void:
	if _needles.is_empty():
		return
	var on := engine_on or (key_in and battery != "dead" and occupied())
	_needles[0].rotation.z = deg_to_rad(135.0 - 270.0 * clampf(mph / 120.0, 0.0, 1.02))
	_needles[1].rotation.z = deg_to_rad(135.0 - 270.0 * clampf(rpm / 6000.0, 0.0, 1.02))
	_needles[2].rotation.z = deg_to_rad(60.0 - (68.0 if on else 0.0))
	_needles[3].rotation.z = deg_to_rad(60.0 - (55.0 if engine_on else 0.0))
	_odometer.text = "%06d" % int(miles)


func _label_ignition() -> void:
	if key_in:
		_ignition.prompt = "Turn the key"
	elif Hands.has(self, HOOK + bay):
		_ignition.prompt = "Try the key"
	else:
		_ignition.prompt = "Ignition"


# Things in the cabin ---------------------------------------------------------------------------


func honk(_player: Player = null) -> void:
	if battery == "dead":
		sound("garage_click", _at(spec.wheel), -14.0, 0.8)
		return
	var small := model == "pico"
	var tone := 0.88 + 0.24 * float(absi(String(name).hash()) % 100) / 100.0
	sound("garage_horn_small" if small else "garage_horn", Vector3(0, 0.6, spec.engine), 6.0 if battery == "good" else -4.0, tone if battery == "good" else tone * 0.8)


func toggle_lights(_player: Player = null) -> void:
	sound("garage_click", _at(spec.light), -10.0)
	if battery == "dead":
		if not lights_on:
			Captions.say(self, "Nothing. The battery is flat.")
		return
	lights_on = not lights_on
	_show_lamps()


func _with_battery(action: Callable) -> void:
	sound("garage_click", _at(spec.radio), -12.0, 1.2)
	if battery == "dead":
		Captions.say(self, "Nothing. The battery is flat.")
	else:
		action.call()


func radio_player() -> GarageRadio:
	if _radio == null:
		_radio = GarageRadio.new()
		_radio.name = "RadioSet"
		_radio.position = _at(spec.radio)
		_radio.stations = stations
		_radio.station = tuned
		_shell.add_child(_radio)
		_radio.changed.connect(_show_lamps)
	return _radio


func _open_glove(player: Player) -> void:
	sound("garage_glove", _at(spec.glove), -4.0)
	if key == "visor" and not key_in and not Hands.has(self, HOOK + bay):
		Captions.say(self, "A key, wrapped in a gas receipt. It fits this one.")
		key_in = true
		_label_ignition()
		player.hint_changed.emit("Get out and in again on the driver's side to drive")
		return
	Captions.say(self, glove if not glove.is_empty() else "Napkins, and a map of a different city.")


func _turn_key(player: Player) -> void:
	if not key_in:
		if not Hands.has(self, HOOK + bay):
			var where := "The tag on it says %s. The keys are at the booth." % bay if key == "board" else "No key."
			Captions.say(self, where)
			return
		Hands.of(player).discard()
		key_in = true
		sound("garage_key", _at(spec.key), -8.0)
		_label_ignition()
	if driven():
		if engine_on:
			stop_engine()
		else:
			start_engine()
	elif drives:
		if _seats[0].sitter == player:
			player.stand()
			driver.use(player)
	elif battery == "dead":
		sound("garage_click", _at(spec.key), -6.0, 0.7)
		Captions.say(self, "Click.")
	else:
		sound("garage_crank_weak", Vector3(0, 0.6, spec.engine), 0.0, 1.0 if battery == "good" else 0.8)
		Captions.say(self, "It turns over, and thinks better of it.")


func _on_power_changed(on: bool) -> void:
	if on:
		if _radio != null:
			_radio.switch(false)
		return
	await get_tree().create_timer(4.0).timeout
	if is_inside_tree() and not Basement.of(self).power():
		var radio := radio_player()
		radio.station = tuned
		radio.switch(true)
		_show_lamps()


func _show_lamps() -> void:
	var weak := 1.0 if battery == "good" else 0.3
	var head := (1.0 if lights_on else 0.0) * weak
	if only_on_camera:
		head = 0.6
	var brake := 1.0 if driven() and motion.braking else 0.0
	for node: MeshInstance3D in _painted:
		if node.material_override == _paint_material:
			node.set_instance_shader_parameter(&"lamps", Color(head, head, brake, clampf(_dome, 0.0, 1.0)))
			node.set_instance_shader_parameter(&"signals", Vector2(0.0, 1.0 if engine_on and motion.gear < 0 else 0.0))
	if lights_on and _beam == null and not only_on_camera:
		_beam = _make_beam()
	if _beam != null:
		_beam.visible = lights_on
		_beam.light_energy = 9.0 * weak * lerpf(1.0, 0.55, dust)
		_beam.shadow_enabled = driven()
	var dash_lit := lights_on or engine_on
	for i: int in _dash.size():
		var glowing := dash_lit or (i == 1 and _radio != null and _radio.on)
		_dash[i].material_override = _card_material(cluster if i == 0 else radio_face, true) if glowing else null


func _make_beam() -> SpotLight3D:
	var made := SpotLight3D.new()
	var lens := _at(spec.lamps[0])
	made.position = Vector3(0, lens.y, lens.z + 0.05)
	made.rotation = Vector3(deg_to_rad(-3.5), PI, 0)
	made.light_color = Color("ffe6b4")
	made.spot_range = 34.0
	made.spot_angle = 36.0
	made.spot_angle_attenuation = 1.4
	made.spot_attenuation = 0.7
	made.light_specular = 0.6
	made.light_bake_mode = Light3D.BAKE_DISABLED
	made.shadow_bias = 0.06
	made.light_projector = load(ART + "beam.webp")
	_shell.add_child(made)
	return made


# Driving -------------------------------------------------------------------------------------


func start_engine() -> void:
	if engine_on or _starting > 0.0:
		return
	_starting = 0.9
	sound("garage_crank", Vector3(0, 0.6, spec.engine), 2.0, 1.25 if model == "pico" else 1.0)
	_make_speakers()


func stop_engine() -> void:
	if not engine_on:
		return
	engine_on = false
	_starting = 0.0
	if not is_queued_for_deletion() and not get_parent().get_parent().get_parent().is_queued_for_deletion():
		sound("garage_stop", Vector3(0, 0.6, spec.engine), 0.0)
	for speaker: AudioStreamPlayer3D in [_idle, _run, _squeal, _roll, _scrape]:
		speaker.stop()
	_show_lamps()


func _make_speakers() -> void:
	if _idle != null:
		return
	_idle = loop("loop_garage_idle", Vector3(0, 0.6, spec.engine), -2.0, 45.0, _shell)
	_run = loop("loop_garage_small" if model == "pico" else "loop_garage_drive", Vector3(0, 0.6, spec.engine), -80.0, 55.0, _shell)
	_squeal = loop("loop_garage_squeal", Vector3(0, 0.2, 0), -80.0, 50.0, _shell)
	_roll = loop("loop_garage_roll", Vector3(0, 0.2, 0), -80.0, 25.0, _shell)
	_scrape = loop("loop_garage_scrape", Vector3(0, 0.6, 0), -80.0, 40.0, _shell)


## The driver sat down.
func begin_driving(player: Player) -> void:
	if not _taken.has(player):
		_enter(player)
	if Hands.has(self, HOOK + bay):
		Hands.of(player).discard()
		key_in = true
	collision_layer = 1
	PhysicsServer3D.body_set_mode(get_rid(), PhysicsServer3D.BODY_MODE_KINEMATIC)
	motion.setup(self, spec, model)
	_was = global_transform
	ticketed = false
	if _ticket != null:
		_ticket.queue_free()
		_ticket = null
	_label_ignition()


## The driver got up. The engine stops and the car stays where it is.
func end_driving(player: Player) -> void:
	stop_engine()
	motion.halt()
	_steering.rotation.z = 0.0
	PhysicsServer3D.body_set_mode(get_rid(), PhysicsServer3D.BODY_MODE_STATIC)
	_visual.transform = Transform3D.IDENTITY
	_shell.transform = Transform3D.IDENTITY
	if is_inside_tree() and player.is_inside_tree():
		player.place(way_out(), player.yaw, 0.0)
	_left()
	_show_lamps()


## Somewhere beside the car where a person can stand. Behind it if nothing else
## is free, since the car just came from there.
func way_out() -> Vector3:
	var half: float = spec.half
	var long: float = spec.length / 2.0
	var door := _at(spec.eye).z
	var spots: Array[Vector3] = []
	for z: float in [door + 0.2, door - 0.5, door + 0.9, -long * 0.8, long * 0.8]:
		spots.append(Vector3(half + 0.45, 0, z))
		spots.append(Vector3(-half - 0.45, 0, z))
	spots.append_array([Vector3(0, 0, -long - 0.55), Vector3(0, 0, long + 0.55), Vector3(half * 0.8, 0, -long - 0.55), Vector3(-half * 0.8, 0, long + 0.55)])
	var space := get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS
	body.height = 1.7
	for spot: Vector3 in spots:
		var at := global_transform * spot
		var from := Vector3(global_position.x, at.y, global_position.z) + Vector3.UP * 1.0
		var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 0.7, 1, [get_rid()])
		var ground := space.intersect_ray(down)
		if ground.is_empty() or absf((ground.position as Vector3).y - at.y) > 0.4:
			continue
		var across := PhysicsRayQueryParameters3D.create(from, at + Vector3.UP * 1.0, 1, [get_rid()])
		if not space.intersect_ray(across).is_empty():
			continue # Through a wall.
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = body
		query.collision_mask = 1
		query.transform.origin = (ground.position as Vector3) + Vector3.UP * 0.92
		if space.intersect_shape(query, 1).is_empty():
			return (ground.position as Vector3) + Vector3.UP * 0.02
	return motion.trail_behind(long + 0.8, global_position)


## Puts the car somewhere at once.
func park(at: Transform3D) -> void:
	global_transform = at
	_was = at
	motion.halt()
	_visual.transform = Transform3D.IDENTITY


func _physics_process(delta: float) -> void:
	if not driven():
		if occupied() and not _seats.any(func(seat: Seat) -> bool: return seat.sitter != null):
			_left()
		elif not occupied() and _dome <= 0.0 and not _still_owed():
			set_physics_process(false)
			set_process(false)
		return
	if _starting > 0.0:
		_starting -= delta
		if _starting <= 0.0:
			engine_on = true
			for speaker: AudioStreamPlayer3D in [_idle, _run, _squeal, _roll, _scrape]:
				speaker.play()
			_show_lamps()
	_was = global_transform
	var braked := motion.braking
	var gear := motion.gear
	motion.step(delta, driver, engine_on)
	miles += absf(motion.speed) * delta / 1609.0
	if braked != motion.braking or (gear < 0) != (motion.gear < 0):
		_show_lamps()
	# The driver's body rides along, so the game knows where they are.
	var player := driver.player
	player.global_position = global_transform * Vector3(0, 0.01, 0)
	player.velocity = Vector3.ZERO


func _process(delta: float) -> void:
	if _dome > 0.0:
		_dome -= delta
		if _dome < 1.0:
			_show_lamps()
	if not driven():
		return
	_visual.global_transform = _was.interpolate_with(global_transform, Engine.get_physics_interpolation_fraction())
	motion.sway(delta)
	_shell.transform = Transform3D(Basis.from_euler(Vector3(motion.lean.x, 0, motion.lean.y)), Vector3(0, motion.heave, 0))
	_steering.rotation = Vector3(-float(spec.tilt), PI, 0)
	_steering.rotate_object_local(Vector3.BACK, motion.steer * 5.5)
	for hub: Node3D in _wheels:
		var side: float = hub.get_meta(&"side")
		hub.rotation.y = (0.0 if side > 0.0 else PI) + (motion.steer if hub.get_meta(&"front") else 0.0)
		(hub.get_child(0) as Node3D).rotation.x = motion.rolled * side
	_show_dials(absf(motion.speed) * 2.237, motion.rpm if engine_on else 0.0)
	driver.look(delta)
	if engine_on:
		_mix(delta)


func _mix(delta: float) -> void:
	var ease_in := 1.0 - exp(-12.0 * delta)
	var high := smoothstep(900.0, 2100.0, motion.rpm)
	var load_now := 0.45 + 0.55 * absf(motion.throttle)
	_idle.pitch_scale = clampf(motion.rpm / 720.0, 0.7, 2.4)
	_idle.volume_linear = lerpf(_idle.volume_linear, 1.1 * (1.0 - high * 0.85), ease_in)
	_run.pitch_scale = clampf(motion.rpm / (1600.0 if model == "pico" else 2400.0), 0.4, 2.4)
	_run.volume_linear = lerpf(_run.volume_linear, high * load_now * 1.3, ease_in)
	_squeal.volume_linear = lerpf(_squeal.volume_linear, clampf(motion.slip * 1.1, 0.0, 0.9), ease_in)
	_squeal.pitch_scale = clampf(0.86 + absf(motion.speed) * 0.018, 0.8, 1.3)
	_roll.volume_linear = lerpf(_roll.volume_linear, clampf(absf(motion.speed) / 16.0, 0.0, 0.8), ease_in)
	_roll.pitch_scale = clampf(0.7 + absf(motion.speed) * 0.04, 0.6, 1.8)
	_scrape.volume_linear = lerpf(_scrape.volume_linear, clampf(motion.scraping, 0.0, 0.8), ease_in)


## Called when it hits something, with the speed that was lost in m/s.
func bumped(hard: float, at: Vector3) -> void:
	if hard < 0.5:
		return
	sound("garage_thud", to_local(at), clampf(linear_to_db(hard / 5.0), -18.0, 6.0), randf_range(0.9, 1.1))
	driver.jolt(clampf(hard / 7.0, 0.05, 1.0))


# Left in the wrong place -----------------------------------------------------------------------


func in_the_way() -> bool:
	for zone: Node in get_tree().get_nodes_in_group(GarageKeepClear.GROUP):
		if (zone as GarageKeepClear).covers(self):
			return true
	return false


## A car left in front of a door is back in its own bay the next time nobody looks.
func _still_owed() -> bool:
	if not drives or not in_the_way():
		return false
	if Engine.get_physics_frames() % 30 != 0:
		return true
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return true
	var away := global_position - player.camera.global_position
	var near_home := home.origin.distance_to(player.global_position)
	if away.length() < 14.0 or near_home < 14.0 or (away.normalized().dot(-player.camera.global_basis.z) > 0.2 and away.length() < 60.0):
		return true
	tow()
	return false


func tow() -> void:
	park(home)
	ticketed = true
	_show_ticket()


func _show_ticket() -> void:
	if _ticket != null:
		return
	_ticket = pivot(Vector3(float(spec.eye[0]) * 0.7, float(spec.hood) + 0.07, float(spec.cabin[0]) + 0.06), _shell)
	_ticket.rotation = Vector3(-1.05, 0.0, 0.1)
	box(Vector3(0.11, 0.19, 0.002), Vector3.ZERO, "#e9e0b4 r0.9", _ticket)
	words("PARKED IN\nFRONT OF\nTHE DOOR", 0.014, Vector3(0, 0.03, 0.002), Color("a03028"), "sign", _ticket)
	words("put it back.  Ivy", 0.014, Vector3(0, -0.055, 0.002), Color("25356b"), "hand", _ticket)


# Memory ----------------------------------------------------------------------------------------


func capture() -> Variant:
	# The save reads where the player is right after this, and nobody may wake up
	# inside a car. The next physics step puts them back in the seat.
	if driven():
		driver.player.global_position = way_out()
	if only_on_camera:
		return {}
	var state := {"lights": lights_on, "dust": snappedf(dust, 0.01)}
	if _radio != null:
		state["radio"] = [_radio.on, _radio.station]
	if drives:
		var at := global_position - (get_parent() as Node3D).global_position
		state.merge({"key": key_in, "miles": miles, "ticket": ticketed, "at": [at.x, at.y, at.z],
				"yaw": global_rotation.y, "pitch": global_rotation.x, "roll": global_rotation.z})
	return state


func restore(state: Variant) -> void:
	lights_on = state.get("lights", false)
	dust = state.get("dust", dust)
	_repaint()
	if state.has("radio"):
		var radio := radio_player()
		radio.station = int(state.radio[1])
		radio.switch(state.radio[0])
	if drives and state.has("at"):
		key_in = state.get("key", key_in)
		miles = state.get("miles", miles)
		ticketed = state.get("ticket", false)
		var at := Vector3(state.at[0], state.at[1], state.at[2]) + (get_parent() as Node3D).global_position
		park(Transform3D(Basis.from_euler(Vector3(state.get("pitch", 0.0), state.yaw, state.get("roll", 0.0))), at))
		FloorManager.when_complete(func() -> void:
			if is_inside_tree() and in_the_way() and not occupied():
				tow())
		if ticketed:
			_show_ticket()
	_show_lamps()


## A picture as a material, for whatever hangs in the garage.
static func picture(id: String, rough := 0.6) -> StandardMaterial3D:
	var key_of := "%s %s" % [id, rough]
	if not _cards.has(key_of):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(ART + id)
		made.roughness = rough
		_cards[key_of] = made
	return _cards[key_of]
