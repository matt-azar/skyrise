extends Prop
## A.V.'s big refractor. It looks out over the real city, from 20 degrees down
## to 1, and finds the things in PenthouseSights. Finds go in the logbook.

const WIDE := 20.0
const CLOSE := 1.0
## Where the eye is: just outside the glass, so no window frame is in the way.
const EYE := Vector3(0, 2.0, -2.95)
const TURN_LIMIT := 76.0
const DOWN := -72.0
const UP := 30.0
const HOLD := 0.9 # Seconds a thing must sit in the middle to count.

## Degrees: compass bearing (east is positive) and height above the horizon.
var aim := Vector2(-12, -14)
var field := WIDE

var _goal := aim
var _field_goal := WIDE
var _soft := 0.0
var _held := 0.0
var _holding := ""
var _tally := 0
var _time := 0.0
var _mount: Node3D
var _tube: Node3D
var _wheel: Node3D
var _station: PropStation
var _eyepiece: PenthouseEyepiece
var _sights: PenthouseSights
var _gears: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_build()
	_station = station("Look through the telescope", "[Mouse] [WASD]  Aim   [Wheel]  Power   [Space]  Count a lit window   [Esc]  Step back",
			Vector3(0.7, 0.9, 1.0), Vector3(0, 1.5, 1.4), EYE, EYE + Vector3.FORWARD)
	_station.field_of_view = WIDE
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_on_pressed)
	_gears = loop("loop_penthouse_gears", Vector3(0, 1.2, 0), -60.0, 8.0)
	_pose_tube(true)
	set_process(false)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return [aim.x, aim.y]


func restore(state: Variant) -> void:
	aim = Vector2(state[0], state[1])
	_goal = aim
	_pose_tube(true)


func _build() -> void:
	_mount = pivot(Vector3(0, 1.62, 0))
	_mount.scale = Vector3.ONE * 1.22
	cylinder(0.15, 0.1, Vector3(0, 0.0, 0), "pent_brass", _mount)
	for side: float in [-1.0, 1.0]: # The fork that holds the tube.
		var arm := part(Shapes.prism(PackedVector2Array([Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0.09, 0.2), Vector2(0.055, 0.42), Vector2(0.0, 0.47), Vector2(-0.055, 0.42), Vector2(-0.09, 0.2)]), 0.035,
				Blocks.material("pent_brass")), Vector3(side * 0.2, 0.02, 0), _mount)
		arm.rotation.y = PI / 2.0
	rounded(Vector3(0.46, 0.06, 0.26), 0.02, Vector3(0, 0.05, 0), "pent_brass", _mount)
	_tube = pivot(Vector3(0, 0.38, 0), _mount)
	var axle := cylinder(0.045, 0.52, Vector3.ZERO, "pent_brass", _tube)
	axle.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var circle := cylinder(0.1 if side > 0.0 else 0.07, 0.012, Vector3(side * 0.255, 0, 0), "pent_brass", _tube)
		circle.rotation.z = PI / 2.0
	# Turned parts, from the eye end to the far glass, along -Z.
	_turned([Vector2(0.0, -1.0), Vector2(0.075, -1.0), Vector2(0.08, -0.98), Vector2(0.08, -0.93), Vector2(0.1, -0.9), Vector2(0.105, -0.86), Vector2(0.105, -0.8), Vector2(0.116, -0.79), Vector2(0.116, -0.76), Vector2(0.105, -0.75)], "pent_brass")
	_turned([Vector2(0.105, -0.76), Vector2(0.108, 1.3)], "pent_walnut")
	for y: float in [-0.45, -0.16, 0.16, 0.6, 1.0]:
		_turned([Vector2(0.1, y - 0.02), Vector2(0.114, y - 0.018), Vector2(0.117, y - 0.006), Vector2(0.117, y + 0.006), Vector2(0.114, y + 0.018), Vector2(0.1, y + 0.02)], "pent_brass")
	_turned([Vector2(0.108, 1.27), Vector2(0.125, 1.28), Vector2(0.13, 1.32), Vector2(0.13, 1.36), Vector2(0.148, 1.4), Vector2(0.152, 1.42), Vector2(0.152, 1.62), Vector2(0.16, 1.63), Vector2(0.16, 1.66), Vector2(0.15, 1.67), Vector2(0.142, 1.66), Vector2(0.14, 1.56)], "pent_brass")
	_turned([Vector2(0.14, 1.56), Vector2(0.09, 1.585), Vector2(0.0, 1.595)], "#1a2c3a r0.03 m0.3")
	# The eye end: a drawtube, a turned eyepiece and the focus wheel.
	_turned([Vector2(0.038, -1.22), Vector2(0.038, -0.99)], "pent_brass")
	_turned([Vector2(0.0, -1.29), Vector2(0.02, -1.29), Vector2(0.034, -1.305), Vector2(0.044, -1.295), Vector2(0.044, -1.24), Vector2(0.05, -1.23), Vector2(0.05, -1.19), Vector2(0.038, -1.18)], "#17130f r0.35")
	_wheel = pivot(Vector3(0.14, 0, 0.88), _tube)
	for side: float in [1.0]:
		var rim := TorusMesh.new()
		rim.inner_radius = 0.042
		rim.outer_radius = 0.056
		rim.material = Blocks.material("pent_brass")
		part(rim, Vector3(side * 0.03, 0, 0), _wheel).rotation.z = PI / 2.0
		for spoke: int in 3:
			var bar := box(Vector3(0.01, 0.1, 0.01), Vector3(side * 0.03, 0, 0), "pent_brass", _wheel)
			bar.rotation.x = spoke * PI / 3.0
	var stem := cylinder(0.01, 0.12, Vector3(-0.02, 0, 0), "pent_brass", _wheel)
	stem.rotation.z = PI / 2.0
	# The finder, a small telescope on the back of the big one.
	for piece: Array in [[0.026, 0.62, 0.35], [0.034, 0.08, 0.02], [0.031, 0.05, 0.67]]:
		var finder := cylinder(piece[0], piece[1], Vector3(-0.09, 0.15, piece[2]), "pent_brass", _tube)
		finder.rotation.x = PI / 2.0
	for z: float in [0.16, 0.54]:
		box(Vector3(0.016, 0.06, 0.02), Vector3(-0.08, 0.11, z), "pent_brass", _tube)
	# Weights that balance the far glass.
	for z: float in [0.62, 0.7]:
		var weight := cylinder(0.05, 0.06, Vector3(0, -0.15, z), "#2a2724 r0.4 m0.6", _tube)
		weight.rotation.x = PI / 2.0
	var plate := words("A. VOSS  1931", 0.022, Vector3(0.1185, 0.0, 0.32), Color("2a1a08"), "deco", _tube)
	plate.rotation.y = PI / 2.0


