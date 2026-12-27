class_name MoonRover
extends Prop
## Buttercup, the station's rover. Climb in from the left to drive and from the right to ride.
## MoonRoverMotion moves her, MoonRoverDriver is the seat, and MoonRoverTrail takes what she
## leaves in the dust. She stays wherever she is left.

signal leapt(meters: float)
signal moved_on(from: Vector3, to: Vector3) ## Each step while driven, for the course.

const PASSENGER := Vector3(-0.42, 0.81, -0.28)
const PANEL := Vector3(0.12, 1.14, 0.70)
# Made by tools/moon/models/rover.py, which has the same places.
const MODEL := "res://art/models/moon_rover/rover.glb"
const LOOKS: Array[String] = ["paint", "foil", "wire", "web", "quilt"] ## Materials moon_rover_... that only she has.
const DISH := Vector3(-0.34, 2.28, 1.44)
const STICK := Vector3(0.01, 0.905, -0.135)
const DOG := Vector3(0.36, 1.362, 0.86)
const HINGE := Vector3(0.52, 0.50, 0.355) ## Of the arms, on the frame: how far out, and how high the upper and the lower one.
const HUB_IN := 0.13 # Where an arm ends, inside the hub's middle.
## What the direction finder can listen for: a name on the panel, and a place on the ground.
const BEACONS: Array[Array] = [["ROVER PARK", "rover_park"], ["AIRLOCK", "porch"], ["SUPPER HILL", "chairs"], ["HOUSE ROCK", "house_rock"], ["THE WELL", "well"],
	["PROSPECTOR 4", "probe"], ["FAR PAD", "far_pad"], ["RIM PAD", "rim_pad"], ["NW CRATER", "earth_set"]]
const LEAP := 0.75 # Seconds in the air that count.

var motion := MoonRoverMotion.new()
var driver: MoonRoverDriver
var visual: Node3D # Between physics steps.
var lamps_on := false
var beacon := 0
var odometer := 41200.0
var leaps := 0
var longest := 0.0
var last_leap := 0.0
var home: Transform3D
## Drives instead of the keys, for tests and pictures: returns what the stick would.
var pilot: Callable

var _was := Transform3D.IDENTITY
var _seat: Seat
var _hubs: Array[Node3D] = []
var _spins: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _dish: Node3D
var _stick: Node3D
var _dog: Node3D
var _dog_lean := Vector2.ZERO
var _dog_going := Vector2.ZERO
var _panel: MoonRoverPanel
var _doors: Array[Interactable] = []
var _handles: Array[Interactable] = []
var _beam: SpotLight3D
var _lenses: StandardMaterial3D
var _figure: MeshInstance3D
var _parts: Dictionary[StringName, MeshInstance3D] = {}
var _coats: Array[ShaderMaterial] = []
var _in_sun := true
var _shine := -1.0
var _shown: Array[GeometryInstance3D] = []
var _look := 0.0
var _motor: AudioStreamPlayer
var _rolling: AudioStreamPlayer
var _trail: MoonRoverTrail
var _course: MoonRoverCourse
var _base: MoonBase
var _owed := 0.0
var _told_dark := false
var _told_limit := false
var _set_off := false
var _calling := false
var _called := 0.0


