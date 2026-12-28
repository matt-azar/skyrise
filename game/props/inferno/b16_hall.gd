extends Prop
## What moves on B16: the slag in its channel and over the edge of the shaft, the ash that sinks through the hall, and the sound of it.

const LEVEL := -16
const NEAR := 2 ## Levels from which it is seen through the shaft.
const MELT := preload("res://game/props/inferno/b16_melt.gdshader")
const FALL := preload("res://game/props/inferno/b16_fall.gdshader")
const HAZE := preload("res://game/props/inferno/b16_haze.gdshader")
const ASH := preload("res://game/props/inferno/b16_ash.gdshader")
const HIGH := 0.035
const FALL_LONG := 14.0
const FALL_AT := Vector3(-2.1, 0.03, 21.98)
const FLAKES := 1500

var _loops: Array[AudioStreamPlayer3D] = []
var _was_near := false
var _knock := 6.0


func _ready() -> void:
	var melt := ShaderMaterial.new()
	melt.shader = MELT
	var river := part(_river(melt), Vector3.ZERO)
	river.name = "Slag"
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pour()
	_haze()
	_snow()
	_loops = [loop("loop_plant_fire", Vector3(12.6, 1.3, 8.0), -13.0, 20.0), loop("loop_plant_fire", Vector3(12.6, 1.3, 19.0), -13.0, 20.0),
		loop("loop_inferno_b16_wood", Vector3(-13.0, 2.0, 8.0), -9.0, 24.0), loop("loop_inferno_b16_wood", Vector3(-9.0, 2.0, 25.0), -9.0, 24.0), loop("loop_inferno_b16_slag", Vector3(-3.0, 0.2, 25.5), -11.0, 15.0)]


## Three runs of slag. It comes from the southeast, turns north in the west, and a part of it goes to the shaft.
func _river(look: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	_run(tool, [Vector2(15.2, 27.2), Vector2(-12.9, 27.2), Vector2(-12.9, -3.6)], HIGH)
	_run(tool, [Vector2(-2.1, 26.75), Vector2(-2.1, 22.0)], HIGH - 0.004)
	tool.set_material(look)
	return tool.commit()


func _run(tool: SurfaceTool, path: Array[Vector2], y: float) -> void:
	var far := 0.0
	for i: int in path.size() - 1:
		var way := (path[i + 1] - path[i]).normalized()
		var side := Vector2(way.y, -way.x) * 0.52
		var from := path[i] - way * (0.5 if i > 0 else 0.0)
		var to := path[i + 1] + way * (0.5 if i < path.size() - 2 else 0.0)
		var long := from.distance_to(to)
		for corner: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
			var at := from + way * long * corner.y + side * corner.x
			tool.set_uv(Vector2(corner.x * 0.5 + 0.5, far + long * corner.y))
			tool.add_vertex(Vector3(at.x, y - 0.002 * i, at.y))
		far += long


func _pour() -> void:
	var look := ShaderMaterial.new()
	look.shader = FALL
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 18
	for i: int in ROWS + 1:
		var down := FALL_LONG * pow(float(i) / ROWS, 1.6)
		for side: float in [0.0, 1.0]:
			tool.set_uv(Vector2(side, down))
			tool.add_vertex(Vector3(side - 0.5, -down, -minf(0.07 * sqrt(down), 0.25)))
	for i: int in ROWS:
		for corner: int in [0, 1, 3, 0, 3, 2]:
			tool.add_index(i * 2 + corner)
	tool.set_material(look)
	var made := part(tool.commit(), FALL_AT)
	made.name = "Fall"
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Hot air over the slag, which the trunks stand dark against.
func _haze() -> void:
	var look := ShaderMaterial.new()
	look.shader = HAZE
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line: Array in [[Vector2(15.0, 26.95), Vector2(-13.0, 26.95)], [Vector2(15.0, 27.45), Vector2(-13.0, 27.45)], [Vector2(-12.65, 27.0), Vector2(-12.65, -3.5)], [Vector2(-13.15, 27.0), Vector2(-13.15, -3.5)]]:
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		tool.set_normal(Vector3(to.y - from.y, 0.0, from.x - to.x).normalized())
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var at := from.lerp(to, corner.x)
			tool.set_uv(Vector2(corner.x * from.distance_to(to), corner.y * 3.2))
			tool.add_vertex(Vector3(at.x, 0.06 + corner.y * 3.2, at.y))
	tool.set_material(look)
	var made := part(tool.commit(), Vector3.ZERO)
	made.name = "Haze"
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _snow() -> void:
	var look := ShaderMaterial.new()
	look.shader = ASH
	look.set_shader_parameter(&"base", Building.elevation(LEVEL))
	var quad := QuadMesh.new()
	quad.material = look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = FLAKES
	var dice := RandomNumberGenerator.new()
	dice.seed = 16
	for i: int in FLAKES:
		many.set_instance_transform(i, Transform3D())
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	var made := MultiMeshInstance3D.new()
	made.name = "Ash"
	made.multimesh = many
	made.custom_aabb = AABB(Vector3(-18, 0, -5), Vector3(36, 4.7, 34))
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(made)


func _process(delta: float) -> void:
	var floors := FloorManager.containing(self)
	var near := floors != null and absi(floors.level - LEVEL) <= NEAR
	if near != _was_near:
		_was_near = near
		for speaker: AudioStreamPlayer3D in _loops:
			if near:
				speaker.play(randf() * 6.0)
			else:
				speaker.stop()
	if not near:
		return
	_knock -= delta
	if _knock < 0.0: # A pipe takes up the heat, somewhere in the wood.
		_knock = randf_range(5.0, 15.0)
		sound("inferno_b16_tick", Vector3(randf_range(-17.0, -8.0), randf_range(1.0, 3.8), randf_range(-3.0, 28.0)), -12.0, randf_range(0.7, 1.2))
