class_name InfernoB13Drifts
extends Prop
## The coins of B13: what of the drifts can be walked on, the loose coins on them and those that still fall.
## tools/inferno/b13_drifts.py pours them.

const THINGS := "res://art/models/inferno_b13/things.glb"
const PLACES := "res://data/finale/inferno_b13.json"
const FALL := preload("res://game/props/inferno/b13_fall.gdshader")
const COIN := "inferno_b13_coin"
const NEAR := 7.0 ## Meters up to which a loose coin has its rim.
const FAR := 26.0
## Streams: from where, how far down, how wide, how many coins at once.
const STREAMS: Array[Array] = [[Vector3(-16.17, 4.3, 23.8), 1.8, 0.085, 420], [Vector3(0.5, 0.05, 21.9), 14.0, 0.16, 60]]


func _ready() -> void:
	for shape: Node in find_children("solid_*", "MeshInstance3D", true, false):
		var solid := CollisionShape3D.new()
		solid.shape = (shape as MeshInstance3D).mesh.create_trimesh_shape()
		add_child(solid)
	var parts := InfernoParts.of(THINGS)
	var places: Dictionary = (Building.read_json(PLACES) as Dictionary).coins
	for key: String in places:
		_strew(places[key], parts.coin, parts.coin_far)
	for stream: Array in STREAMS:
		_pour(stream[0], stream[1], stream[2], stream[3], parts.coin_far)
	var hiss := loop("loop_inferno_b13_stream", (STREAMS[0][0] as Vector3) + Vector3.DOWN * 1.6, -9.0, 13.0)
	hiss.play()
	loop("loop_inferno_b13_hall", Vector3(0, 2.2, 15), -12.0, 24.0).play()


func _strew(row: Array, near: Mesh, far: Mesh) -> void:
	var count := row.size() / 6
	var middle := Vector3(floorf(float(row[0]) / 4000.0) * 4.0 + 2.0, 0, floorf(float(row[2]) / 4000.0) * 4.0 + 2.0)
	for plain: bool in [false, true]:
		var set_ := MultiMesh.new()
		set_.transform_format = MultiMesh.TRANSFORM_3D
		set_.use_custom_data = true
		set_.mesh = far if plain else near
		set_.instance_count = count
		for i: int in count:
			var k := i * 6
			var up := Vector3(float(row[k + 3]) / 100.0, 0, float(row[k + 4]) / 100.0)
			up.y = sqrt(maxf(1.0 - up.length_squared(), 0.0))
			up = up.normalized()
			var side := up.cross(Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)).normalized()
			var size := 0.92 + 0.22 * fposmod(i * 0.37, 1.0)
			set_.set_instance_transform(i, Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * size), Vector3(row[k], row[k + 1], row[k + 2]) / 1000.0 - middle))
			set_.set_instance_custom_data(i, Color(fmod(float(row[k + 5]), 100.0) / 99.0, 1.0 if float(row[k + 5]) >= 100.0 else 0.0, 0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = set_
		node.position = middle
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_begin = NEAR if plain else 0.0
		node.visibility_range_end = FAR if plain else NEAR
		add_child(node)


func _pour(from: Vector3, deep: float, wide: float, count: int, coin: Mesh) -> void:
	var set_ := MultiMesh.new()
	set_.transform_format = MultiMesh.TRANSFORM_3D
	set_.use_custom_data = true
	set_.mesh = coin
	set_.instance_count = count
	for i: int in count:
		set_.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.25), Vector3.ZERO))
		set_.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), fposmod(i * 0.377 + 0.13, 1.0), deep / 20.0, wide))
	var node := MultiMeshInstance3D.new()
	node.multimesh = set_
	node.position = from
	node.custom_aabb = AABB(Vector3(-0.6, -deep, -0.6), Vector3(1.2, deep, 1.2))
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 40.0
	var material := ShaderMaterial.new()
	material.shader = FALL
	node.material_override = material
	add_child(node)