func _ready() -> void:
	add_to_group(&"hollow")
	remember()
	home = global_transform
	visual = pivot(Vector3.ZERO)
	var model := (load(MODEL) as PackedScene).instantiate()
	for made: Node in model.find_children("*", "MeshInstance3D", true, false):
		_parts[made.name] = made as MeshInstance3D
	_place(&"Body", visual)
	for look: String in LOOKS:
		_coats.append(load("res://art/materials/moon_rover_%s.tres" % look) as ShaderMaterial)
	_build_wheels()
	_build_dish()
	_build_dog()
	_build_panel()
	_build_seats()
	_build_lamps()
	for side: float in [1.0, -1.0]:
		words("BUTTERCUP", 0.038, Vector3(side * 0.6835, 0.446, 0.10), Color("1b1f1e"), "sign", visual).rotation.y = side * PI / 2.0
	_figure = _place(&"Driver", visual, Vector3(0.40, 0.70, -0.20))
	_figure.visible = false
	_parts.clear()
	model.free()
	MoonBase.outdoors(self)
	for quiet: Node3D in [_panel, _dog, _dog.get_parent() as Node3D]: # Too small for shadows of their own.
		for node: Node in quiet.find_children("*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node: Node in visual.find_children("*", "GeometryInstance3D", true, false):
		_shown.append(node as GeometryInstance3D)
	_pose(0.0)
	set_process(false)
	set_physics_process(false)
	FloorManager.when_complete(_start)


func _start() -> void:
	if not is_inside_tree():
		return
	_base = MoonBase.of(self)
	_trail = get_parent().get_node_or_null(^"RoverTrail") as MoonRoverTrail
	_course = get_parent().get_node_or_null(^"RoverCourse") as MoonRoverCourse
	motion.setup(self, get_parent().get_node_or_null(^"Ground") as MoonGround, null)
	_see_sun()
	_show_shine()
	_show_panel(1.0)
	var watch := Timer.new() # The sun may set while she stands far away.
	watch.wait_time = 0.5
	watch.timeout.connect(_show_shine)
	add_child(watch)
	watch.start()


# Building --------------------------------------------------------------------------------


## Takes a part out of the model and puts it where it belongs.
func _place(id: StringName, parent: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var piece := _parts[id]
	_parts.erase(id)
	piece.get_parent().remove_child(piece)
	piece.owner = null
	parent.add_child(piece)
	piece.position = at
	return piece


func _build_wheels() -> void:
	var tire := _place(&"Wheel", visual)
	for i: int in 4:
		var spot := MoonRoverMotion.WHEELS[i]
		var side := signf(spot.x)
		var hub := pivot(Vector3(spot.x, MoonRoverMotion.RADIUS, spot.z), visual)
		_place(StringName("Fender%d" % i), hub)
		var turning := pivot(Vector3.ZERO, hub)
		var wheel := tire if i == 0 else tire.duplicate() as MeshInstance3D
		if i == 0:
			visual.remove_child(wheel)
		turning.add_child(wheel)
		wheel.position = Vector3.ZERO
		wheel.rotation.y = 0.0 if side > 0.0 else PI # Its outside is out.
		_hubs.append(hub)
		_spins.append(turning)
		_arms.append(_place(StringName("Upper%d" % i), visual, Vector3(side * HINGE.x, HINGE.y, spot.z)))
		_arms.append(_place(StringName("Lower%d" % i), visual, Vector3(side * HINGE.x, HINGE.z, spot.z)))


func _build_dish() -> void:
	_dish = _place(&"Dish", visual, DISH)


func _build_dog() -> void:
	var ledge := _place(&"Ledge", visual, DOG)
	_dog = _place(&"Dog", ledge, Vector3(0, 0.056, -0.034))


func _build_panel() -> void:
	_panel = MoonRoverPanel.new()
	_panel.name = "Panel"
	visual.add_child(_panel)
	_panel.position = PANEL
	_panel.basis = Basis(Vector3.UP, PI - 0.12) * Basis(Vector3.RIGHT, -0.72)
	_panel.build(self)
	_reach("Switch the headlamps", Vector3(0.06, 0.05, 0.05), _panel.spot(800, 728), func(_who: Player) -> void: toggle_lamps(), _panel)
	_reach("Select the next beacon", Vector3(0.07, 0.05, 0.05), _panel.spot(980, 728), func(_who: Player) -> void: next_beacon(), _panel)
	_reach("Change the map scale", Vector3(0.07, 0.05, 0.05), _panel.spot(1150, 728), func(_who: Player) -> void: zoom_chart(), _panel)
	_reach("Tap the dog", Vector3(0.09, 0.11, 0.13), DOG + Vector3(0, 0.045, 0), func(_who: Player) -> void: _dog_going += Vector2(7.0, 2.0), visual)
	_stick = _place(&"Stick", visual, STICK)


func _build_seats() -> void:
	driver = MoonRoverDriver.new()
	driver.name = "Driver"
	driver.rover = self
	driver.set_meta(&"inside", true)
	driver.collision_layer = 0 # Reached through the handle at the side.
	driver.position = MoonRoverDriver.EYE
	add_child(driver)
	Blocks.add_shape(driver, "Shape", Vector3(0.1, 0.1, 0.1), Vector3.ZERO)
	driver.view = Marker3D.new()
	add_child(driver.view)
	driver.view.transform = Transform3D(Basis(Vector3.UP, PI), MoonRoverDriver.EYE)
	_seat = Seat.new()
	_seat.name = "Passenger"
	_seat.position = PASSENGER
	_seat.size = Vector3(0.1, 0.1, 0.1)
	visual.add_child(_seat)
	_seat.collision_layer = 0
	for side: float in [1.0, -1.0]:
		var door := handle("Get in to drive" if side > 0.0 else "Sit in the passenger seat", Vector3(0.14, 1.15, 1.1), Vector3(side * 1.0, 1.0, -0.05),
				_climb_in if side > 0.0 else _ride_along)
		door.name = "Left" if side > 0.0 else "Right"
		_doors.append(door)
	_reach("Move to the driver seat", Vector3(0.18, 0.18, 0.18), Vector3(0, 0.96, -0.03), func(who: Player) -> void:
		if _seat.sitter == who:
			who.stand()
			_climb_in(who), visual)


func _reach(prompt: String, size: Vector3, at: Vector3, action: Callable, parent: Node3D) -> void:
	var made := handle(prompt, size, at, action, parent)
	made.name = prompt.to_pascal_case()
	made.enabled = false
	made.collision_layer = 0
	_handles.append(made)


func _build_lamps() -> void:
	_lenses = StandardMaterial3D.new()
	_lenses.albedo_color = Color("e9ecec")
	_lenses.roughness = 0.2
	_lenses.emission = Color("fff0cf")
	_place(&"Lens", visual).material_override = _lenses


## The driver as seen from behind: nobody sees themselves from the seat.
func show_figure(on: bool) -> void:
	_figure.visible = on


# Getting in and out ----------------------------------------------------------------------


func driven() -> bool:
	return driver.player != null


func occupied() -> bool:
	return driven() or _seat.sitter != null


func _climb_in(who: Player) -> void:
	if occupied():
		return
	driver.use(who)


func _ride_along(who: Player) -> void:
	if occupied():
		return
	_seat.use(who)
	_settle_in(true)
	collision_layer = 0 # Or it would hide what is in reach.
	set_physics_process(true)
	set_process(true)
	who.hint_changed.emit("Use the control stick to drive     Walk to get out")


## Handles at the side for those outside, and small ones for those inside.
func _settle_in(on: bool) -> void:
	_calling = false
	for door: Interactable in _doors:
		door.enabled = not on
		door.collision_layer = 0 if on else Interactable.LAYER
	for thing: Interactable in _handles:
		thing.enabled = on
		thing.collision_layer = Interactable.LAYER if on else 0
	(_handles[-1] as Interactable).enabled = on and not driven()


func begin_driving(who: Player) -> void:
	_settle_in(true)
	_handles[-1].collision_layer = 0 # The stick is already in hand.
	collision_layer = 1
	who.add_collision_exception_with(self)
	PhysicsServer3D.body_set_mode(get_rid(), PhysicsServer3D.BODY_MODE_KINEMATIC)
	motion.setup(self, get_parent().get_node_or_null(^"Ground") as MoonGround, who)
	_was = global_transform
	_set_off = false
	set_process(true)
	set_physics_process(true)
	_make_speakers()
	if _trail != null:
		_trail.roll(global_position, global_basis.z, false)
	if _base != null:
		_base.tell(&"rover", {"driving": true})


func end_driving(who: Player) -> void:
	PhysicsServer3D.body_set_mode(get_rid(), PhysicsServer3D.BODY_MODE_STATIC)
	if not motion.is_at_rest():
		_rest_at(motion.at, atan2(motion.turned.z.x, motion.turned.z.z))
	visual.transform = Transform3D.IDENTITY
	motion.take(global_transform)
	_pose(0.0)
	show_figure(false)
	_settle_in(false)
	for speaker: AudioStreamPlayer in [_motor, _rolling]:
		if speaker != null:
			speaker.stop()
	if is_inside_tree() and who.is_inside_tree() and not is_queued_for_deletion():
		who.place(way_out(), who.yaw, 0.0)
	who.remove_collision_exception_with(self)
	if _base != null and is_instance_valid(_base):
		_base.tell(&"rover", {"driving": false})
	set_process(_dog_going.length() > 0.1)
	set_physics_process(false)


func _rest_at(where: Vector3, yaw: float) -> void:
	global_transform = MoonRoverMotion.parked(where, yaw)
	motion.take(global_transform)


## Ground beside her where a person can stand.
func way_out() -> Vector3:
	var space := get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS
	body.height = 1.7
	var skip: Array[RID] = [get_rid()]
	if driven():
		skip.append(driver.player.get_rid())
	for away: float in [0.0, 0.7, 1.6]:
		for spot: Vector3 in [Vector3(1.5 + away, 0, -0.2), Vector3(-1.5 - away, 0, -0.2), Vector3(1.5 + away, 0, 0.9), Vector3(-1.5 - away, 0, -1.2), Vector3(0, 0, -2.2 - away), Vector3(0, 0, 2.3 + away)]:
			var at := global_transform * spot
			at.y = MoonGround.height(at)
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = body
			query.collision_mask = 1
			query.exclude = [skip[-1]] if driven() else []
			query.transform.origin = at + Vector3.UP * (0.92 + (1.0 - MoonGround.normal(at).y) * 0.5)
			if not space.intersect_shape(query, 1).is_empty():
				continue
			var across := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.3, at + Vector3.UP * 1.2, 1, skip)
			if space.intersect_ray(across).is_empty():
				return at + Vector3.UP * 0.05
	var last := global_position + global_basis.x * 1.6
	last.y = MoonGround.height(last) + 0.3
	return last


# Driving ---------------------------------------------------------------------------------


func _physics_process(delta: float) -> void:
	if _calling:
		_come(delta)
	if not driven():
		if not _calling and _seat.sitter == null: # The passenger got up.
			collision_layer = 1
			_settle_in(false)
			set_physics_process(false)
		return
	drive(delta)
	# The driver's body rides along, so the game knows where they are.
	var who := driver.player
	who.global_position = global_transform * Vector3(0.42, 0.05, -0.2)
	who.velocity = Vector3.ZERO


## One step of driving.
func drive(delta: float) -> void:
	var stick := driver.stick()
	if pilot.is_valid():
		stick = pilot.call()
	if driver.stopping:
		stick = Vector2.ZERO
	_was = global_transform
	motion.step(delta, stick, driver.brakes())
	global_transform = motion.place()
	var went := Vector2(global_position.x - _was.origin.x, global_position.z - _was.origin.z).length()
	if went > 0.002:
		odometer += went
	if not _set_off and motion.speed > 2.0:
		_set_off = true
		MoonBase.enter(self, "rover")
	_leave_marks(delta)
	if motion.landed > 0.0:
		_come_down()
	if motion.struck > 0.8:
		_knock(motion.struck, 0.7)
	moved_on.emit(_was.origin, global_position)
	if motion.at_limit != _told_limit:
		_told_limit = motion.at_limit
		if _told_limit:
			Captions.say(self, "This is the edge of the mapped area.")
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		_see_sun()


func _leave_marks(delta: float) -> void:
	if _trail == null:
		return
	var axle := global_transform * Vector3(0, 0, MoonRoverMotion.WHEELS[2].z)
	_trail.roll(axle, global_basis.z, motion.touching[2] or motion.touching[3])
	for i: int in 4:
		var rim := absf(motion.whirl[i])
		if not motion.touching[i] or rim < 0.8:
			continue
		_owed += delta * (rim * 26.0 + motion.slip * 110.0) * minf(motion.load_on[i] * 2.0, 1.5)
		var foot := global_transform * (MoonRoverMotion.WHEELS[i] + Vector3(0, 0, -0.18 * signf(motion.whirl[i])))
		foot.y = MoonGround.height(foot)
		while _owed > 1.0:
			_owed -= 1.0
			var kick := randf()
			var way := motion.velocity * lerpf(0.55, 0.05, kick) - global_basis.z * motion.whirl[i] * 0.16 * kick + Vector3.UP * rim * (0.05 + 0.24 * kick * kick)
			way += global_basis.x * randfn(0.0, 0.12 + 0.03 * rim) + motion.velocity.slide(global_basis.z) * 0.4
			_trail.puff(foot, way, 0.10 + rim * 0.018, 1, 0.045 + 0.009 * rim)


func _come_down() -> void:
	var hard := motion.fell
	if hard > 0.7:
		_knock(hard, clampf(hard / 4.0, 0.0, 1.0))
		if _trail != null:
			for i: int in 4:
				var foot := global_transform * MoonRoverMotion.WHEELS[i]
				foot.y = MoonGround.height(foot)
				_trail.puff(foot, motion.velocity * 0.4 + Vector3.UP * hard * 0.25, 0.4 + hard * 0.25, 26, 0.09)
	if hard > 1.3 and _base != null:
		_base.tell(&"thump", {"at": global_position, "size": clampf(hard / 6.0, 0.15, 1.0)})
	if motion.landed < LEAP or motion.leapt < 3.0:
		return
	leaps += 1
	last_leap = motion.leapt
	if motion.landed > 1.3:
		MoonBase.enter(self, "leap")
	if last_leap > longest:
		longest = last_leap
	leapt.emit(last_leap)


func _knock(hard: float, loud: float) -> void:
	driver.jolt(clampf(hard / 6.0, 0.05, 1.0))
	_play("moon_rover_thud", lerpf(-16.0, -1.0, loud), randf_range(0.9, 1.1))
	if hard > 1.6:
		_play("moon_rover_creak", -14.0, randf_range(0.8, 1.2))
	_dog_going += Vector2(hard * 2.0, randf_range(-1.0, 1.0) * hard)


## In a helmet, what is heard comes up through the seat, so it isn't in the room.
func _play(id: String, volume_db: float, pitch := 1.0) -> void:
	var made := AudioStreamPlayer.new()
	made.stream = Sounds.stream(id)
	made.volume_db = volume_db
	made.pitch_scale = pitch
	made.finished.connect(made.queue_free)
	add_child(made)
	made.play()


func _make_speakers() -> void:
	if _motor == null:
		_motor = AudioStreamPlayer.new()
		_motor.stream = Sounds.stream("loop_moon_rover_motor")
		add_child(_motor)
		_rolling = AudioStreamPlayer.new()
		_rolling.stream = Sounds.stream("loop_moon_rover_roll")
		add_child(_rolling)
	for speaker: AudioStreamPlayer in [_motor, _rolling]:
		speaker.volume_db = -60.0
		speaker.play()


func _process(delta: float) -> void:
	_nod_dog(delta)
	if driven():
		visual.global_transform = _was.interpolate_with(global_transform, Engine.get_physics_interpolation_fraction())
		_pose(delta)
		driver.look(delta)
		_mix(delta)
	elif not occupied() and _dog_going.length() < 0.05 and _dog_lean.length() < 0.02:
		set_process(false)
	_show_panel(delta)


## Wheels, springs, stick and dish, as they are now.
func _pose(delta: float) -> void:
	for i: int in 4:
		var hub := _hubs[i]
		hub.position.y = MoonRoverMotion.RADIUS - MoonRoverMotion.SAG + motion.squeeze[i]
		hub.rotation.y = motion.angle_of(i)
		_spins[i].rotation.x = motion.rolled[i]
		# Both arms swing as far as the wheel is up or down.
		var side := signf(hub.position.x)
		var swing := atan2(hub.position.y - MoonRoverMotion.RADIUS, absf(hub.position.x) - HINGE.x - HUB_IN) * side
		_arms[i * 2].rotation.z = swing
		_arms[i * 2 + 1].rotation.z = swing
	var turned := visual.global_basis.transposed() * MoonBase.EARTH_AT.normalized() if visual.is_inside_tree() else Vector3.BACK
	_dish.basis = Basis.looking_at(turned, Vector3.UP, true) # It keeps the Earth in sight.
	var goal := Vector3(motion.pedal * 0.3, 0, -motion.steer * 0.8)
	_stick.rotation = _stick.rotation.lerp(goal, 1.0 - exp(-14.0 * delta))


func _nod_dog(delta: float) -> void:
	var small := minf(delta, 0.033)
	var felt := visual.global_basis.transposed() * (motion.push - Vector3.UP * MoonBase.GRAVITY) if driven() else Vector3.ZERO
	_dog_going += (Vector2(felt.y * 5.0 + felt.z * 2.5, felt.x * 3.0) - _dog_lean * 60.0 - _dog_going * 1.3) * small
	_dog_lean = (_dog_lean + _dog_going * small).limit_length(0.55)
	_dog.rotation = Vector3(_dog_lean.x, 0, _dog_lean.y)


func _mix(delta: float) -> void:
	var ease_in := 1.0 - exp(-9.0 * delta)
	var rim := 0.0
	for one: float in motion.whirl:
		rim += absf(one) / 4.0
	_motor.pitch_scale = clampf(0.45 + rim * 0.14, 0.45, 2.2)
	_motor.volume_linear = lerpf(_motor.volume_linear, clampf(0.03 + absf(motion.pedal) * 0.12 + rim * 0.012, 0.0, 0.3), ease_in)
	var down := float(motion.touching.count(true)) / 4.0
	_rolling.pitch_scale = clampf(0.6 + absf(motion.speed) * 0.07, 0.5, 1.5)
	_rolling.volume_linear = lerpf(_rolling.volume_linear, clampf(absf(motion.speed) * 0.045 + motion.slip * 0.15, 0.0, 0.5) * down, ease_in * 1.6)


# The panel -------------------------------------------------------------------------------


func toward() -> Vector3:
	if _course != null and _course.is_running():
		return _course.next_gate()
	return MoonGround.place(BEACONS[beacon][1])


func _show_panel(delta: float) -> void:
	_panel.follow(visual, motion.speed if driven() else 0.0, toward(), delta)
	var running := _course != null and _course.is_running()
	_panel.numbers("NEXT FLAGS" if running else String(BEACONS[beacon][0]), odometer, _course.clock_now() if _course != null else "-", last_leap)


func next_beacon() -> void:
	_play("moon_rover_switch", -14.0)
	_panel.turn_knob(1)
	beacon = (beacon + 1) % BEACONS.size()
	_show_panel(0.0)


func zoom_chart() -> void:
	_play("moon_rover_switch", -14.0, 1.1)
	_panel.turn_knob(2)
	_panel.near = not _panel.near


func toggle_lamps() -> void:
	_play("moon_rover_switch", -12.0, 0.9)
	lamps_on = not lamps_on
	_show_lamps()


func _show_lamps() -> void:
	if _beam == null and lamps_on:
		_beam = SpotLight3D.new()
		_beam.position = Vector3(0, 0.95, 1.72)
		_beam.rotation = Vector3(deg_to_rad(-5.0), PI, 0)
		_beam.light_color = Color("ffeccb")
		_beam.light_energy = 7.0
		_beam.spot_range = 48.0
		_beam.spot_angle = 46.0
		_beam.spot_angle_attenuation = 2.4
		_beam.spot_attenuation = 0.75
		_beam.light_bake_mode = Light3D.BAKE_DISABLED
		visual.add_child(_beam)
	if _beam != null:
		_beam.visible = lamps_on
	_lenses.emission_enabled = lamps_on
	_lenses.emission_energy_multiplier = 5.0
	_panel.light(lamps_on)


## The land's long shadows are painted on it, so she looks for them herself. In one, the sun
## leaves her alone: she goes to the layer it doesn't light.
func _see_sun() -> void:
	var from := visual.global_position + Vector3.UP * 0.9
	var flat := Vector2(MoonBase.SUN_AT.x, MoonBase.SUN_AT.z).length()
	var way := Vector3(MoonBase.SUN_AT.x, MoonBase.SUN_AT.y, MoonBase.SUN_AT.z) / flat
	var lit := true
	var s := 2.0
	while s < 170.0 and lit:
		var spot := from + way * s
		lit = MoonGround.height(spot) < spot.y
		s *= 1.09
	if lit == _in_sun:
		return
	_in_sun = lit
	_show_shine()
	for piece: GeometryInstance3D in _shown:
		piece.layers = City.OUTDOORS if lit else 1
	if not lit and not lamps_on and driven() and not _told_dark:
		_told_dark = true
		driver.player.hint_changed.emit("F  Lamps")


## What her metal mirrors is only as bright as the ground around her.
func _show_shine() -> void:
	var bright := (1.0 if _in_sun else 0.0) * (_base.daylight if _base != null else 1.0)
	if is_equal_approx(bright, _shine):
		return
	_shine = bright
	for coat: ShaderMaterial in _coats:
		coat.set_shader_parameter(&"sunlit", bright)


# Calling her back --------------------------------------------------------------------------


func is_home() -> bool:
	return global_position.distance_to(home.origin) < 5.0 and global_basis.y.y > 0.8


## She comes when nobody is watching.
func call_back() -> void:
	if occupied() or is_home():
		return
	_calling = true
	_called = 0.0
	set_physics_process(true)


func is_coming_back() -> bool:
	return _calling


func _come(delta: float) -> void:
	var before := _called
	_called += delta
	if _called < 2.5:
		return
	if _is_seen(home.origin, 1000.0) or _is_seen(global_position, 80.0):
		if before < 9.0 and _called >= 9.0:
			Captions.say(self, "The rover parks when its parking place is out of view.")
		return
	_calling = false
	_rest_at(home.origin, atan2(home.basis.z.x, home.basis.z.z))
	visual.transform = Transform3D.IDENTITY
	_pose(0.0)
	_see_sun()
	_show_panel(1.0)
	_play("moon_rover_thud", -10.0, 0.9)
	if _trail != null:
		_trail.roll(global_position, global_basis.z, false)
		_trail.puff(global_position, Vector3.UP * 0.6, 1.4, 80, 0.1)
	if _base != null:
		_base.tell(&"thump", {"at": global_position, "size": 0.2})


func _is_seen(at: Vector3, far: float) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var way := at + Vector3.UP - camera.global_position
	return way.length() < far and (way.length() < 3.0 or way.normalized().dot(-camera.global_basis.z) > 0.42)


# Memory ------------------------------------------------------------------------------------


## For pictures: drives by herself for some seconds at once from a gate, or from [x, z, yaw], and
## stays in that moment.
func stage(from: Variant, seconds: float, behind := false, lamps := false, yaw := 0.0, pitch := -0.1) -> void:
	if from is Array:
		pilot = func() -> Vector2: return Vector2(0, -1)
		_rest_at(MoonBase.middle + Vector3(from[0], 0, from[1]), float(from[2]))
	else:
		pilot = _course.guide.bind(self)
		_rest_at(_course.gate_at(int(from)), _course.gate_yaw(int(from)))
		_course.begin_at(int(from) + 1)
	lamps_on = lamps
	_show_lamps()
	for i: int in int(seconds * 60.0):
		drive(1.0 / 60.0)
		_trail._process(1.0 / 60.0)
	_was = global_transform
	for node: Node in [self, _trail, _course]:
		node.set_physics_process(false)
		node.set_process(false)
	visual.global_transform = global_transform
	_pose(1.0)
	_show_panel(1.0)
	driver.face(yaw, pitch, behind)


## And a short walk's boot prints, looked down on.
func show_prints(x: float, z: float) -> void:
	for i: int in 9:
		_trail.print_at(Vector2(x + i * 0.62, z + sin(i * 0.5) * 0.4), PI / 2.0, 1.0 if i % 2 == 0 else -1.0)
	var eye := MoonBase.middle + Vector3(x + 1.5, 0, z + 2.2)
	eye.y = MoonGround.height(eye) + 1.67
	driver.view.global_transform = Transform3D(Basis.looking_at(Vector3(0.1, -1.1, -1.6)), eye)


func capture() -> Variant:
	# The save reads where the player is right after this, and nobody may wake up in the seat.
	if driven():
		driver.player.global_position = way_out()
	var at := global_position - MoonBase.middle
	return {"at": [at.x, at.z], "yaw": atan2(global_basis.z.x, global_basis.z.z), "lamps": lamps_on, "beacon": beacon, "odometer": odometer,
			"leaps": leaps, "longest": longest, "last": last_leap, "near": _panel.near}


func restore(state: Variant) -> void:
	var at: Array = state.get("at", [])
	if at.size() == 2:
		_rest_at(MoonBase.middle + Vector3(at[0], 0, at[1]), float(state.get("yaw", 0.0)))
	lamps_on = bool(state.get("lamps", false))
	beacon = clampi(int(state.get("beacon", 0)), 0, BEACONS.size() - 1)
	odometer = float(state.get("odometer", odometer))
	leaps = int(state.get("leaps", 0))
	longest = float(state.get("longest", 0.0))
	last_leap = float(state.get("last", 0.0))
	_panel.near = bool(state.get("near", true))
	_show_lamps()
	_pose(0.0)
	_see_sun()
	_show_panel(1.0)
