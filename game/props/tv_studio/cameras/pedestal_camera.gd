class_name PedestalCamera
extends Prop
## A studio camera on a rolling pedestal. The operator looks into its viewfinder,
## swings the head, zooms, focuses, and rolls or lifts the whole thing.

const TILT_HEIGHT := 1.03
const LENS := Vector3(0, 0.28, -0.79)
const TURN := deg_to_rad(80.0)
const DOWN := deg_to_rad(-32.0)
const UP := deg_to_rad(28.0)
const LONG := 7.0
const WIDE := 52.0
const TRUCK := 0.5
const LIFT := Vector2(-0.12, 0.3)
const HOLD := 5.0 # Seconds a shot must be held before the director likes it.

@export var source := "cam1"
@export var number := 1
## The framing it starts with, in degrees.
@export var home_pitch := 0.0
@export var home_fov := 24.0
@export var home_focus := 8.0
@export var shot := ""
@export var sees_city := true

## Where the operator is steering to. The camera follows, being heavy.
var yaw := 0.0
var pitch := 0.0
var zoom := 24.0
var truck := 0.0
var lift := 0.0
## Metres from the lens to what is sharp.
var focus := 6.0
var auto_focus := true

var _speeds := {"yaw": 0.0, "pitch": 0.0, "zoom": 0.0, "truck": 0.0, "lift": 0.0}
var _yaw := 0.0
var _pitch := 0.0
var _zoom := 24.0
var _truck := 0.0
var _lift := 0.0
var _focus := 6.0

var _home: Vector3
var _station: PropStation
var _column: Node3D
var _pan: Node3D
var _head: Node3D
var _mount: Node3D
var _camera: Camera3D
var _blur: CameraAttributesPractical
var _net: TvNet
var _tally: TvTally
var _finder: Node3D
var _live: Label3D
var _bar: Node3D
var _headset: DirectorHeadset
var _motor: AudioStreamPlayer3D
var _wheels: AudioStreamPlayer3D
var _awake := 0.0
var _still := 0.0
var _moved := false
var _look := 0


func _ready() -> void:
	remember()
	_home = position
	pitch = deg_to_rad(home_pitch)
	zoom = home_fov
	focus = home_focus
	_column = pivot(Vector3(0, TILT_HEIGHT, 0))
	TvParts.add(self, "tv_camera_lift", _column)
	_pan = pivot(Vector3.ZERO, _column)
	TvParts.add(self, "tv_camera_pan", _pan)
	_head = pivot(Vector3.ZERO, _pan)
	TvParts.add(self, "tv_camera_head", _head)
	_dress()
	_mount = pivot(LENS, _head)
	_mount.name = "Mount"
	_net = TvNet.of(self)
	_camera = _net.add_camera(StringName(source), "Camera %d" % number, _mount, home_fov, sees_city)
	_blur = CameraAttributesPractical.new()
	_blur.dof_blur_amount = 0.05
	_camera.attributes = _blur
	_build_finder()
	_station = station("Operate camera %d" % number,
			"[Mouse]  Pan and tilt     [W] [S]  Zoom     [A] [D]  Roll     [R] [F]  Raise, lower     [Wheel]  Focus     [Space]  Autofocus     [Esc]  Step back",
			Vector3(0.62, 0.55, 0.5), Vector3(0, 1.6, 0.42), Vector3(0, 1.68, 0.42), Vector3(0, 1.68, 0))
	_station.field_of_view = 50.0
	_station.view.queue_free()
	_station.view = Marker3D.new()
	_station.view.position = Vector3(0, 0.65, 0.193 + 0.20)
	_head.add_child(_station.view)
	_station.pressed.connect(_on_input)
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_headset = DirectorHeadset.make(self, number, Vector3(-0.205, 0.38, 0.12), _head)
	_motor = loop("loop_tv_zoom", Vector3(0, 0.3, 0), -26.0, 6.0, _head)
	_wheels = loop("loop_tv_roll", Vector3(0, 0.1, 0), -20.0, 8.0)
	_jump()


func capture() -> Variant:
	return {"yaw": yaw, "pitch": pitch, "zoom": zoom, "truck": truck, "lift": lift, "focus": focus, "auto": auto_focus}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	yaw = clampf(saved.get("yaw", 0.0), -TURN, TURN)
	pitch = clampf(saved.get("pitch", pitch), DOWN, UP)
	zoom = clampf(saved.get("zoom", home_fov), LONG, WIDE)
	truck = clampf(saved.get("truck", 0.0), -TRUCK, TRUCK)
	lift = clampf(saved.get("lift", 0.0), LIFT.x, LIFT.y)
	focus = clampf(saved.get("focus", focus), 0.8, 60.0)
	auto_focus = bool(saved.get("auto", true))
	_jump()


