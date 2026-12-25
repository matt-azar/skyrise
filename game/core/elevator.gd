class_name Elevator
extends Node3D
## The working elevator: cab, both sets of doors, buttons and signs.
##
## The whole rig sits at the current level. During a ride the doors are shut, so
## the old floor unloads, the rig and its passenger jump to the new height, and
## the doors open once the next floor is ready. The doorway faces +Z and the
## floor scene leaves a matching opening in its wall (see data/building.json).
##
## On a floor with several storeys, the others get a closed landing whose button
## brings the rig. Rides between them keep the floor loaded.

signal arrived(level: int)

const DOOR_SECONDS := 1.3
const OPEN_SECONDS := 8.0
const LONGEST_RIDE := 6.0
const HALF_WIDTH := 1.1
const CAB_FRONT := 0.95
const CAB_HEIGHT := 2.6

@export var floors: FloorManager
@export var player: Player

var level := 1
## Where a ride is heading, or 0 when still.
var destination := 0

## Keeps the doors shut, whoever calls. The finale does this behind the player.
var held := false:
	set(on):
		held = on
		if on:
			close_doors()

var _door_width: float = Building.data().elevator.door_width
var _door_height: float = Building.data().elevator.door_height
var _opening := 0.0
var _wanted := 0.0
var _idle := 0.0
var _leaves: Array[AnimatableBody3D] = []
var _signs: Array[Label3D] = []
var _panel: ElevatorPanel
var _directory: ElevatorDirectory
var _motor: AudioStreamPlayer3D
var _is_preparing := false
var _is_loaded := false
var _landings: Dictionary[int, Node3D] = {}
var _recorder := CctvRecorder.new()


func _ready() -> void:
	_build_cab()
	_build_doors()
	_build_controls()
	_decorate_cab()
	Blocks.light_from_probes(self)
	_update_signs(level)
	_motor = AudioStreamPlayer3D.new()
	_motor.name = "Motor"
	_motor.stream = Sounds.stream("loop_elevator")
	_motor.position.y = CAB_HEIGHT
	add_child(_motor)
	floors.changed.connect(_build_landings)
	add_child(_recorder)


func _physics_process(delta: float) -> void:
	if _wanted < 1.0 and _opening > 0.0 and passenger_in_doorway():
		_wanted = 1.0 # Never close on the player.
	if (_opening == 0.0 and _wanted > 0.0) or (_opening == 1.0 and _wanted < 1.0):
		Sounds.play(self, "elevator_doors", Vector3(0, 1.2, 1.1), -2.0)
	_opening = move_toward(_opening, _wanted, delta / DOOR_SECONDS)
	var slide := smoothstep(0.0, 1.0, _opening) * (_door_width / 2.0 - 0.02)
	for i: int in _leaves.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		_leaves[i].position.x = side * (_door_width / 4.0 + slide)
	if destination == 0 and _opening >= 1.0 and not passenger_in_cab():
		_idle += delta
		if _idle > OPEN_SECONDS:
			close_doors()
	else:
		_idle = 0.0


func is_open() -> bool:
	return _opening >= 1.0


## How far open the doors are, from 0 to 1.
func openness() -> float:
	return _opening


func is_shut() -> bool:
	return _opening <= 0.0


func open_doors() -> void:
	if destination == 0 and not held:
		_wanted = 1.0
		_idle = 0.0


func close_doors() -> void:
	if destination == 0:
		_wanted = 0.0


func passenger_in_cab() -> bool:
	var at := to_local(player.global_position)
	return absf(at.x) < HALF_WIDTH and at.z > -1.1 and at.z < 0.68 and absf(at.y) < 1.0


func passenger_in_doorway() -> bool:
	var at := to_local(player.global_position)
	return absf(at.x) < _door_width / 2.0 + 0.25 and at.z >= 0.68 and at.z < 1.7 \
			and absf(at.y) < 1.0


## Offers only one level, with one large button, or every stop again with 0.
func offer_only(only_level: int) -> void:
	_panel.offer_only(only_level)


