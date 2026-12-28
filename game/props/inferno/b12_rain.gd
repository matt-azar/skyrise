class_name InfernoRain
extends Prop
## The rain of B12, which comes through the ceiling: its drops and where they land, the water that
## runs off the ceiling's edge into the shaft, and the flames of the candles that burn on in it.
## The origin is the elevator's, on the level's floor.
##
## It falls on the gallery only: not in the shaft, where the stairs would keep it off, and not in the
## rooms beside the elevator. tools/floors/inferno/b12.py writes down where the tables stand.

const LEVEL := -12
const NEAR := 2 ## Seen this many levels away, through the shaft.
const PLACES := "res://data/inferno/b12.json"
const RAIN := "res://game/props/inferno/b12_rain.gdshader"
const CURTAIN := "res://game/props/inferno/b12_curtain.gdshader"
const FLAME := "res://game/props/inferno/b12_flame.gdshader"
const DROPS := 3400
const SPLASHES := 1300 ## Of so many of them.
const CEILING := 4.5
const LONG := 9.2 ## How far the water from the edge is seen to fall.
## Where water leaves the ceiling's edge: from and to, x and z. It keeps clear of both flights.
const EDGES: Array[Vector4] = [Vector4(-6.9, 8.1, 6.9, 8.1), Vector4(4.4, 21.9, -4.4, 21.9), Vector4(6.9, 8.15, 6.9, 9.6), Vector4(-6.9, 9.6, -6.9, 8.15)]
const HALL := Rect2(-17.6, 1.6, 35.2, 27.1)
const SHAFT := Rect2(-7.3, 7.7, 14.6, 14.6)

var _speakers: Array[AudioStreamPlayer3D] = []
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	_dice.seed = 12
	var places: Dictionary = Building.read_json(PLACES)
	var paint := ShaderMaterial.new()
	paint.shader = load(RAIN) as Shader
	_fall(places, paint)
	_edges()
	var fire := ShaderMaterial.new()
	fire.shader = load(FLAME) as Shader
	var card := QuadMesh.new()
	card.size = Vector2(0.16, 0.2) # Its glow too.
	card.center_offset = Vector3(0, 0.04, 0)
	card.material = fire
	var wicks: Array[Transform3D] = []
	for at: Array in places.flames:
		wicks.append(Transform3D(Basis.IDENTITY, Vector3(at[0], at[1], at[2])))
	_crowd("Flames", card, wicks, [], AABB(Vector3(-18, 0, -5), Vector3(36, 4, 34)))
	for at: Vector3 in [Vector3(-12, 2, 12), Vector3(12, 2, 12), Vector3(0, 2, 25.5), Vector3(0, 2, 5)]:
		_speakers.append(loop("loop_inferno_b12_rain", at, -14.0, 15.0))
	for at: Vector3 in [Vector3(0, 1.0, 8.2), Vector3(0, 1.0, 21.8)]:
		_speakers.append(loop("loop_inferno_b12_edge", at, -15.0, 11.0))
	for at: Vector3 in [Vector3(-13.7, 0.8, 9.0), Vector3(13.7, 0.8, 13.0), Vector3(1.0, 0.8, 26.9)]:
		_speakers.append(loop("loop_inferno_b12_drips", at, -13.0, 7.0))


