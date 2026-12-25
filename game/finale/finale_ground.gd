class_name FinaleGround
extends Prop
## The land, light and air of one level of the finale. It must be the first prop, as
## others ask for the light while they are made.
##
## What it shows is in data/finale/looks/<floor>.json, which the level's Python writes
## (`look` in tools/floors/finale_kit.py says what can be in it). The land is carved by
## tools/finale/rock.py. Scripts can change the light while the player is there:
## `FinaleGround.of(self).shine("key_a", Color, energy)`.

const LOOKS := "res://data/finale/looks/%s.json"
const LAND := "res://art/models/finale_rock/%s.glb"
const ROCK := preload("res://game/finale/finale_rock.gdshader")
const TEXTURES := "res://art/textures/%s/%s.jpg"
const NOTHING := Vector4(0, 0, 0, 0.001)

var look: Dictionary = {}
var air: Environment

var _world: WorldEnvironment
var _before: Environment
var _materials: Dictionary[String, ShaderMaterial] = {}


static func of(node: Node) -> FinaleGround:
	return node.get_tree().get_first_node_in_group(&"finale_ground") as FinaleGround


func _ready() -> void:
	add_to_group(&"finale_ground")
	var level := FloorManager.containing(self).level
	look = Building.read_json(LOOKS % String(Building.stop_at(level).floor))
	_light()
	_breathe_air()
	for entry: Dictionary in look.get("models", []):
		_add_land(entry)


func _exit_tree() -> void:
	for id: StringName in [&"finale_key_a", &"finale_key_b"]:
		RenderingServer.global_shader_parameter_set(id, NOTHING)
	if is_instance_valid(_world) and _world.environment == air:
		_world.environment = _before


func _process(_delta: float) -> void:
	RenderingServer.global_shader_parameter_set(&"finale_clock", Time.get_ticks_msec() / 1000.0)


## Tells the sky's shader something. Not when it is the same as before: any word to a sky has its light worked out
## again for all that mirrors it, frame after frame.
func tell_sky(id: StringName, value: float) -> void:
	if air == null or air.sky == null:
		return
	var paint := air.sky.sky_material as ShaderMaterial
	var before: Variant = paint.get_shader_parameter(id)
	if before == null or absf(float(before) - value) > 0.002:
		paint.set_shader_parameter(id, value)


## Changes one of the lights: "key_a", "key_b", "above" or "below".
func shine(which: String, color: Color, energy: float) -> void:
	var id: String = {"above": "finale_sky", "below": "finale_ground"}.get(which, "finale_%s_color" % which)
	var linear := color.srgb_to_linear() * energy
	RenderingServer.global_shader_parameter_set(id, Vector4(linear.r, linear.g, linear.b, 1.0))


## Moves a key light. Its shadows stay as they were carved, so not far.
func move(which: String, at: Vector3, reach: float) -> void:
	RenderingServer.global_shader_parameter_set("finale_" + which, _in_world(at, reach))


## The material of a part of the land, to change what it looks like.
func material_of(model: String) -> ShaderMaterial:
	return _materials.get(model)


func _light() -> void:
	for which: String in ["key_a", "key_b"]:
		var key: Dictionary = look.get(which, {})
		if key.is_empty():
			RenderingServer.global_shader_parameter_set("finale_" + which, NOTHING)
			continue
		var at := Vector3(key.at[0], key.at[1], key.at[2])
		if key.get("sun", false):
			at = at.normalized()
			RenderingServer.global_shader_parameter_set("finale_" + which, Vector4(at.x, at.y, at.z, -1.0))
		else:
			move(which, at, key.reach)
		shine(which, Color(String(key.color)), key.get("energy", 1.0))
	for which: String in ["above", "below"]:
		var light: Array = look.get(which, ["#202020", 1.0])
		shine(which, Color(String(light[0])), light[1])


func _in_world(at: Vector3, reach: float) -> Vector4:
	var there := to_global(at)
	return Vector4(there.x, there.y, there.z, reach)


func _breathe_air() -> void:
	_world = Finale.of(self).get_parent().get_node(^"Sky") as WorldEnvironment
	if _world == null:
		return
	_before = _world.environment
	air = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(String(look.get("air", "#000000")))
	if look.has("sky"): # A shader of the kind `sky`.
		var paint := ShaderMaterial.new()
		paint.shader = load(look.sky) as Shader
		air.sky = Sky.new()
		air.sky.sky_material = paint
		air.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		air.background_mode = Environment.BG_SKY
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var above: Array = look.get("above", ["#202020", 1.0])
	air.ambient_light_color = Color(String(above[0]))
	air.ambient_light_energy = above[1]
	air.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.tonemap_exposure = look.get("exposure", 1.0)
	air.glow_enabled = true
	air.glow_intensity = look.get("glow", 0.5)
	air.glow_hdr_threshold = 1.1
	var fog: Dictionary = look.get("fog", {})
	if not fog.is_empty():
		air.fog_enabled = true
		air.fog_light_color = Color(String(fog.color))
		air.fog_light_energy = fog.get("energy", 1.0)
		air.fog_density = fog.get("density", 0.02)
		air.fog_sky_affect = fog.get("sky", 0.0)
		if fog.has("height"):
			air.fog_height = global_position.y + float(fog.height)
			air.fog_height_density = fog.get("height_density", 0.1)
	_world.environment = air


func _add_land(entry: Dictionary) -> void:
	var land := (load(LAND % String(entry.model)) as PackedScene).instantiate() as Node3D
	var material := ShaderMaterial.new()
	material.shader = load(entry.shader) as Shader if entry.has("shader") else ROCK
	var rock := String(entry.get("rock", "basement_rock"))
	material.set_shader_parameter(&"rock_color", load(TEXTURES % [rock, "color"]))
	material.set_shader_parameter(&"rock_normal", load(TEXTURES % [rock, "normal"]))
	material.set_shader_parameter(&"second_color", load(TEXTURES % [String(entry.get("second", rock)), "color"]))
	if entry.has("shader"): # One of its own can also use the second normals.
		material.set_shader_parameter(&"second_normal", load(TEXTURES % [String(entry.get("second", rock)), "normal"]))
	for id: String in ["tint", "second_tint"]:
		material.set_shader_parameter(id, Color(String(entry.get(id, "#ffffff"))))
	for id: String in ["meters", "second_meters", "depth", "second_depth", "bright", "roughness", "second_roughness", "shine"]:
		if entry.has(id):
			material.set_shader_parameter(id, entry[id])
	_materials[String(entry.model)] = material
	for node: Node in land.get_children():
		var piece := node as MeshInstance3D
		if piece == null:
			continue
		if String(piece.name) == "solid":
			if entry.get("solid", true):
				var body := StaticBody3D.new()
				var shape := CollisionShape3D.new()
				shape.shape = piece.mesh.create_trimesh_shape()
				body.add_child(shape)
				add_child(body)
			piece.queue_free()
			land.remove_child(piece)
			continue
		piece.material_override = material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(land)
