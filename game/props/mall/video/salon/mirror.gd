extends "res://game/props/mall/video/shop.gd"
## One of the salon's three mirrors. Only one of them is ever a real one: the
## one in front of the chair that somebody sits in, or else the one nearest to
## whoever stands before them. The others are plain silver. One camera is behind
## the glass, looking out through it. It shows everything but whoever is looking.

const PIXELS := Vector2i(352, 448)
const EVERY := 0.05
const GROUP := &"mall_salon_mirrors"
const NEAR := 3.6
const LEAVES := 0.6 # Farther than that before it stops, so that it doesn't come and go.

@export var size := Vector2(1.02, 1.3)

var _glass: MeshInstance3D
var _dull: StandardMaterial3D
var _live: StandardMaterial3D
var _chair: Node
var _view: SubViewport
var _camera: Camera3D
var _next := 0.0
var _look := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_dull = StandardMaterial3D.new()
	_dull.albedo_color = Color("c8ccd0")
	_dull.metallic = 1.0
	_dull.roughness = 0.04
	_glass = part(_flat(_dull), Vector3(0, 0, 0.02))
	boxes([[Vector3(size.x + 0.08, size.y + 0.08, 0.02), Vector3(0, 0, 0.008), "#f4ecd8 r0.3"]])


func _flat(material: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	return quad


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		if _chair == null or not is_instance_valid(_chair):
			_chair = _nearest_chair()
	var on := _is_wanted()
	if on != (_view != null):
		_switch(on)
	if not on or not SecondView.is_in_view(get_viewport().get_camera_3d(), self, size):
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	var eye := _eye()
	var away := maxf(eye.z - 0.02, 0.06)
	_camera.global_transform = global_transform * Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(eye.x, eye.y, 0.02 - away))
	# A camera looks along its own -Z, so its right is this mirror's left.
	_camera.set_frustum(size.y, Vector2(eye.x, -eye.y), away, 30.0)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _eye() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return to_local(camera.global_position) if camera != null else Vector3(0, 0, 99)


func _is_taken() -> bool:
	return is_instance_valid(_chair) and _chair.call(&"sitter") != null


## The nearest one wins, and somebody in a chair always gets theirs.
func _is_wanted() -> bool:
	if _is_taken():
		return true
	var eye := _eye()
	if eye.z < 0.1 or eye.length() > (NEAR + LEAVES if _view != null else NEAR):
		return false
	for other: Node3D in get_tree().get_nodes_in_group(GROUP):
		if other != self and (other.call(&"_is_taken") or (other.call(&"_eye") as Vector3).length() < eye.length()):
			return false
	return true


func _nearest_chair() -> Node:
	var best: Node = null
	var least := 2.6
	for sibling: Node in get_parent().get_children():
		if sibling is Prop and sibling.has_method(&"sitter"):
			var far := (sibling as Node3D).global_position.distance_to(Vector3(global_position.x, (sibling as Node3D).global_position.y, global_position.z))
			if far < least:
				least = far
				best = sibling
	return best


func _switch(on: bool) -> void:
	if not on:
		_view.queue_free()
		_view = null
		(_glass.mesh as QuadMesh).material = _dull
		return
	_view = SubViewport.new()
	SecondView.mirror(_view)
	_view.size = PIXELS
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_camera = Camera3D.new()
	_view.add_child(_camera)
	_live = StandardMaterial3D.new()
	_live.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_live.albedo_color = Color(0.93, 0.97, 0.96)
	_live.albedo_texture = _view.get_texture()
	_live.uv1_scale = Vector3(-1, 1, 1) # Left is left in a mirror.
	_live.uv1_offset = Vector3(1, 0, 0)
	(_glass.mesh as QuadMesh).material = _live
	_next = 0.0