## Takes the rig out of a level that has no elevator. `place_at` brings it back.
func put_away() -> void:
	visible = false
	process_mode = PROCESS_MODE_DISABLED
	position.y = Building.elevation(level) - 60.0


## Puts the rig at a level without a ride.
func place_at(new_level: int) -> void:
	visible = true
	process_mode = PROCESS_MODE_INHERIT
	level = new_level
	position.y = Building.elevation(level)
	_update_signs(level)
	_show_landings()


## Comes empty to a landing on the loaded floor where somebody called.
func call_to(new_level: int) -> void:
	if destination != 0:
		return
	if new_level == level:
		open_doors()
		return
	destination = new_level
	_wanted = 0.0
	while not is_shut():
		await get_tree().physics_frame
	await _travel(level, new_level, false)
	Sounds.play(self, "elevator_ding", Vector3(0, 2.3, 1.0), -8.0)
	destination = 0
	open_doors()


## Lets the security cameras take their stills of the floor before it goes away.
func record_floor(patience := CctvRecorder.PATIENCE) -> void:
	if not Args.has("shots") and not Args.has("bench"):
		await _recorder.record(floors, Cctv.our_folder(), patience)


## Rides to a level. Stays put if the passenger steps out as the doors close.
func ride_to(new_level: int) -> void:
	if destination != 0:
		return
	if new_level == level:
		open_doors()
		return
	destination = new_level
	_light_button(new_level, true)
	_wanted = 0.0
	while not is_shut():
		await get_tree().physics_frame
		if _wanted > 0.0: # Something was in the way.
			_cancel_ride()
			return
	if not passenger_in_cab():
		_cancel_ride()
		return
	var from := level
	player.rumble = 0.0025
	_run_motor(true)
	_prepare(new_level)
	await _travel(from, new_level)
	if not _is_loaded:
		# Go back rather than open onto nothing.
		push_error("Level %d failed to load" % new_level)
		await _travel(new_level, from)
		await floors.load_floor(from, true)
	player.rumble = 0.0
	_run_motor(false)
	Sounds.play(self, "elevator_ding", Vector3(0, 2.3, 1.0), -8.0)
	_light_button(new_level, false)
	destination = 0
	floors.announce()
	arrived.emit(level)
	open_doors()


## Changes floors while the rig is on its way.
func _prepare(new_level: int) -> void:
	_is_preparing = true
	if not floors.holds(new_level):
		await record_floor() # Nobody can see the floor any more.
		await floors.clear_floor()
	_is_loaded = await floors.load_floor(new_level, true)
	_is_preparing = false


func _travel(from: int, to: int, with_player := true) -> void:
	var seconds := clampf(3.0 + absi(to - from) * 0.15, 4.0, LONGEST_RIDE)
	if Finale.is_ascent(from, to):
		seconds = Finale.ASCENT_SECONDS
	var elapsed := 0.0
	while elapsed < seconds or _is_preparing:
		await get_tree().process_frame
		if not get_tree().paused:
			# Slows down near the end for a floor that is not ready, without stopping.
			var pace := 1.0 if not _is_preparing else clampf((seconds - elapsed) / seconds * 4.0 - 0.4, 0.0, 1.0)
			elapsed += get_process_delta_time() * pace
		_update_signs(roundi(lerpf(from, to, smoothstep(0.0, 1.0, elapsed / seconds))))
	var before := position.y
	place_at(to)
	if with_player:
		player.carry(Vector3.UP * (position.y - before))


func _run_motor(running: bool) -> void:
	var tween := create_tween()
	if running:
		_motor.volume_db = -30.0
		_motor.play(randf() * _motor.stream.get_length())
		tween.tween_property(_motor, "volume_db", 2.0, 1.2)
	else:
		tween.tween_property(_motor, "volume_db", -40.0, 0.8)
		tween.tween_callback(_motor.stop)


func _cancel_ride() -> void:
	_light_button(destination, false)
	destination = 0
	open_doors()


func _light_button(for_level: int, lit: bool) -> void:
	_panel.light(for_level, lit)


