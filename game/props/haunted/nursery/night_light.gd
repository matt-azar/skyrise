class_name HauntedNightLight
extends HauntedNursery
## A turning tin night light. There are six shapes cut in the tin and seven
## going round the walls. In floor data, `box_from` and `box_to` are the room's
## walls, in plan coordinates, so that the shapes can slide along them.

const SHAPES := 7
const HIGH := 1.75

@export var box_from := Vector3(-19.84, 0, 5.09)
@export var box_to := Vector3(-12.09, 3.2, 14.84)

var lit := true

var _drum: Node3D
var _flame: HauntedFlame
var _shadows: Array[MeshInstance3D] = []
var _handle: Interactable
var _turn := 0.0


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.08, 0.012), Vector2(0.06, 0.02), Vector2(0.03, 0.03), Vector2(0, 0.03)], Vector3.ZERO, "haunted_brass")
	_drum = pivot(Vector3(0, 0.035, 0))
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.066, 0), Vector2(0.068, 0), Vector2(0.068, 0.15), Vector2(0.03, 0.19), Vector2(0.03, 0.2), Vector2(0.066, 0.15)]), Blocks.material("#5a4a34 r0.4 m0.7"), 24), Vector3.ZERO, _drum)
	for i: int in 6:
		var hole := pivot(Vector3.ZERO, _drum)
		hole.rotation.y = TAU * i / 6.0
		var quad := QuadMesh.new()
		quad.size = Vector2(0.056, 0.09)
		quad.material = _hole(i)
		part(quad, Vector3(0, 0.075, 0.0692), hole)
	_flame = HauntedFlame.add_to(self, Vector3(0, 0.06, 0), 1.4, 0.7, 4.5)
	var sheet := load("res://game/props/haunted/nursery/shadow.gdshader") as Shader
	for i: int in SHAPES:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var shade := ShaderMaterial.new()
		shade.shader = sheet
		shade.set_shader_parameter(&"sheet", load(PICTURES + "shadows.png"))
		shade.set_shader_parameter(&"which", float(i))
		quad.material = shade
		var shadow := part(quad, Vector3.ZERO)
		shadow.top_level = true
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shadow.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		_shadows.append(shadow)
	_handle = handle("", Vector3(0.2, 0.28, 0.2), Vector3(0, 0.13, 0), func(_by: Player) -> void:
		set_lit(not lit)
		sound("hotel_match" if lit else "hotel_snuff", Vector3(0, 0.1, 0), -14.0))
	set_lit(true)


func more() -> Variant:
	return lit


func restore_more(saved: Variant) -> void:
	set_lit(bool(saved))


func set_lit(now: bool) -> void:
	lit = now
	_flame.lit = now
	_handle.prompt = "Put out the night light" if now else "Light the night light"
	for shadow: MeshInstance3D in _shadows:
		shadow.visible = now
	set_process(now)


func _process(delta: float) -> void:
	_turn += delta * 0.16
	_drum.rotation.y = _turn
	if away() > 16.0:
		return
	var from := (get_parent() as Node3D).global_transform.affine_inverse() * global_position
	var ground := from.y - position.y
	for i: int in SHAPES:
		# The seventh goes the other way, and is taller.
		var angle := (_turn + TAU * i / 6.0) if i < 6 else (-_turn * 0.7 + 1.0)
		var way := Vector3(sin(angle), 0, cos(angle))
		var x := ((box_to.x if way.x > 0.0 else box_from.x) - from.x) / (way.x if absf(way.x) > 0.001 else 0.001)
		var z := ((box_to.z if way.z > 0.0 else box_from.z) - from.z) / (way.z if absf(way.z) > 0.001 else 0.001)
		var far := minf(x, z)
		var hit := from + way * far
		var normal := Vector3(-signf(way.x), 0, 0) if x < z else Vector3(0, 0, -signf(way.z))
		var large := clampf(0.55 + far * 0.13, 0.6, 1.5) * (1.45 if i == 6 else 1.0)
		var high := HIGH if i < 6 else large / 2.0 + 0.1
		var turned := Basis(Vector3.UP, atan2(normal.x, normal.z)).scaled_local(Vector3(large, large, 1.0))
		_shadows[i].global_transform = (get_parent() as Node3D).global_transform * Transform3D(turned, Vector3(hit.x, ground + high, hit.z) + normal * 0.012)


func _hole(i: int) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = load(PICTURES + "shadows.png") as Texture2D
	made.albedo_color = Color("ffc870")
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.uv1_scale = Vector3(1.0 / SHAPES, 1, 1)
	made.uv1_offset = Vector3(float(i) / SHAPES, 0, 0)
	return made
