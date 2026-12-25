class_name B11Cloth
extends Prop
## Torn cloth that has caught on the ruins. It stirs before a gust is there. It can be let go,
## and then the storm takes it. Its +Z is the way the wind blows.

const CLOTH := preload("res://game/props/finale/inferno/b11_cloth.gdshader")
const TAKES := 8.0 ## Seconds until it is out of sight.

@export var color := Color("#8f8478")
@export var wide := 0.7
@export var degrees := 100.0 ## Where it is along the ledge.

var is_gone := false

var _cloth: MeshInstance3D
var _material: ShaderMaterial
var _wind := 0.12
var _handle: Interactable
var _rest: Transform3D


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = CLOTH
	_material.set_shader_parameter(&"color", color)
	_material.set_shader_parameter(&"seed", fposmod(degrees * 1.7, 6.0))
	_cloth = part(_sheet(), Vector3.ZERO)
	_cloth.material_override = _material
	_cloth.extra_cull_margin = 1.6
	_rest = _cloth.transform
	_handle = handle("Let it go", Vector3(0.9, 1.1, 0.9), Vector3(0, -0.35, 0.2), func(_who: Player) -> void: let_go())
	remember()


func capture() -> Dictionary:
	return {"gone": is_gone}


func restore(state: Dictionary) -> void:
	if state.get("gone", false):
		is_gone = true
		_hide()


func let_go() -> void:
	if is_gone:
		return
	is_gone = true
	_handle.enabled = false
	_handle.collision_layer = 0
	sound("moby_masthead_cloth", Vector3.ZERO, 0.0)
	var flight := create_tween()
	flight.tween_method(_fly, 0.0, 1.0, TAKES)
	flight.tween_callback(_hide)


func _process(delta: float) -> void:
	var wind := FinaleAct.here(self) as B11Wind
	if wind == null:
		return
	_wind = lerpf(_wind, 1.0 if is_gone else wind.wind_at(degrees), 1.0 - exp(-5.0 * delta))
	_material.set_shader_parameter(&"wind", _wind)


## Round with the storm, inward and up, and away into the mist.
func _fly(share: float) -> void:
	var home := (FinaleAct.here(self) as Node3D).global_position
	var from := to_global(_rest.origin) - home
	var out_ := lerpf(Vector2(from.x, from.z).length(), 5.0, smoothstep(0.0, 0.9, share))
	var a := atan2(from.z, from.x) - 4.6 * share * share - 1.2 * share
	_cloth.global_position = home + Vector3(cos(a) * out_, from.y + 0.7 * sin(minf(share * 6.0, PI / 2.0)) + 9.0 * share * share, sin(a) * out_)
	_cloth.global_rotation = Vector3(0.8 * sin(share * 9.0), PI - a, 1.4 * sin(share * 7.0))
	_material.set_shader_parameter(&"gone", smoothstep(0.75, 1.0, share))


func _hide() -> void:
	_cloth.visible = false
	_handle.enabled = false
	_handle.collision_layer = 0
	set_process(false)


func _sheet() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 18
	for row: int in rows:
		for i: int in 8:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var across := (i + corner.x) / 8.0
				tool.set_uv(Vector2(across, 1.45 * (row + corner.y) / rows))
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(Vector3((across - 0.5) * wide, -1.45 * (row + corner.y) / rows, 0))
	return tool.commit()