## Shut doors, a sign and a call button for each storey of the loaded floor.
func _build_landings() -> void:
	for landing: Node3D in _landings.values():
		landing.queue_free()
	_landings.clear()
	_signs = _signs.slice(0, 2) # The rig's own.
	if floors.floor_root == null:
		return
	var stops := Building.storeys(Building.stop_at(floors.level).floor)
	if stops.size() < 2:
		return
	for stop: Dictionary in stops:
		var at_level := floors.base + int(stop.get("storey", 0))
		var landing := StaticBody3D.new()
		landing.name = "Landing%d" % at_level
		landing.top_level = true
		add_child(landing)
		landing.global_position = Vector3(global_position.x, Building.elevation(at_level), global_position.z)
		_build_frame(landing)
		Blocks.add_box(landing, "Doors", Vector3(_door_width, _door_height + 0.04, 0.04),
				Vector3(0, _door_height / 2.0 + 0.02, 1.14), "steel")
		for side: float in [-1.0, 1.0]:
			_add_door_panel(landing, Vector3(side * _door_width / 4.0, 0, 1.14))
		_add_sign(Vector3(0, _door_height + 0.28, 1.42), false, landing)
		var button := _add_button("▲▼", Vector3(_door_width / 2 + 0.35, 1.1, 1.42), landing)
		button.name = "CallButton"
		button.prompt = "Call elevator"
		button.used.connect(func(_by: Player) -> void: call_to(at_level))
		Blocks.light_from_probes(landing)
		_landings[at_level] = landing
	_update_signs(level)
	_show_landings()


## The rig stands in for the landing where it is.
func _show_landings() -> void:
	for at_level: int in _landings:
		var here := at_level != level
		_landings[at_level].visible = here
		_landings[at_level].process_mode = PROCESS_MODE_INHERIT if here else PROCESS_MODE_DISABLED


func _update_signs(shown: int) -> void:
	for sign_label: Label3D in _signs:
		sign_label.text = Building.label_of(shown)
	_panel.show_level(shown)
	_directory.show_level(shown)


func _build_cab() -> void:
	var body := StaticBody3D.new()
	body.name = "Cab"
	add_child(body)
	var deep := 2.0
	Blocks.add_box(body, "Floor", Vector3(2.3, 0.1, deep + 0.05), Vector3(0, -0.05, -0.025), "stone_dark")
	Blocks.add_box(body, "Sill", Vector3(_door_width, 0.1, 0.35), Vector3(0, -0.05, 1.175), "steel")
	Blocks.add_box(body, "Ceiling", Vector3(2.3, 0.1, deep), Vector3(0, CAB_HEIGHT + 0.05, 0), "steel")
	Blocks.add_box(body, "Back", Vector3(2.3, CAB_HEIGHT, 0.1), Vector3(0, CAB_HEIGHT / 2, -1.05), "metal_dark")
	_add_panels(body, "Back", Vector3(0, 0, -0.99), 0.0)
	for side: float in [-1.0, 1.0]:
		Blocks.add_box(body, "Side%d" % int(side), Vector3(0.1, CAB_HEIGHT, deep),
				Vector3(side * 1.15, CAB_HEIGHT / 2, 0), "metal_dark")
		_add_panels(body, "Side%d" % int(side), Vector3(side * 1.09, 0, -0.03), -side * PI / 2.0)
		Blocks.add_mesh(body, "Rail%d" % int(side), Blocks.rounded_mesh(Vector3(0.035, 0.035, 1.7), 0.017, "steel"),
				Vector3(side * 1.02, 0.95, -0.05))
		for z: float in [-0.7, 0.6]:
			Blocks.add_mesh(body, "Bracket", Blocks.box_mesh(Vector3(0.07, 0.015, 0.03), "steel"),
					Vector3(side * 1.06, 0.945, z))
		var return_width := (2.3 - _door_width) / 2.0
		Blocks.add_box(body, "Front%d" % int(side), Vector3(return_width, CAB_HEIGHT, 0.05),
				Vector3(side * (_door_width / 2 + return_width / 2), CAB_HEIGHT / 2, CAB_FRONT + 0.025),
				"steel")
	var above := CAB_HEIGHT - _door_height
	Blocks.add_box(body, "Header", Vector3(_door_width, above, 0.05),
			Vector3(0, _door_height + above / 2, CAB_FRONT + 0.025), "steel")
	var reflections := ReflectionProbe.new() # Or the metal would mirror the sky.
	reflections.name = "Reflections"
	reflections.position.y = CAB_HEIGHT / 2.0
	reflections.size = Vector3(2.4, CAB_HEIGHT + 0.2, 2.5)
	reflections.box_projection = true
	reflections.blend_distance = 0.05
	reflections.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	add_child(reflections)
	# A steel panel hung below a glowing one, so light spills out around its edge.
	Blocks.add_mesh(body, "Light", Blocks.box_mesh(Vector3(2.0, 0.02, 1.75), "light_panel"),
			Vector3(0, CAB_HEIGHT - 0.01, -0.03))
	Blocks.add_mesh(body, "Canopy", Blocks.rounded_mesh(Vector3(1.86, 0.03, 1.61), 0.012, "steel"),
			Vector3(0, CAB_HEIGHT - 0.085, -0.03))
	for x: float in [-0.55, 0.55]:
		for z: float in [-0.5, 0.44]:
			Blocks.add_mesh(body, "Downlight", Blocks.cylinder_mesh(Vector3(0.11, 0.01, 0.11), "light_panel"),
					Vector3(x, CAB_HEIGHT - 0.101, z))
	var light := OmniLight3D.new()
	light.position = Vector3(0, CAB_HEIGHT - 0.4, -0.05)
	light.omni_range = 3.2
	light.light_energy = 1.4
	light.light_color = Color(1.0, 0.94, 0.84)
	add_child(light)


