class_name PurgatorioHeavens
extends Prop
## The sky over Purgatorio and the sea round it. The prop is `heavens`, and its values are in
## "heavens" of the level's look: the uniforms of purgatorio_sky.gdshaderinc and purgatorio_sea.gdshader
## by name, with colors as "#..." and ways as [x, y, z], and `sea`, how high the water lies.
## East is +x on every terrace.
##
## `change({"stars": 0.0})` sets some of them, and `blend(from, to, amount)` goes from one hour to another.

const DOME := preload("res://game/props/finale/purgatorio/purgatorio_dome.gdshader")
const SEA := preload("res://game/props/finale/purgatorio/purgatorio_sea.gdshader")
const CLOUDS := preload("res://art/textures/purgatorio_air/clouds.png")
const WAVES := preload("res://art/textures/purgatorio_air/waves.png")
const MOON := preload("res://art/textures/museum_moon/color.jpg")
const FAR := 90000.0
const RINGS := 26
const SPOKES := 72

var values: Dictionary = {} ## As they are now, with colors and vectors.
var dome := ShaderMaterial.new()
var sea := ShaderMaterial.new()

var _water: MeshInstance3D
var _mirrors: Array[ShaderMaterial] = []


static func of(node: Node) -> PurgatorioHeavens:
	return node.get_tree().get_first_node_in_group(&"purgatorio_heavens") as PurgatorioHeavens


func _ready() -> void:
	add_to_group(&"purgatorio_heavens")
	dome.shader = DOME
	dome.render_priority = Material.RENDER_PRIORITY_MIN # Without depth it is drawn among what is seen through, and must be the first.
	sea.shader = SEA
	for material: ShaderMaterial in [dome, sea]:
		material.set_shader_parameter(&"clouds", CLOUDS)
		material.set_shader_parameter(&"moon_face", MOON)
	sea.set_shader_parameter(&"waves", WAVES)
	var given: Dictionary = FinaleGround.of(self).look.get("heavens", {})
	change(given)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var sky := part(ball, Vector3.ZERO)
	sky.material_override = dome
	_everywhere(sky)
	if given.has("sea"):
		_water = part(_disc(), Vector3(0, given.sea, 0))
		_water.material_override = sea
		_everywhere(_water)


## Sets some of the values. Colors may be Color or "#...", ways Vector3 or [x, y, z].
func change(some: Dictionary) -> void:
	for id: String in some:
		var value: Variant = _read(some[id])
		values[id] = value
		if id == "sea":
			if _water != null:
				_water.position.y = value
			continue
		dome.set_shader_parameter(id, value)
		sea.set_shader_parameter(id, value)
		for material: ShaderMaterial in _mirrors:
			material.set_shader_parameter(id, value)


## A material of a level that includes purgatorio_sky.gdshaderinc, such as wet sand, gets the same sky.
func mirror(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"clouds", CLOUDS)
	material.set_shader_parameter(&"moon_face", MOON)
	for id: String in values:
		if id != "sea":
			material.set_shader_parameter(id, values[id])
	_mirrors.append(material)


## What lies between two sets of values, `amount` from 0 to 1. Both need the same names.
func blend(from: Dictionary, to: Dictionary, amount: float) -> void:
	var now: Dictionary = {}
	for id: String in to:
		now[id] = lerp(_read(from.get(id, values.get(id, to[id]))), _read(to[id]), amount)
	change(now)


func _read(value: Variant) -> Variant:
	if value is String:
		return Color(value as String)
	if value is Array:
		return Vector3(value[0], value[1], value[2])
	return float(value) if value is int else value


func _everywhere(node: MeshInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.custom_aabb = AABB(Vector3.ONE * -FAR, Vector3.ONE * FAR * 2.0)


## A round sheet with small pieces near the middle and long ones far out.
func _disc() -> ArrayMesh:
	var points := PackedVector3Array([Vector3.ZERO])
	var index := PackedInt32Array()
	for ring: int in RINGS:
		var out := 4.0 * pow(FAR / 4.0, ring / float(RINGS - 1))
		for spoke: int in SPOKES:
			var a := TAU * spoke / SPOKES
			points.append(Vector3(cos(a) * out, 0, sin(a) * out))
			var next := (spoke + 1) % SPOKES
			var here := 1 + ring * SPOKES
			if ring == 0:
				index.append_array([0, here + spoke, here + next])
			else:
				var inner := here - SPOKES
				index.append_array([inner + spoke, here + spoke, here + next, inner + spoke, here + next, inner + next])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