func in_use() -> bool:
	return _station.in_use()


## What the picture shows now, in degrees from top to bottom.
func field() -> float:
	return _zoom


func _dress() -> void:
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.004, 0.13, 0.13), 0.002, Vector3(0.1715 * side, 0.405, -0.13), "#d9cfb8 r0.75", _head)
		var plate := words(str(number), 0.12, Vector3(0.1745 * side, 0.405, -0.13), Color("#14213d"), "bold", _head)
		plate.rotation.y = side * PI / 2.0
		var name_plate := words("VESPER", 0.05, Vector3(0.1785 * side, 0.185, 0.06), Color("#d9cfb8"), "bold", _head)
		name_plate.rotation.y = side * PI / 2.0
	var front := words(str(number), 0.085, Vector3(0.0, 0.69, -0.0865), Color("#14213d"), "bold", _head)
	front.rotation.y = PI
	var card := words("%d\n%s" % [number, shot], 0.034, Vector3(0.1865, 0.665, 0.07), Color("#14213d"), "bold", _head)
	card.rotation.y = PI / 2.0
	rounded(Vector3(0.004, 0.11, 0.085), 0.001, Vector3(0.1845, 0.665, 0.07), "#d9cfb8 r0.75", _head)
	_tally = TvTally.make(self, StringName(source), 0.022, Vector3(0, 0.812, -0.02), _head)


func _build_finder() -> void:
	var screen := TvScreen.make(StringName(source), Vector2(0.284, 0.16))
	screen.position = Vector3(0, 0.65, 0.193)
	screen.brightness = 1.05
	_head.add_child(screen)
	# Marks on the glass.
	_finder = pivot(Vector3(0, 0.65, 0.1945), _head)
	_finder.visible = false
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = Color(0.95, 0.92, 0.82, 0.85)
	var lines := SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_TRIANGLES)
	lines.set_material(ink)
	var strokes: Array[Rect2] = []
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			strokes.append(Rect2(x * 0.117 - 0.008, y * 0.064 - 0.0003, 0.016, 0.0006).abs())
			strokes.append(Rect2(x * 0.125 - 0.0003, y * 0.057 - 0.0075, 0.0006, 0.015).abs())
	strokes.append(Rect2(-0.005, -0.0003, 0.010, 0.0006))
	strokes.append(Rect2(-0.0003, -0.005, 0.0006, 0.010))
	strokes.append(Rect2(-0.05, -0.0703, 0.1, 0.0004))
	for i: int in 6:
		strokes.append(Rect2(-0.05 + i * 0.02 - 0.0002, -0.0725, 0.0004, 0.0024))
	for stroke: Rect2 in strokes:
		var quad := QuadMesh.new()
		quad.size = stroke.size
		lines.append_from(Shapes.loose(quad), 0, Transform3D(Basis.IDENTITY, Vector3(stroke.get_center().x, stroke.get_center().y, 0)))
	part(lines.commit(), Vector3.ZERO, _finder)
	box(Vector3(0.128, 0.0085, 0.0001), Vector3(0, -0.0703, -0.0005), "#121316 a0.7", _finder).sorting_offset = -0.05
	_bar = pivot(Vector3(0, -0.0703, 0.0004), _finder)
	box(Vector3(0.002, 0.005, 0.0002), Vector3.ZERO, "#e07a2c g2", _bar)
	words("W", 0.0055, Vector3(-0.056, -0.0703, 0), Color("#d9cfb8"), "bold", _finder)
	words("T", 0.0055, Vector3(0.056, -0.0703, 0), Color("#d9cfb8"), "bold", _finder)
	words(str(number), 0.013, Vector3(-0.112, 0.053, 0), Color("#d9cfb8"), "bold", _finder)
	_live = words("ON AIR", 0.008, Vector3(0.106, 0.0545, 0), Color("#ff5a3c"), "bold", _finder)


func _on_began() -> void:
	_net.hot = StringName(source)
	_finder.visible = true
	_moved = false
	_still = 0.0
	_headset.attend(true)


func _on_finished() -> void:
	if _net.hot == StringName(source):
		_net.hot = &""
	_finder.visible = false
	_headset.attend(false)


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		steer(-motion.x, -motion.y)
	elif event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
			auto_focus = false
			focus = clampf(focus * (1.09 if button == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.09), 0.8, 60.0)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		auto_focus = true
		sound("click", LENS, -20.0, 1.4)