## Three wood panels with dark gaps between them, in an upper and a lower row.
func _add_panels(body: Node, id: String, at: Vector3, turn: float) -> void:
	var wall := Node3D.new()
	wall.name = id + "Panels"
	wall.position = at
	wall.rotation.y = turn
	body.add_child(wall)
	for i: int in 3:
		var across := (i - 1) * (0.72 if id == "Back" else 0.63)
		var wide := 0.7 if id == "Back" else 0.61
		Blocks.add_mesh(wall, "Upper", Blocks.rounded_mesh(Vector3(wide, 1.4, 0.02), 0.004, "wood"),
				Vector3(across, 1.74, 0))
		Blocks.add_mesh(wall, "Lower", Blocks.rounded_mesh(Vector3(wide, 0.9, 0.02), 0.004, "wood"),
				Vector3(across, 0.57, 0))


## Goes around the landing, to match the shafts beside it.
func _build_frame(parent: Node3D) -> void:
	var frame := Node3D.new()
	frame.name = "Frame"
	frame.position.z = 1.43
	parent.add_child(frame)
	for side: float in [-1.0, 1.0]:
		Blocks.add_mesh(frame, "Jamb", Blocks.rounded_mesh(Vector3(0.12, _door_height + 0.12, 0.1), 0.012, "steel"),
				Vector3(side * (_door_width / 2.0 + 0.06), _door_height / 2.0 + 0.06, 0))
	Blocks.add_mesh(frame, "Header", Blocks.rounded_mesh(Vector3(_door_width + 0.24, 0.12, 0.1), 0.012, "steel"),
			Vector3(0, _door_height + 0.06, 0))


func _add_door_panel(parent: Node3D, at: Vector3) -> void:
	Blocks.add_mesh(parent, "Panel", Blocks.rounded_mesh(Vector3(0.45, _door_height - 0.24, 0.054), 0.005, "steel"),
			at + Vector3(0, _door_height / 2.0 + 0.01, 0))


func _build_doors() -> void:
	_build_frame(self)
	for z: float in [1.04, 1.14]: # Cab doors, then landing doors.
		for i: int in 2:
			var leaf := AnimatableBody3D.new()
			leaf.name = "%s%s" % ["CabDoor" if z < 1.1 else "LandingDoor", "Left" if i == 0 else "Right"]
			leaf.sync_to_physics = false
			leaf.position = Vector3(0, 0, z)
			add_child(leaf)
			Blocks.add_box(leaf, "Leaf", Vector3(_door_width / 2.0, _door_height + 0.04, 0.04),
					Vector3(0, _door_height / 2.0 + 0.02, 0), "steel")
			_add_door_panel(leaf, Vector3.ZERO)
			_leaves.append(leaf)


