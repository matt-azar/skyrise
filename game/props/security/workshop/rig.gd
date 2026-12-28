class_name SecurityTestRig
extends Prop
## A camera on a jointed arm, aimed from the desk beside it. The monitor draws
## what it really sees, a few times a second and only while somebody is there.

const RATE := 12.0
const PIXELS := Vector2i(640, 400)
const POLE := Vector3(-0.95, 1.5, 0.0)
const GLASS := Vector3(0.3, 1.165, 0.092)
const ZOOMS: Array[float] = [58.0, 32.0, 14.0]
const SPEED := 42.0

## Degrees: the arm's swing and lift, then the head's turn and tilt.
var swing := 20.0
var lift := 12.0
var turn := 0.0
var tilt := 8.0
var zoom := 0
var moves_arm := false

var _station: PropStation
var _shoulder: Node3D
var _elbow: Node3D
var _neck: Node3D
var _head: Node3D
var _lens: Marker3D
var _eye: SubViewport
var _screen: MeshInstance3D
var _live := StandardMaterial3D.new()
var _wait := 0.0


func _ready() -> void:
	remember()
	_shoulder = pivot(POLE)
	cylinder(0.055, 0.09, Vector3.ZERO, "security_iron", _shoulder)
	_elbow = pivot(Vector3(0, 0.02, 0), _shoulder)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.028, 0, 0.0), Vector3(side * 0.028, 0, 0.72)], 0.009, "#c8a24a r0.35 m0.7", _elbow)
	tube([Vector3(0, 0.05, 0.02), Vector3(0, 0.03, 0.36), Vector3(0, 0.05, 0.7)], 0.006, "#1a1c1b r0.6", _elbow)
	box(Vector3(0.09, 0.05, 0.08), Vector3(0, 0, -0.09), "#4a504d r0.5 m0.4", _elbow)
	_neck = pivot(Vector3(0, 0, 0.72), _elbow)
	cylinder(0.034, 0.07, Vector3.ZERO, "security_iron", _neck)
	_head = pivot(Vector3(0, 0.1, 0), _neck)
	rounded(Vector3(0.11, 0.11, 0.24), 0.012, Vector3(0, 0, -0.02), "#8f9c92 r0.45", _head)
	cylinder(0.034, 0.07, Vector3(0, 0, 0.13), "#15191a r0.35", _head).rotation.x = PI / 2.0
	cylinder(0.026, 0.004, Vector3(0, 0, 0.166), "#203a4c r0.06 m0.5", _head).rotation.x = PI / 2.0
	ball(0.007, Vector3(0.035, 0.035, 0.102), "#ff3a20 r0.3 g1.5", _head)
	_lens = Marker3D.new()
	_lens.position = Vector3(0, 0, 0.18)
	_lens.rotation.y = PI
	_head.add_child(_lens)
	_live.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_live.albedo_color = Color("0b1210")
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.3125)
	quad.material = _live
	_screen = part(quad, GLASS)
	_station = station("Aim the test camera", "", Vector3(0.7, 0.6, 0.5), Vector3(0.3, 1.12, 0.0), GLASS + Vector3(0, 0.03, 0.74), GLASS)
	_station.field_of_view = 40.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_open_eye)
	_station.finished.connect(_shut_eye)
	set_process(false)
	_pose()


func _pose() -> void:
	_shoulder.rotation.y = deg_to_rad(swing)
	_elbow.rotation.x = deg_to_rad(-lift)
	_neck.rotation.x = deg_to_rad(lift) # The head stays level.
	_head.rotation = Vector3(deg_to_rad(tilt), deg_to_rad(turn), 0)


func _open_eye() -> void:
	_eye = SubViewport.new()
	SecondView.like_the_screen(_eye)
	_eye.size = PIXELS
	_eye.positional_shadow_atlas_size = 0
	_eye.render_target_update_mode = SubViewport.UPDATE_ONCE
	var glass := Camera3D.new()
	glass.name = "Glass"
	glass.near = 0.04
	glass.far = 400.0
	glass.cull_mask = 1
	var world := get_world_3d()
	if world.environment != null:
		var air := world.environment.duplicate() as Environment
		air.ssao_enabled = false
		air.ssil_enabled = false
		air.ssr_enabled = false
		air.glow_enabled = false
		glass.environment = air
	_eye.add_child(glass)
	add_child(_eye)
	glass.make_current()
	_live.albedo_color = Color.WHITE
	_live.albedo_texture = _eye.get_texture()
	_wait = 0.0
	sound("security_workshop_click", GLASS, -6.0)
	_say_keys()
	set_process(true)
	_follow()


func _shut_eye() -> void:
	set_process(false)
	_live.albedo_texture = null
	_live.albedo_color = Color("0b1210")
	if _eye != null:
		_eye.queue_free()
		_eye = null


func _follow() -> void:
	var glass := _eye.get_node(^"Glass") as Camera3D
	glass.fov = ZOOMS[zoom]
	glass.global_transform = _lens.global_transform


func _say_keys() -> void:
	_station.say_hint("[A] [D] [W] [S]  %s      [Space]  %s      [Q]  Lens: %s" % [
			"Move the arm" if moves_arm else "Aim", "Aim instead" if moves_arm else "Move the arm instead", ["wide", "middle", "long"][zoom]])


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		moves_arm = not moves_arm
		sound("security_workshop_click", GLASS, -8.0)
		_say_keys()
	elif event.is_action_pressed(&"extra"):
		zoom = (zoom + 1) % ZOOMS.size()
		sound("security_workshop_latch", to_local(_head.global_position), -10.0, 1.4)
		_say_keys()


## Moves by degrees.
func move(by: Vector2) -> void:
	if moves_arm:
		swing = clampf(swing - by.x, -80.0, 80.0)
		lift = clampf(lift - by.y, -14.0, 48.0)
	else:
		turn = clampf(turn - by.x * ZOOMS[zoom] / ZOOMS[0], -170.0, 170.0)
		tilt = clampf(tilt + by.y * ZOOMS[zoom] / ZOOMS[0], -60.0, 75.0)
	_pose()


func _process(delta: float) -> void:
	var way := _station.stick()
	if way != Vector2.ZERO:
		move(way * SPEED * delta)
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0 / RATE
		_follow()
		_eye.render_target_update_mode = SubViewport.UPDATE_ONCE


func capture() -> Dictionary:
	return {"swing": swing, "lift": lift, "turn": turn, "tilt": tilt, "zoom": zoom}


func restore(state: Dictionary) -> void:
	swing = float(state.get("swing", swing))
	lift = float(state.get("lift", lift))
	turn = float(state.get("turn", turn))
	tilt = float(state.get("tilt", tilt))
	zoom = clampi(int(state.get("zoom", 0)), 0, ZOOMS.size() - 1)
	_pose()
