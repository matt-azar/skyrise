class_name P85Rising
extends Node3D
## The water of Dante's tree. It comes up out of the pool, climbs the trunk in thin sheets, goes out through
## the leaves in drops, and runs together above them into the rock. Stands at the foot of the tree.

const DROPS := preload("res://game/props/finale/purgatorio/p85_drops.gdshader")
const SHEET := preload("res://game/props/finale/purgatorio/p85_sheet.gdshader")
const SHAFT := preload("res://game/props/finale/purgatorio/p85_shaft.gdshader")
const COUNT := 4200
const RIBBONS := 13
const STEPS := 64
const SHAFTS := 7

var _drops: ShaderMaterial
var _air: ShaderMaterial
var _sheets: Array[MeshInstance3D] = []
var _drop_cloud: MultiMesh


func build(floor_: Node3D, mouth: Vector3) -> void:
	_drops = P85.material(DROPS, floor_, {"mouth": mouth})
	var dice := RandomNumberGenerator.new()
	dice.seed = 24
	var buffer := PackedFloat32Array()
	buffer.resize(COUNT * 16)
	for i: int in COUNT:
		buffer[i * 16] = 1.0
		buffer[i * 16 + 5] = 1.0
		buffer[i * 16 + 10] = 1.0
		buffer[i * 16 + 12] = dice.randf()
		buffer[i * 16 + 13] = dice.randf()
		buffer[i * 16 + 14] = sqrt(dice.randf())
		buffer[i * 16 + 15] = dice.randf()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var room := AABB(Vector3(-7, 0, -7), Vector3(14, 18, 14))
	_drop_cloud = P85.many(buffer, quad)
	P85.strew(_drop_cloud, _drops, self).custom_aabb = room
	P85.shown(_ribbons(dice), P85.material(SHEET, floor_, {"mouth": mouth}), self).custom_aabb = room
	_let_light_in(floor_)
	Settings.graphics_changed.connect(_by_graphics)
	_by_graphics()


## On Low, fewer sheets of light, because each lies over much of the picture, and fewer drops.
func _by_graphics() -> void:
	var low := P85.is_low()
	for i: int in SHAFTS:
		_sheets[i].visible = i % 2 == 0 or not low
	_air.set_shader_parameter(&"strength", 0.065 if low else 0.05)
	_drop_cloud.visible_instance_count = COUNT * 7 / 10 if low else -1


## 0 leaves every drop, 1 none.
func thin(share: float) -> void:
	_drops.set_shader_parameter(&"thin", share)


func _ribbons(dice: RandomNumberGenerator) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in RIBBONS:
		tool.set_uv2(Vector2((i + dice.randf_range(-0.2, 0.2)) / RIBBONS, 0.15 + 0.75 * fposmod(i * 0.382, 1.0)))
		for k: int in STEPS + 1:
			for side: int in 2:
				tool.set_uv(Vector2(side, float(k) / STEPS))
				tool.add_vertex(Vector3.ZERO)
		var first := i * (STEPS + 1) * 2
		for k: int in STEPS:
			for corner: int in [0, 1, 3, 0, 3, 2]:
				tool.add_index(first + k * 2 + corner)
	return tool.commit()


## Sheets of air along the sun's way, where the light between the leaves shows.
func _let_light_in(floor_: Node3D) -> void:
	var sun := P85.place(P85.data().sun).normalized()
	var across := Vector3.UP.cross(sun).normalized()
	var up := sun.cross(across)
	_air = P85.material(SHAFT, floor_)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(13.0, 9.0)
	for i: int in SHAFTS:
		var share := (i + 0.5) / SHAFTS * 2.0 - 1.0
		var node := P85.shown(sheet, _air, self, Transform3D(Basis(sun, up, across), Vector3.UP * 6.4 - sun * 3.2 + across * share * 4.6))
		node.sorting_offset = -4.0
		_sheets.append(node)