func _build_controls() -> void:
	_add_sign(Vector3(0, _door_height + 0.2, CAB_FRONT - 0.01), true)
	_add_sign(Vector3(0, _door_height + 0.28, 1.42), false)
	var call_button := _add_button("▲▼", Vector3(_door_width / 2 + 0.35, 1.1, 1.42))
	call_button.name = "CallButton"
	call_button.prompt = "Call elevator"
	call_button.used.connect(func(_by: Player) -> void: open_doors())
	_panel = ElevatorPanel.new()
	_panel.name = "Panel"
	_panel.position.z = CAB_FRONT
	_panel.rotation.y = PI
	_panel.may_type = func() -> bool:
		return destination == 0 and player.station == null and not player.frozen and passenger_in_cab() \
				and not Captions.is_asking(self)
	add_child(_panel)
	_panel.chosen.connect(ride_to)
	_panel.doors_wanted.connect(func(open: bool) -> void: open_doors() if open else close_doors())


## What hangs on the cab's walls: a picture, a relief, the directory and a camera.
func _decorate_cab() -> void:
	_directory = ElevatorDirectory.new()
	_directory.name = "Directory"
	_directory.position = Vector3(1.079, 1.73, -0.03)
	_directory.rotation.y = -PI / 2.0
	add_child(_directory)
	var relief := (load("res://game/props/artwork/elevator_relief.gd") as GDScript).new() as Node3D
	relief.name = "Relief"
	relief.position = Vector3(-1.079, 1.73, -0.03)
	relief.rotation.y = PI / 2.0
	add_child(relief)
	var picture := FramedPicture.new()
	picture.name = "Picture"
	# One of the painter's hours, whichever comes next on the computer's clock.
	var hour := int(Time.get_time_dict_from_system().hour)
	for next: int in [6, 9, 12, 15, 18, 24]:
		if hour < next:
			picture.picture = "hour_%02d" % next
			break
	picture.width = 1.02
	picture.frame = "brass"
	picture.room = 1.5
	picture.position = Vector3(0, 1.74, -0.979)
	add_child(picture)
	var camera := (load("res://game/props/security_camera.tscn") as PackedScene).instantiate() as SecurityCamera
	camera.name = "Camera"
	camera.feed = "Elevator car"
	camera.order = 90
	camera.tilt = 34.0
	camera.field = 82.0
	camera.position = Vector3(0.86, 2.2, -0.99)
	camera.rotation.y = -0.5
	add_child(camera)


func _add_button(text: String, at: Vector3, parent: Node3D = self) -> Interactable:
	var button := Interactable.new()
	button.position = at
	parent.add_child(button)
	button.used.connect(func(_by: Player) -> void: Sounds.play(button, "button", Vector3.ZERO, -14.0))
	Blocks.add_mesh(button, "Plate", Blocks.box_mesh(Vector3(0.1, 0.1, 0.02), "metal_dark"), Vector3.ZERO)
	Blocks.add_shape(button, "Shape", Vector3(0.15, 0.12, 0.05), Vector3.ZERO)
	var label := _label(text, 40)
	label.name = "Label"
	label.position.z = 0.012
	button.add_child(label)
	return button


func _add_sign(at: Vector3, inside: bool, parent: Node3D = self) -> void:
	var plate := Node3D.new()
	plate.name = "CabSign" if inside else "LandingSign"
	plate.position = at
	if inside:
		plate.rotation.y = PI
	parent.add_child(plate)
	Blocks.add_mesh(plate, "Plate", Blocks.box_mesh(Vector3(0.34, 0.16, 0.02), "metal_dark"), Vector3.ZERO)
	var label := _label("", 90)
	label.modulate = Color(1.0, 0.72, 0.3)
	label.position.z = 0.012
	plate.add_child(label)
	_signs.append(label)


func _label(text: String, size: int) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.001
	label.outline_size = 0
	return label
