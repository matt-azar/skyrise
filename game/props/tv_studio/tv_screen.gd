class_name TvScreen
extends MeshInstance3D
## A picture tube showing one of TvNet's sources. The origin is the middle of the
## glass, facing +Z. Off-screen or far-off screens cost nothing.

const FAR := 26.0

@export var source: StringName = &"program":
	set(value):
		source = value
		_connect_picture()
@export var size := Vector2(0.48, 0.27)
@export var brightness := 1.15
@export var on := true:
	set(value):
		on = value
		_connect_picture()

var net: TvNet

var _glass: StandardMaterial3D
var _seen: VisibleOnScreenNotifier3D


static func make(new_source: StringName, new_size: Vector2) -> TvScreen:
	var screen := TvScreen.new()
	screen.source = new_source
	screen.size = new_size
	return screen


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = size
	_glass = StandardMaterial3D.new()
	_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	quad.material = _glass
	mesh = quad
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seen = VisibleOnScreenNotifier3D.new()
	_seen.aabb = AABB(Vector3(-size.x / 2.0, -size.y / 2.0, -0.01), Vector3(size.x, size.y, 0.02))
	add_child(_seen)
	net = TvNet.of(self)
	net.add_screen(self)
	net.program_changed.connect(_connect_picture)
	net.preview_changed.connect(_connect_picture)
	FloorManager.when_complete(_connect_picture)


func _exit_tree() -> void:
	if is_instance_valid(net):
		net.drop_screen(self)


## True while the player could see this picture.
func is_watched() -> bool:
	if not on or not is_visible_in_tree() or not _seen.is_on_screen():
		return false
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return false
	var away := eye.global_position - global_position
	return away.length() < FAR and away.dot(global_basis.z) > 0.0


func _connect_picture() -> void:
	if _glass == null or not is_instance_valid(net):
		return
	_glass.albedo_texture = net.texture(source) if on else null
	_glass.albedo_color = Color.WHITE * brightness if on else Color(0.015, 0.017, 0.02)