## Pushes the pan bars by some radians. A long lens needs a lighter hand.
func steer(across: float, up: float) -> void:
	var touch := clampf(_zoom / 40.0, 0.12, 1.1)
	yaw = clampf(yaw + across * touch, -TURN, TURN)
	pitch = clampf(pitch + up * touch, DOWN, UP)
	_moved = true
	_still = 0.0
	_awake = 3.0


func _process(delta: float) -> void:
	if _station.in_use():
		_operate(delta)
	elif _awake <= 0.0:
		return
	_awake -= delta
	delta = minf(delta, 0.1)
	_yaw = _step("yaw", _yaw, yaw, 34.0, delta)
	_pitch = _step("pitch", _pitch, pitch, 34.0, delta)
	_zoom = clampf(_step("zoom", _zoom, zoom, 40.0, delta), LONG * 0.95, WIDE * 1.02)
	_truck = _step("truck", _truck, truck, 9.0, delta)
	_lift = _step("lift", _lift, lift, 12.0, delta)
	_focus = lerpf(_focus, focus, 1.0 - exp(-5.0 * delta))
	_pose()
	_hum(_motor, absf(_speeds.zoom) / 12.0, -24.0)
	_hum(_wheels, (absf(_speeds.truck) + absf(_speeds.lift)) / 0.4, -14.0)


func _step(what: String, value: float, goal: float, stiffness: float, delta: float) -> float:
	var next := TvParts.glide(value, _speeds[what], goal, stiffness, delta)
	_speeds[what] = next.y
	return next.x


func _operate(delta: float) -> void:
	_awake = 3.0
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		_still = 0.0
	zoom = clampf(zoom * exp(stick.y * 0.75 * delta), LONG, WIDE)
	truck = clampf(truck + stick.x * 0.42 * delta, -TRUCK, TRUCK)
	var raise := float(Input.is_physical_key_pressed(KEY_R)) - float(Input.is_physical_key_pressed(KEY_F))
	lift = clampf(lift + raise * 0.22 * delta, LIFT.x, LIFT.y)
	var push := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	if push != Vector2.ZERO:
		steer(push.x * 1.4 * delta, push.y * 1.4 * delta)
	if auto_focus:
		_look -= 1
		if _look <= 0:
			_look = 8
			focus = _distance()
	_still += delta
	if _moved and _still > HOLD:
		_moved = false
		_headset.praise()


## How far away the nearest thing around the middle of the picture is.
func _distance() -> float:
	var from := _mount.global_position
	var nearest := 60.0
	for spot: Vector2 in [Vector2.ZERO, Vector2(0, -0.22), Vector2(-0.24, -0.08), Vector2(0.24, -0.08)]:
		var way := _mount.global_basis * Vector3(spot.x, spot.y, -0.5 / tan(deg_to_rad(_zoom) / 2.0)).normalized()
		# It starts past the prompter, which stands right in front of the lens.
		var query := PhysicsRayQueryParameters3D.create(from + way * 1.5, from + way * 60.0, 1, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			nearest = minf(nearest, from.distance_to(hit.position))
	return nearest


func _hum(speaker: AudioStreamPlayer3D, amount: float, loudest: float) -> void:
	if amount < 0.03:
		if speaker.playing:
			speaker.stop()
		return
	if not speaker.playing:
		speaker.play()
	speaker.volume_db = loudest + linear_to_db(clampf(amount, 0.05, 1.0))
	speaker.pitch_scale = 0.85 + 0.3 * clampf(amount, 0.0, 1.0)


func _jump() -> void:
	_yaw = yaw
	_pitch = pitch
	_zoom = zoom
	_truck = truck
	_lift = lift
	_focus = focus
	_pose()


func _pose() -> void:
	position = _home + basis.x * _truck
	_column.position.y = TILT_HEIGHT + _lift
	_pan.rotation.y = _yaw
	_head.rotation.x = _pitch
	if not is_instance_valid(_camera): # The network went first.
		return
	_camera.fov = _zoom
	# On autofocus the whole picture is sharp. By hand, a long lens throws the
	# rest out.
	var long := _zoom < 34.0 and not auto_focus
	_blur.dof_blur_far_enabled = long and _focus < 40.0
	_blur.dof_blur_near_enabled = long and _focus > 1.5
	var depth := _focus * _focus * _zoom * 0.0016
	_blur.dof_blur_far_distance = _focus + 0.4 + depth
	_blur.dof_blur_far_transition = 2.0 + depth * 4.0
	_blur.dof_blur_near_distance = maxf(_focus - 0.4 - depth, 0.1)
	_blur.dof_blur_near_transition = 1.0 + depth
	_bar.position.x = lerpf(-0.05, 0.05, inverse_lerp(log(WIDE), log(LONG), log(clampf(_zoom, LONG, WIDE))))
	_live.visible = _tally.lit