## A turned part along the tube. Outline points are [radius, how far ahead].
func _turned(outline: Array[Vector2], material: String) -> void:
	part(Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), 36), Vector3.ZERO, _tube).rotation.x = -PI / 2.0


func _pose_tube(instant := false) -> void:
	# In the room it never swings into the window frame or the floor.
	var turn := -deg_to_rad(clampf(aim.x, -40.0, 40.0))
	var tilt := deg_to_rad(clampf(aim.y + 30.0, 10.0, 34.0)) # Tipped up, so the eye end stays at eye height.
	_mount.rotation.y = turn
	_tube.rotation.x = tilt
	if not instant:
		_wheel.rotation.x = log(field) * 9.0


func _begin() -> void:
	_eyepiece = PenthouseEyepiece.new()
	add_child(_eyepiece)
	_sights = PenthouseSights.new()
	add_child(_sights)
	_soft = 1.0
	_held = 0.0
	_field_goal = WIDE
	field = WIDE
	_goal = aim
	_gears.play()
	set_process(true)
	_place_eye()


func _finish() -> void:
	set_process(false)
	_gears.stop()
	if _eyepiece != null:
		_eyepiece.open = false
		_eyepiece = null
	if _sights != null:
		_sights.queue_free()
		_sights = null
	_station.field_of_view = 0.0 # So the way back is in the player's own view.
	Facts.put("penthouse.telescope_nights", int(Facts.value("penthouse.telescope_nights", 0)) + 1)
	_pose_tube()


func eye() -> Vector3:
	return to_global(EYE)


## The way the telescope points, in the world.
func toward() -> Vector3:
	return PenthouseSky.way(aim.x, aim.y)


## Turns to a point at once, for tests and pictures.
func point_at(place: Vector3, new_field := 0.0) -> void:
	var way := (place - eye()).normalized()
	_goal = Vector2(rad_to_deg(atan2(way.x, -way.z)), rad_to_deg(asin(way.y)))
	aim = _goal
	if new_field > 0.0:
		_field_goal = new_field
		field = new_field
		_soft = 0.0
	_place_eye()


