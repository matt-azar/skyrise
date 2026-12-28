class_name InfernoB15Files
extends Prop
## The fires in the walls of B15, their sparks and their light, and what of the walls is solid.
## tools/inferno/b15_models.py says where they are.

const LEVEL := -15
const PLACES := "res://data/finale/inferno_b15.json"
const NOISE := "res://art/textures/finale_b15/noise.png"
const FIRE := preload("res://game/props/inferno/b15_fire.gdshader")
const SPARKS := preload("res://game/props/inferno/b15_sparks.gdshader")
const RED := Color(1.0, 0.36, 0.1)
## Lamps that flicker: where, how strong and how far.
const LAMPS: Array[Array] = [[Vector3(-3.2, 1.3, 27.6), 3.4, 11.0], [Vector3(3.2, 1.3, 27.6), 3.4, 11.0], [Vector3(-16.6, 1.2, 10.2), 2.4, 9.0]]

var _lamps: Array[OmniLight3D] = []
var _time := 0.0


func _ready() -> void:
	var places: Dictionary = Building.read_json(PLACES)
	for solid: Dictionary in places.solids:
		var shape := BoxShape3D.new()
		shape.size = vector(solid.size)
		var node := CollisionShape3D.new()
		node.shape = shape
		node.position = vector(solid.at) + Vector3.UP * shape.size.y / 2.0
		node.rotation_degrees.y = float(solid.yaw)
		add_child(node)
	var groups: Dictionary[Vector2i, Array] = {}
	var large: Array[Dictionary] = []
	for fire: Dictionary in places.fires:
		var at := vector(fire.at)
		var key := Vector2i(signi(roundi(at.x / 9.0)), floori((at.z + 5.0) / 8.6))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(fire)
		if vector(fire.size).y > 1.5:
			large.append(fire)
	var material := ShaderMaterial.new()
	material.shader = FIRE
	material.set_shader_parameter(&"lumps", _lumps())
	for key: Vector2i in groups:
		_burn(groups[key], material)
	_spark(large)
	for place: Array in LAMPS:
		var light := lamp(place[0], RED, place[1], place[2])
		light.light_specular = 0.0 # The floor mirrors the fires themselves.
		_lamps.append(light)
	for at: Vector3 in [Vector3(-13, 1.3, 12.0), Vector3(13, 1.3, 12.0), Vector3(0, 1.3, 27.5)]:
		loop("loop_b15_fires", at, -11.0, 15.0).play()
	loop("loop_inferno_b15_draft", Vector3(0, 2.5, 15), -13.0, 24.0).play()


func _process(delta: float) -> void:
	if not InfernoParts.is_near(self, LEVEL):
		return
	_time += delta
	for i: int in _lamps.size():
		var t := _time * (0.9 + 0.13 * i) + i * 17.0
		_lamps[i].light_energy = float(LAMPS[i][1]) * (0.88 + 0.10 * sin(t * 6.1 + sin(t * 2.3) * 1.7) + 0.07 * sin(t * 11.7) + 0.07 * sin(t * 2.1))


func _burn(fires: Array, material: ShaderMaterial) -> void:
	var middle := Vector3.ZERO
	for fire: Dictionary in fires:
		middle += vector(fire.at) / fires.size()
	var mouth := QuadMesh.new()
	mouth.center_offset = Vector3(0, 0.5, 0)
	mouth.material = material
	var set_ := _many(mouth, fires.size())
	for i: int in fires.size():
		var fire: Dictionary = fires[i]
		var size := vector(fire.size)
		var turned := Basis(Vector3.UP, deg_to_rad(float(fire.yaw))).scaled_local(Vector3(size.x, size.y, 1.0))
		set_.set_instance_transform(i, Transform3D(turned, vector(fire.at) - middle))
		set_.set_instance_custom_data(i, Color(float(fire.strong), float(fire.seed), size.z))
	_show(set_, middle)


## Sparks blow out of the large openings.
func _spark(fires: Array[Dictionary]) -> void:
	var material := ShaderMaterial.new()
	material.shader = SPARKS
	var spark := QuadMesh.new()
	spark.material = material
	var dice := RandomNumberGenerator.new()
	dice.seed = 15
	for fire: Dictionary in fires:
		var size := vector(fire.size)
		var count := 46 if size.x > 1.1 else 24
		var set_ := _many(spark, count)
		var out := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(float(fire.yaw)))
		for i: int in count:
			set_.set_instance_transform(i, Transform3D(Basis.IDENTITY, out * dice.randf_range(0.0, 0.7) + Vector3.UP * dice.randf_range(0.1, size.y * 0.8)))
			set_.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), 0))
		var node := _show(set_, vector(fire.at))
		node.custom_aabb = AABB(Vector3(-1.5, 0, -1.5), Vector3(3, 4.6, 3))
		node.visibility_range_end = 22.0


func _many(mesh: Mesh, count: int) -> MultiMesh:
	var set_ := MultiMesh.new()
	set_.transform_format = MultiMesh.TRANSFORM_3D
	set_.use_custom_data = true
	set_.mesh = mesh
	set_.instance_count = count
	return set_


func _show(set_: MultiMesh, at: Vector3) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = set_
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## A place or size from the JSON.
static func vector(from: Array) -> Vector3:
	return Vector3(from[0], from[1], from[2])


## Soft noise in three directions, packed as slices one below the other.
static func _lumps() -> ImageTexture3D:
	var sheet := (load(NOISE) as Texture2D).get_image()
	if sheet.is_compressed():
		sheet.decompress()
	sheet.convert(Image.FORMAT_RGB8)
	var wide := sheet.get_width()
	var slices: Array[Image] = []
	for i: int in sheet.get_height() / wide:
		slices.append(sheet.get_region(Rect2i(0, i * wide, wide, wide)))
	var made := ImageTexture3D.new()
	made.create(Image.FORMAT_RGB8, wide, wide, wide, false, slices)
	return made