func _fall(places: Dictionary, paint: ShaderMaterial) -> void:
	var hits: Array[Transform3D] = []
	var ways: Array[Color] = []
	# Two in three come from where the ceiling hangs lowest.
	var low: Array[Vector2] = []
	for at: Array in places.low:
		low.append(Vector2(at[0], at[1]))
	while hits.size() < DROPS:
		var at := Vector2(_dice.randf_range(HALL.position.x, HALL.end.x), _dice.randf_range(HALL.position.y, HALL.end.y))
		if _dice.randf() < 0.66:
			at = low[_dice.randi() % low.size()] + Vector2(_dice.randfn(0, 0.55), _dice.randfn(0, 0.55))
		if not HALL.has_point(at) or SHAFT.has_point(at):
			continue
		var height := _height(at, places.tables as Array)
		if height < 0.0:
			continue
		hits.append(Transform3D(Basis.IDENTITY, Vector3(at.x, height + 0.012, at.y)))
		ways.append(Color(CEILING - height, _dice.randf_range(1.05, 1.9), _dice.randf(), 0))
	# Off the edges of the tables, more slowly.
	for table: Array in places.tables:
		if table[4] < 0.5:
			continue
		for i: int in 16:
			var side := -1.0 if _dice.randf() < 0.5 else 1.0
			var at := Vector2(_dice.randf_range(-0.5, 0.5) * table[2], side * (table[3] * 0.5 + 0.03))
			if _dice.randf() < 0.5 * table[3] / table[2] or table[3] > table[2]:
				at = Vector2(side * (table[2] * 0.5 + 0.03), _dice.randf_range(-0.5, 0.5) * table[3])
			hits.append(Transform3D(Basis.IDENTITY, Vector3(table[0] + at.x, 0.012, table[1] + at.y)))
			ways.append(Color(table[4] - 0.3, _dice.randf_range(0.6, 1.7), _dice.randf(), 0))
	var reach := AABB(Vector3(HALL.position.x, 0, HALL.position.y), Vector3(HALL.size.x, 4.8, HALL.size.y))
	var card := QuadMesh.new()
	card.material = paint
	_crowd("Drops", card, hits, ways, reach)
	var landed: Array[Color] = []
	for i: int in SPLASHES:
		landed.append(Color(ways[-1 - i].r, ways[-1 - i].g, ways[-1 - i].b, 1))
	hits.reverse()
	_crowd("Splashes", card, hits.slice(0, SPLASHES), landed, reach)


## What a drop lands on there, or less than 0 where none should fall. The places are x, z, their
## size in x and z and the height of their top.
func _height(at: Vector2, tables: Array) -> float:
	for table: Array in tables:
		if absf(at.x - table[0]) < table[2] * 0.5 and absf(at.y - table[1]) < table[3] * 0.5:
			return table[4]
	return 0.0


## Runs of cloth-like strips, whose points say how far along and how far down they are.
func _edges() -> void:
	var maker := SurfaceTool.new()
	maker.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var count := 0
	for edge: Vector4 in EDGES:
		var from := Vector3(edge.x, 0, edge.y)
		var to := Vector3(edge.z, 0, edge.w)
		var long := from.distance_to(to)
		var steps := maxi(ceili(long / 0.7), 1)
		var out := (to - from).normalized().cross(Vector3.UP)
		for i: int in steps + 1:
			for j: int in 9:
				maker.set_normal(out)
				maker.set_uv(Vector2(along + long * i / steps, LONG * j / 8.0))
				maker.add_vertex(from.lerp(to, float(i) / steps) + Vector3.UP * (CEILING - 0.18 - LONG * j / 8.0))
				if i < steps and j < 8:
					var a := count + i * 9 + j
					for corner: int in [a, a + 9, a + 1, a + 1, a + 9, a + 10]:
						maker.add_index(corner)
		count += (steps + 1) * 9
		along += long + 3.7
	var paint := ShaderMaterial.new()
	paint.shader = load(CURTAIN) as Shader
	paint.set_shader_parameter(&"long_", LONG)
	var sheet := maker.commit()
	sheet.surface_set_material(0, paint)
	var node := MeshInstance3D.new()
	node.name = "Edges"
	node.mesh = sheet
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)


func _crowd(id: String, mesh: Mesh, places: Array[Transform3D], ways: Array[Color], reach: AABB) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = not ways.is_empty()
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		if not ways.is_empty():
			many.set_instance_custom_data(i, ways[i])
	var node := MultiMeshInstance3D.new()
	node.name = id
	node.multimesh = many
	node.custom_aabb = reach
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)


## Nothing here moves for a player who is far down the shaft.
func _process(_delta: float) -> void:
	var here := absi(FloorManager.containing(self).level - LEVEL)
	visible = here <= NEAR
	for i: int in _speakers.size():
		var speaker := _speakers[i]
		if speaker.playing != (here <= 1):
			speaker.playing = here <= 1
			if speaker.playing:
				speaker.seek(1.7 * i)
