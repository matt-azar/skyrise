extends Prop
## The large mirror. It draws the room only while somebody stands in it, and not
## whoever that is. From behind there is nothing here at all, so the gallery on
## the other side of the wall looks straight in.
##
## The origin is the middle of the glass, facing +Z.

const GLASS_LAYER := 1 << 19
const SHARP := 210.0 ## Dots for each meter from close by, and from across the room.
const SOFT := 120.0
const CLOSE := 3.6
const LINES: Array[String] = [
	"The room, exactly. You are not in it.",
	"The table is there. The chair is there. You are not.",
	"It shows the bed. You decide not to look for long.",
	"Everything in the room, and the slab, which is only a gap in it.",
]
## The frame's outline from the glass outward, as (distance, depth).
const OUTLINE: Array[Vector2] = [Vector2(0, -0.01), Vector2(0.004, 0.018), Vector2(0.018, 0.022), Vector2(0.03, 0.012), Vector2(0.05, 0.03),
	Vector2(0.09, 0.045), Vector2(0.12, 0.036), Vector2(0.13, 0.016), Vector2(0.15, 0.012), Vector2(0.155, -0.06)]

@export var wide := 3.46
@export var high := 2.06

var drawing := false

var _glass: MeshInstance3D
var _view: SubViewport
var _eye: Camera3D
var _seen: StandardMaterial3D
var _plain: Material
var _look: Interactable
var _dots := 0.0


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, high)
	_glass = part(quad, Vector3.ZERO)
	_glass.layers = GLASS_LAYER
	_plain = Blocks.material("#c8ccca r0.05 m1")
	_glass.material_override = _plain
	part(WhiteRoomMeshes.frame(quad.size, OUTLINE, "#c4a866 r0.38 m0.35"), Vector3.ZERO)
	_look = handle("Look in the mirror", Vector3(wide, high, 0.03), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		var room := WhiteRoom.of(self)
		Captions.say(self, LINES[room.age if room != null else 0]))
	var near := VisibleOnScreenNotifier3D.new()
	near.aabb = AABB(Vector3(-wide / 2.0, -high / 2.0, -0.05), Vector3(wide, high, 0.1))
	near.screen_entered.connect(func() -> void: set_process(true))
	near.screen_exited.connect(func() -> void:
		_stop()
		set_process(false))
	add_child(near)
	set_process(false)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := to_local(camera.global_position)
	_look.collision_layer = Interactable.LAYER if eye.z > 0.0 else 0
	if not _is_in_front(eye):
		_stop()
		return
	if _view == null:
		_make()
	var dots := SHARP if eye.length() < (CLOSE if _dots == SOFT else CLOSE + 0.6) else SOFT
	if dots != _dots:
		_dots = dots
		_view.size = Vector2i(Vector2(wide, high) * dots)
	if not drawing:
		drawing = true
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_glass.material_override = _seen
	# From behind the glass, through exactly its outline.
	_eye.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(eye.x, eye.y, -eye.z))
	_eye.set_frustum(high, Vector2(eye.x, -eye.y), eye.z, 40.0)
	# The stars darken the picture twice, once in the mirror and once here.
	var room := WhiteRoom.of(self)
	var dim := lerpf(1.0, WhiteRoom.DARK, smoothstep(0.0, 0.8, room.stars)) if room != null else 1.0
	_seen.albedo_color = Color(0.93, 0.95, 0.94) / dim


## The suite is the only place from which the glass can be seen.
func _is_in_front(eye: Vector3) -> bool:
	return eye.z > 0.06 and eye.z < 15.6 and absf(eye.x) < 7.0


func _stop() -> void:
	if drawing:
		drawing = false
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_glass.material_override = _plain


func _make() -> void:
	_view = SubViewport.new()
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_eye = Camera3D.new()
	_eye.cull_mask = 0xFFFFF & ~GLASS_LAYER
	_view.add_child(_eye)
	_eye.current = true
	_seen = StandardMaterial3D.new()
	_seen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_seen.albedo_texture = _view.get_texture()
	_seen.uv1_scale = Vector3(-1, 1, 1) # Left stays left.
	_seen.uv1_offset = Vector3(1, 0, 0)
