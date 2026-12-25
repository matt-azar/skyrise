class_name HospitalTheaterScreen
extends Prop
## The linen the lantern shows its plates on, on a roller over the brick. A cord lets it
## down or rolls it up. The origin is the middle of the roller, on the wall.

const SIZE := Vector2(2.5, 2.3)
const GROUP := &"hospital_theater_screen"

var is_down := true
var material: ShaderMaterial

var _cloth: MeshInstance3D
var _bar: Node3D
var _cord: Interactable
var _tween: Tween
var _part := 1.0


static func of(node: Node) -> HospitalTheaterScreen:
	return node.get_tree().get_first_node_in_group(GROUP) as HospitalTheaterScreen if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	material = ShaderMaterial.new()
	material.shader = load("res://game/props/hospital/theater_screen.gdshader") as Shader
	material.set_shader_parameter(&"size", SIZE)
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	sheet.center_offset = Vector3(0, -SIZE.y / 2.0, 0)
	sheet.material = material
	_cloth = part(sheet, Vector3(0, -0.04, 0.075))
	_bar = pivot(Vector3(0, -0.04 - SIZE.y, 0.075))
	var rod := cylinder(0.018, SIZE.x + 0.08, Vector3.ZERO, "#3c2114 r0.3", _bar)
	rod.rotation.z = PI / 2.0
	tube([Vector3(0, -0.01, 0), Vector3(0.02, -0.07, 0), Vector3(0, -0.12, 0), Vector3(-0.02, -0.07, 0), Vector3(0, -0.01, 0)] as Array[Vector3], 0.004, "#b58a3e r0.3 m0.9", _bar)
	tube([Vector3(SIZE.x / 2.0 + 0.1, 0.0, 0.07), Vector3(SIZE.x / 2.0 + 0.1, -2.0, 0.07)] as Array[Vector3], 0.004, "#a08a60 r0.9")
	lathe([Vector2(0, -0.09), Vector2(0.022, -0.08), Vector2(0.018, -0.03), Vector2(0.006, 0)] as Array[Vector2], Vector3(SIZE.x / 2.0 + 0.1, -2.0, 0.07), "#3c2114 r0.3")
	_cord = handle("", Vector3(0.16, 0.8, 0.16), Vector3(SIZE.x / 2.0 + 0.1, -1.75, 0.1), func(_by: Player) -> void: lower(not is_down))
	_set_part(1.0)
	_show()


func lower(now: bool) -> void:
	if now == is_down:
		return
	is_down = now
	sound("curtain", Vector3(0, -1, 0), -12.0, 1.3)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_part, _part, 1.0 if now else 0.04, 1.2).set_trans(Tween.TRANS_SINE)
	_show()


func _set_part(now: float) -> void:
	_part = now
	_cloth.scale.y = now
	_bar.position.y = -0.04 - SIZE.y * now


func _show() -> void:
	_cord.prompt = "Roll up the screen" if is_down else "Let down the screen"


func capture() -> Variant:
	return is_down


func restore(state: Variant) -> void:
	is_down = bool(state)
	_set_part(1.0 if is_down else 0.04)
	_show()
