class_name ProsperaOut
extends Prop
## A place where Prospera sometimes is instead of in her tank: an arm, and a wet
## trail to it. Nothing shows until she goes out.

const GROUP := &"prospera_spots"
## Each arm's path from where it comes out, [forward, up] and to the side.
const POSES: Dictionary[String, Array] = {
	"cupboard": [[-0.12, 0.0, 0.0], [0.0, 0.02, 0.0], [0.09, 0.0, 0.01], [0.13, -0.1, 0.02], [0.13, -0.22, 0.0], [0.14, -0.34, -0.03], [0.17, -0.44, -0.02], [0.22, -0.46, 0.03], [0.21, -0.4, 0.05]],
	"sink": [[-0.2, -0.16, 0.0], [-0.13, -0.05, 0.0], [-0.04, 0.035, 0.01], [0.06, 0.03, 0.02], [0.085, -0.08, 0.02], [0.085, -0.2, 0.0], [0.095, -0.31, -0.03], [0.14, -0.36, -0.05], [0.16, -0.31, -0.03]],
	"coat": [[-0.08, 0.02, 0.0], [0.03, 0.05, 0.0], [0.09, -0.03, 0.01], [0.09, -0.17, 0.02], [0.08, -0.31, 0.0], [0.09, -0.45, -0.03], [0.1, -0.58, 0.0], [0.15, -0.66, 0.04], [0.2, -0.62, 0.05]],
}

## "cupboard", "sink" or "coat".
@export var place := "cupboard"
## Where the arm comes out, above the ground.
@export var height := 0.8
## The way she went: [x, z] floor coordinates, from the tank to here.
@export var trail: Array = []

var is_out := false

var _arm: MeshInstance3D
var _skin: ShaderMaterial
var _wet: MeshInstance3D
var _handle: Interactable
var _rest := PackedVector3Array()
var _shrink := 0.0
var _flush := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_skin = ShaderMaterial.new()
	_skin.shader = preload("res://game/props/aquarium/soft_arm_dry.gdshader")
	_skin.set_shader_parameter(&"arms", 1)
	for point: Array in POSES.get(place, POSES.cupboard):
		_rest.append(Vector3(point[2], height + point[1], point[0]))
	_arm = part(ArmShapes.build(1, false), Vector3.ZERO)
	_arm.material_override = _skin
	_arm.custom_aabb = AABB(Vector3(-0.4, height - 0.9, -0.4), Vector3(0.8, 1.2, 1.0))
	var middle := _rest[4]
	_handle = handle("Touch the arm", Vector3(0.24, 0.5, 0.3), middle, _on_touched)
	_handle.name = "Arm"
	show_her(false)


func show_her(new_out: bool) -> void:
	is_out = new_out
	_arm.visible = is_out
	_handle.enabled = is_out
	set_process(is_out)
	if is_out and _wet == null:
		_wet = _wet_trail()
	if _wet != null:
		_wet.visible = is_out


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > 144.0:
		return
	_shrink = move_toward(_shrink, 0.0, delta * 0.08)
	_flush = move_toward(_flush, 0.0, delta * 0.12)
	var clock := Time.get_ticks_msec() / 1000.0
	var joints := PackedVector3Array()
	var unders := PackedVector3Array()
	var pulled := smoothstep(0.0, 1.0, _shrink)
	for i: int in 72:
		var t := float(mini(i, 8)) / 8.0
		var at := _rest[mini(i, 8)]
		at = at.lerp(_rest[mini(i, 8) / 2], pulled * 0.6)
		at += Vector3(sin(clock * 0.7 - t * 4.0), sin(clock * 0.5 - t * 3.0) * 0.4, cos(clock * 0.6 - t * 4.5)) * 0.035 * t * t
		if t > 0.7: # The tip feels about.
			at += Vector3(sin(clock * 1.3), 0.3 * sin(clock * 0.9), cos(clock * 1.1)) * 0.03 * (t - 0.7) / 0.3
		joints.append(at)
	for i: int in 72:
		var j := mini(i, 8)
		var along := (joints[mini(j + 1, 8)] - joints[maxi(j - 1, 0)]).normalized()
		unders.append(Vector3.RIGHT.cross(along) * -1.0)
	_skin.set_shader_parameter(&"joints", joints)
	_skin.set_shader_parameter(&"unders", unders)
	_skin.set_shader_parameter(&"flush", _flush)


func _on_touched(_player: Player) -> void:
	_shrink = 1.0
	_flush = 1.0
	sound("aquarium_suckers", _rest[3], -8.0)
	fact("prospera_found")


## Smears on the floor, broad where the body went.
func _wet_trail() -> MeshInstance3D:
	var path := PackedVector2Array()
	for point: Array in trail:
		path.append(Vector2(point[0], point[1]))
	path.append(Vector2(global_position.x, global_position.z) + Vector2(global_basis.z.x, global_basis.z.z) * 0.12)
	if path.size() < 2:
		path.insert(0, path[0] + Vector2(global_basis.z.x, global_basis.z.z) * 1.5)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curve := Curve2D.new()
	for i: int in path.size():
		var ahead := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]) * 0.17
		curve.add_point(path[i], -ahead, ahead)
	var long := curve.get_baked_length()
	var steps := maxi(ceili(long / 0.2), 2)
	var rows: Array[PackedVector2Array] = []
	for i: int in steps + 1:
		var at := curve.sample_baked(long * i / steps)
		var next := curve.sample_baked(minf(long * i / steps + 0.05, long))
		var back := curve.sample_baked(maxf(long * i / steps - 0.05, 0.0))
		var side := (next - back).normalized().orthogonal() * 0.3
		rows.append(PackedVector2Array([at - side, at + side]))
	for i: int in steps:
		for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var at := rows[i + step.y][step.x]
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(step.x, long * (i + step.y) / steps))
			tool.set_uv2(Vector2(float(i + step.y) / steps, 0))
			tool.add_vertex(Vector3(at.x, 0.004, at.y))
	var puddle := ShaderMaterial.new()
	puddle.shader = preload("res://game/props/aquarium/soft_trail.gdshader")
	tool.set_material(puddle)
	var made := part(tool.commit(), Vector3.ZERO)
	made.top_level = true
	made.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, global_position.y, 0))
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made
