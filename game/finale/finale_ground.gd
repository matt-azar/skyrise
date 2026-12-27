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
## Triangles in one piece of what the player stands on. FloorManager has the physics engine
## prepare a piece at a time, and this many take it about 10 ms.
const MOST := 10000
const SLICES := 256

var look: Dictionary = {}
var air: Environment

var _world: WorldEnvironment
var _before: Environment
var _materials: Dictionary[String, ShaderMaterial] = {}
var _solids: Dictionary[String, Array] = {} # The shapes to stand on, by model.
var _read: Array[Resource] = [] # Kept from `prepare` for `_ready` to find.


static func of(node: Node) -> FinaleGround:
	return node.get_tree().get_first_node_in_group(&"finale_ground") as FinaleGround


## On the reading thread, as the land is the largest thing on a floor to read.
func prepare() -> void:
	var floor_node: Node = self
	while not floor_node.scene_file_path.begins_with("res://floors/"):
		floor_node = floor_node.get_parent()
	look = Building.read_json(LOOKS % floor_node.scene_file_path.get_base_dir().get_file())
	if look.has("sky"):
		_read.append(load(look.sky))
	for entry: Dictionary in look.get("models", []):
		if entry.has("shader"):
			_read.append(load(entry.shader))
		for path: String in _pictures(entry).values():
			_read.append(load(path))
		var scene := load(LAND % String(entry.model)) as PackedScene
		_read.append(scene)
		var land := scene.instantiate()
		var solid := land.get_node_or_null(^"solid") as MeshInstance3D
		if solid != null and entry.get("solid", true):
			_solids[String(entry.model)] = _cut(solid.mesh)
		land.free()


func _ready() -> void:
	add_to_group(&"finale_ground")
	_light()
	_breathe_air()
	for entry: Dictionary in look.get("models", []):
		_add_land(entry)
		await FloorManager.breathe(self)
	_solids.clear()
	_read.clear()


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


## Low leaves out the glow. It hardly shows there, and costs Intel graphics 3 ms.
func _set_glow() -> void:
	if air != null:
		air.glow_enabled = float(Settings.in_use().finale_detail) > 0.0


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
	_set_glow()
	if not Settings.graphics_changed.is_connected(_set_glow):
		Settings.graphics_changed.connect(_set_glow)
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


## The textures of a part of the land, by the shader's names for them.
static func _pictures(entry: Dictionary) -> Dictionary[StringName, String]:
	var rock := String(entry.get("rock", "basement_rock"))
	var second := String(entry.get("second", rock))
	var found: Dictionary[StringName, String] = {&"rock_color": TEXTURES % [rock, "color"], &"rock_normal": TEXTURES % [rock, "normal"],
			&"second_color": TEXTURES % [second, "color"]}
	if entry.has("shader"): # One of its own can also use the second normals.
		found[&"second_normal"] = TEXTURES % [second, "normal"]
	return found


## Shapes to stand on, cut across the longer side into pieces of about MOST triangles. As parts
## of one body they are as smooth to walk over as a whole one.
static func _cut(mesh: Mesh) -> Array[ConcavePolygonShape3D]:
	var faces := mesh.get_faces()
	var bounds := mesh.get_aabb()
	var axis := Vector3.AXIS_X if bounds.size.x > bounds.size.z else Vector3.AXIS_Z
	var from := bounds.position[axis]
	var scale_ := (SLICES - 1) / maxf(bounds.size[axis], 0.001)
	var pieces: Array[PackedVector3Array] = [faces]
	if faces.size() > MOST * 3:
		var counts := PackedInt32Array()
		counts.resize(SLICES)
		for i: int in range(0, faces.size(), 3):
			counts[clampi(int((faces[i][axis] - from) * scale_), 0, SLICES - 1)] += 1
		var piece_of := PackedInt32Array()
		pieces = [PackedVector3Array()]
		var filled := 0
		for count: int in counts:
			if filled > 0 and filled + count > MOST:
				pieces.append(PackedVector3Array())
				filled = 0
			filled += count
			piece_of.append(pieces.size() - 1)
		for i: int in range(0, faces.size(), 3):
			var piece := piece_of[clampi(int((faces[i][axis] - from) * scale_), 0, SLICES - 1)]
			pieces[piece].append(faces[i])
			pieces[piece].append(faces[i + 1])
			pieces[piece].append(faces[i + 2])
	var shapes: Array[ConcavePolygonShape3D] = []
	for piece: PackedVector3Array in pieces:
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(piece)
		shapes.append(shape)
	return shapes


func _add_land(entry: Dictionary) -> void:
	var land := (load(LAND % String(entry.model)) as PackedScene).instantiate() as Node3D
	var material := ShaderMaterial.new()
	material.shader = load(entry.shader) as Shader if entry.has("shader") else ROCK
	var pictures := _pictures(entry)
	for id: StringName in pictures:
		material.set_shader_parameter(id, load(pictures[id]))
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
			if _solids.has(String(entry.model)):
				var body := StaticBody3D.new()
				for form: ConcavePolygonShape3D in _solids[String(entry.model)]:
					var shape := CollisionShape3D.new()
					shape.shape = form
					body.add_child(shape)
				add_child(body)
			piece.queue_free()
			land.remove_child(piece)
			continue
		piece.material_override = material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(land)