func _place_eye() -> void:
	# At high power the city trembles a little, as it does.
	var shake := Vector2(sin(_time * 1.9) + sin(_time * 3.1) * 0.5, sin(_time * 2.3) + sin(_time * 4.3) * 0.4) * 0.0035 * field
	var way := PenthouseSky.way(aim.x + shake.x, aim.y + shake.y)
	_station.field_of_view = field
	_station.aim(Transform3D(Basis.looking_at(way), eye()))


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var moved := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_goal += Vector2(rad_to_deg(moved.x), -rad_to_deg(moved.y)) * field / 60.0
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				zoom(0.84)
			MOUSE_BUTTON_WHEEL_DOWN:
				zoom(1.0 / 0.84)
	elif event.is_action_pressed(&"fire") and _soft < 0.5:
		_tally += 1
		sound("penthouse_tally", EYE + Vector3(0, -0.3, 0), -10.0, randf_range(0.97, 1.03))
		Facts.put(PenthouseModelKit.TALLY, _tally)


func zoom(by: float) -> void:
	_field_goal = clampf(_field_goal * by, CLOSE, WIDE)


func _process(delta: float) -> void:
	_time += delta
	var stick := _station.stick()
	_goal += Vector2(stick.x, -stick.y) * field * 0.55 * delta
	var pad := Input.get_axis(&"look_down", &"look_up") # Power, on a gamepad.
	if absf(pad) > 0.1:
		zoom(1.0 - pad * delta * 1.5)
	_goal = Vector2(clampf(_goal.x, -TURN_LIMIT, TURN_LIMIT), clampf(_goal.y, DOWN, UP))
	var before := aim
	aim = aim.lerp(_goal, 1.0 - exp(-4.5 * delta)) # A heavy tube follows slowly.
	var field_before := field
	field = lerpf(field, _field_goal, 1.0 - exp(-5.0 * delta))
	# Changing the power throws the focus off. It settles by itself.
	var change := absf(log(field / field_before)) / maxf(delta, 0.001)
	_soft = clampf(maxf(_soft - _soft * 2.2 * delta - 0.05 * delta, minf(change * 0.5, 0.9)), 0.0, 1.0)
	var speed := before.distance_to(aim) / maxf(delta, 0.001) / field
	_gears.volume_db = linear_to_db(clampf(speed * 0.35 + change * 0.2, 0.0001, 0.35))
	_gears.pitch_scale = clampf(0.8 + speed * 0.25, 0.8, 1.3)
	_pose_tube()
	_place_eye()
	_eyepiece.blur = _soft
	_look_for_sights(delta)
	_engrave()


func _look_for_sights(delta: float) -> void:
	var way := toward()
	var best := ""
	for sight: Dictionary in PenthouseSights.LIST:
		var off := rad_to_deg(way.angle_to(_sights.place_of(sight.id) - eye()))
		if sight.id == "window": # It counts once it has gone dark.
			if _sights.watch_window(off, field, delta) and off < field * 0.5:
				found("window")
		elif off < field * 0.28 and field <= float(sight.power) and _soft < 0.2:
			best = sight.id
	_held = _held + delta if best == _holding and not best.is_empty() else 0.0
	_holding = best
	if _held > HOLD:
		found(best)


## Notes a discovery. Each one is only news once.
func found(id: String) -> void:
	var list := PenthouseModelKit.seen().duplicate()
	if id in list:
		return
	list.append(id)
	Facts.put(PenthouseModelKit.SEEN, list)
	sound("penthouse_pencil", EYE + Vector3(0.4, -0.4, 0.2), -8.0)
	Captions.say(self, String(PenthouseSights.find(id).said), 4.5)
	fact("telescope:" + id)


func _engrave() -> void:
	var points: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var bearing := fposmod(aim.x, 360.0)
	_eyepiece.left.text = "%s  %d°\n%d° %s" % [points[int(roundf(bearing / 45.0)) % 8], int(bearing), int(absf(aim.y)), "up" if aim.y > 0.0 else "down"]
	_eyepiece.right.text = "× %d\n\nSeen  %d of %d" % [roundi(60.0 / field), PenthouseModelKit.seen().size(), PenthouseSights.LIST.size()] \
			+ ("" if _tally == 0 else "\nCounted  %d" % _tally)
