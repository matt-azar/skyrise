class_name SecurityPicture
extends TextureRect
## What one camera sees, for interfaces: a wide still to turn and zoom inside,
## or the real view for cameras on this floor and in the elevator.

const WIDEST := 54.0 # Degrees from top to bottom.
const NARROWEST := 9.0
const REAL_RATE := 12.0 # Pictures a second from a real view.
const REAL_SIZE := Vector2i(800, 500)

## A node on the floor, to find the net and the building with.
var host: Node3D
var index := -1
var zoom := 44.0

var _turn := Vector2.ZERO
var _paint := ShaderMaterial.new()
var _eye: SubViewport
var _wait := 0.0


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	_paint.shader = load("res://game/props/security/view.gdshader") as Shader
	material = _paint


func show_camera(new_index: int) -> void:
	rest()
	index = new_index
	_turn = Vector2.ZERO
	zoom = 44.0
	var net := SecurityNet.of(host)
	var body := net.body_of(index) if net.is_live(index) else null
	_paint.set_shader_parameter(&"live", body != null)
	if body != null:
		_open_eye(body)
	else:
		texture = net.still(index)
	_frame()
	flicker()


## True if there is a picture at all.
func has_signal_now() -> bool:
	return texture != null


## Turns by degrees to the right and down.
func look(degrees: Vector2) -> void:
	_turn += degrees * zoom / WIDEST
	_frame()


## Above 1 looks closer.
func magnify(by: float) -> void:
	zoom = clampf(zoom / by, NARROWEST, WIDEST)
	_frame()


## Lets the real view go.
func rest() -> void:
	texture = null
	index = -1
	if _eye != null:
		_eye.queue_free()
		_eye = null


## A moment of bad signal, as when a picture is switched.
func flicker(strength := 0.8) -> void:
	_paint.set_shader_parameter(&"trouble", strength)
	if is_inside_tree():
		create_tween().tween_property(_paint, "shader_parameter/trouble", 0.0, 0.3)


## What is on the glass now, for a print.
func snapshot() -> Dictionary:
	return {"index": index, "turn": [_turn.x, _turn.y], "zoom": zoom}


func _frame() -> void:
	# Stay inside the still.
	var high := zoom / 2.0
	var wide := rad_to_deg(atan(tan(deg_to_rad(high)) * 1.6))
	var room := Vector2(rad_to_deg(atan(tan(deg_to_rad(Cctv.FIELD / 2.0)) * 1.6)) - wide, Cctv.FIELD / 2.0 - high)
	room *= 0.9
	_turn = _turn.clamp(-room, room)
	_paint.set_shader_parameter(&"turn", Vector2(deg_to_rad(_turn.x), deg_to_rad(_turn.y)))
	_paint.set_shader_parameter(&"tall", tan(deg_to_rad(high)))
	if _eye != null:
		_aim_eye()


func _open_eye(body: SecurityCamera) -> void:
	_eye = SubViewport.new()
	SecondView.like_the_screen(_eye)
	_eye.size = REAL_SIZE
	_eye.positional_shadow_atlas_size = 0
	_eye.render_target_update_mode = SubViewport.UPDATE_ONCE
	var lens := Camera3D.new()
	lens.name = "Lens"
	lens.near = 0.06
	lens.far = 900.0
	lens.cull_mask = 1 | City.OUTDOORS
	var world := host.get_world_3d()
	if world.environment != null:
		var air := world.environment.duplicate() as Environment
		air.ssao_enabled = false
		air.ssil_enabled = false
		air.ssr_enabled = false
		air.glow_enabled = false
		lens.environment = air
	_eye.add_child(lens)
	host.add_child(_eye)
	lens.make_current()
	_eye.set_meta(&"body", body)
	_aim_eye()
	texture = _eye.get_texture()


func _aim_eye() -> void:
	var body := _eye.get_meta(&"body") as SecurityCamera
	var lens := _eye.get_node(^"Lens") as Camera3D
	var from := body.lens()
	lens.fov = zoom
	lens.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-_turn.x)) * from.basis * Basis(Vector3.RIGHT, deg_to_rad(-_turn.y)), from.origin)


func _process(delta: float) -> void:
	if _eye == null:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0 / REAL_RATE
		_eye.render_target_update_mode = SubViewport.UPDATE_ONCE
