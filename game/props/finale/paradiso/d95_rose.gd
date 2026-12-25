class_name D95Rose
extends Node3D
## The light of the Empyrean: the point with its nine rings of fire, the river that comes out of
## it, the white rose, and what flies in it. It only shows what it is told to. D95Return says when.
##
## Shapes are bent in the shaders (d95.gdshaderinc), so the rose can open and a river turn into
## a ring. `put()` sets a value in all of them.

const SHADERS := "res://game/props/finale/paradiso/d95_%s.gdshader"
const HOST := "res://art/textures/d95/host.png"
const MIDDLE := Vector3(0, 0, 50) ## Of the lake, and where the point is at first.
const HEART := Vector3(0, 34, 50) ## Where the light is once it has risen.
const TOUCH := Vector3(0, 1.45, 50)
const LEAN := 104.0 ## Degrees that the rings tip over, so that they look down at the seat.
const WHORLS := 8
const ROWS := 4
const RINGS: Array[float] = [2.3, 3.9, 6.0, 8.6, 11.7, 15.4, 19.6, 24.4, 29.8]
const SERAPHS: Array[float] = [0.95, 1.1, 1.3, 1.5, 1.8, 2.1, 2.4, 2.7, 3.0] ## How large they are in each ring.
const RANKS: Array[int] = [1, 1, 1, 2, 2, 2, 2, 2, 2]
## Where the heads are in the pictures, as tools/finale/d95_sprites.py prints them.
const HEADS: Array[Vector2] = [Vector2(0.499, 0.218), Vector2(0.492, 0.261), Vector2(0.502, 0.208), Vector2(0.51, 0.275),
	Vector2(0.501, 0.228), Vector2(0.5, 0.245), Vector2(0.503, 0.345), Vector2(0.308, 0.403)]
const FLOWERS := 2900
const SPARKS := 900
const ANGELS := 260

var crown := Node3D.new() ## The rings and the point.
var spin := PackedFloat32Array()
var speed := 0.0 ## How fast the rings turn, from 0 to 1.

var _paints: Dictionary[String, ShaderMaterial] = {}
var _buffers: Dictionary[String, PackedFloat32Array] = {}
var _shown: Dictionary[String, GeometryInstance3D] = {}


## Works out where everything is. It may run on any thread.
func prepare() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 95
	_buffers["petal"] = _petals()
	_buffers["soul"] = _souls(dice)
	_buffers["ring"] = _seraphs(dice)
	var flowers := PackedFloat32Array()
	for i: int in FLOWERS:
		var s := dice.randf()
		var side := -1.0 if dice.randf() < 0.5 else 1.0
		var across := side * (3.7 + 2.6 * pow(dice.randf(), 1.6))
		var size := dice.randf_range(0.3, 0.62) * (1.25 if dice.randf() < 0.1 else 1.0)
		if absf(s - 0.5) < (0.0105 if across > 0.0 else 0.027) or s < 0.011 or s > 0.989:
			size = 0.0 # The way to the seat, the elevator, and the gate.
		_add(flowers, Color(s, across, dice.randf(), size), Color.WHITE)
	_buffers["flower"] = flowers
	var sparks := PackedFloat32Array()
	for i: int in SPARKS:
		_add(sparks, Color(dice.randf(), dice.randf_range(-1.0, 1.0), dice.randf(), dice.randf()), Color.WHITE)
	_buffers["spark"] = sparks
	var angels := PackedFloat32Array()
	for i: int in ANGELS:
		var whorl := dice.randi_range(0, WHORLS - 1)
		var many := many_in(whorl)
		_add(angels, Color(whorl, turn_of(whorl, dice.randi_range(0, many - 1)), dice.randf_range(-0.7, 0.7), dice.randf()),
				Color(dice.randf(), many / 64.0, dice.randf_range(2.4, 3.8) / 8.0))
	_buffers["bee"] = angels


static func many_in(whorl: int) -> int:
	return 22 + 3 * whorl


static func turn_of(whorl: int, petal: int) -> float:
	return TAU * (petal + 0.5 * (whorl % 2) + 0.13 * whorl) / many_in(whorl)


func _ready() -> void:
	if _buffers.is_empty():
		prepare()
	spin.resize(9)
	for i: int in 9:
		spin[i] = i * 1.7
	_part("dome", _dome())
	_part("lake", _disc(49.0))
	_part("river", _strip(), 5.0)
	var petals := PlaneMesh.new()
	petals.size = Vector2(2, 2)
	petals.subdivide_width = 15
	petals.subdivide_depth = 11
	_crowd("petal", petals)
	var quad := QuadMesh.new()
	_crowd("soul", quad)
	_crowd("flower", _flower())
	_crowd("spark", quad, 5.0)
	_crowd("bee", quad)
	add_child(crown)
	crown.position = TOUCH
	_part("fire", _flames(), 5.0, crown)
	_crowd("ring", quad, 0.0, crown)
	var glow := QuadMesh.new()
	glow.size = Vector2(2, 2)
	_part("point", glow, 200.0, crown)
	_part("shaft", _shaft(), 5.0)
	var heads := PackedVector2Array(HEADS)
	for id: String in ["soul", "ring", "bee"]:
		_paints[id].set_shader_parameter(&"pictures", load(HOST))
		_paints[id].set_shader_parameter(&"heads", heads)
	put(&"ground", global_position.y)


func _process(delta: float) -> void:
	if speed <= 0.0:
		return
	for i: int in 9: # The nearest is the swiftest.
		spin[i] = fposmod(spin[i] + delta * speed * 0.9 / (1.0 + i * 1.25) * (1.0 if i % 2 == 0 else -1.0), TAU)
	for id: String in ["ring", "fire"]:
		_paints[id].set_shader_parameter(&"spin", spin)


## Sets a value in every shader that has it.
func put(value: StringName, to: Variant) -> void:
	for paint: ShaderMaterial in _paints.values():
		paint.set_shader_parameter(value, to)


func put_in(id: String, value: StringName, to: Variant) -> void:
	_paints[id].set_shader_parameter(value, to)


## Leaves out what can't be seen anyway.
func reveal(id: String, on: bool) -> void:
	_shown[id].visible = on


## Where the rings are: 0 upright round the point, 1 over the lake.
func raise(share: float) -> void:
	var up := smoothstep(0.0, 0.85, share)
	crown.position = TOUCH.lerp(HEART, up)
	crown.rotation.x = deg_to_rad(LEAN) * smoothstep(0.12, 1.0, share)


func scale_point(size: float) -> void:
	_shown["point"].scale = Vector3.ONE * size


func _part(id: String, mesh: Mesh, order := 0.0, parent: Node3D = self) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	_dress(id, node, order, parent)


func _crowd(id: String, mesh: Mesh, order := 0.0, parent: Node3D = self) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = _buffers[id].size() / 20
	many.buffer = _buffers[id]
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	_dress(id, node, order, parent)


func _dress(id: String, node: GeometryInstance3D, order: float, parent: Node3D) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = load(SHADERS % id)
	paint.render_priority = 1 if order > 0.0 else 0
	node.name = id.capitalize()
	node.material_override = paint
	node.sorting_offset = order
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400)) # Bent in the shader.
	parent.add_child(node)
	_paints[id] = paint
	_shown[id] = node


static func _add(to: PackedFloat32Array, custom: Color, color: Color) -> void:
	to.append_array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, color.r, color.g, color.b, color.a, custom.r, custom.g, custom.b, custom.a])


func _petals() -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for whorl: int in WHORLS:
		for i: int in many_in(whorl):
			_add(result, Color(whorl, turn_of(whorl, i), many_in(whorl), fposmod(i * 0.618 + whorl * 0.37, 1.0)), Color.WHITE)
	return result


## The blessed, in rows on every petal.
func _souls(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for whorl: int in WHORLS:
		var t := whorl / float(WHORLS - 1)
		var many := many_in(whorl)
		var size := lerpf(1.9, 3.2, t)
		var wide := lerpf(57.0, 134.0, t) * PI / many * 1.42 # Half a petal, in meters.
		for i: int in many:
			for row: int in ROWS:
				var v := 0.46 + 0.092 * (row + 0.12)
				var count := int(wide * 2.0 * 0.8 / (size * 0.66))
				for k: int in count:
					var u := (k + 0.5 + 0.5 * (row % 2) + dice.randf_range(-0.12, 0.12)) / count * 1.6 - 0.78
					if absf(u) > 0.76 - 0.07 * row or dice.randf() < 0.035:
						continue
					var kind := dice.randi_range(0, 3)
					if whorl == 0 or (whorl == 1 and row < 2):
						kind = 6 if dice.randf() < 0.45 else kind # Children sit lowest.
					_add(result, Color(whorl, turn_of(whorl, i), u, v), Color(kind / 8.0, dice.randf(), size * dice.randf_range(0.93, 1.07) / 8.0, many / 64.0))
	return result


func _seraphs(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for ring: int in 9:
		for rank: int in RANKS[ring]:
			var out := RINGS[ring] + rank * SERAPHS[ring] * 0.62
			var count := int(TAU * out / (SERAPHS[ring] * 0.52))
			for i: int in count:
				_add(result, Color(ring, TAU * (i + 0.5 * rank) / count, out, SERAPHS[ring]), Color((4 + (i + rank) % 2) / 8.0, dice.randf(), rank))
	return result


func _dome() -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = 190.0
	ball.height = 380.0
	ball.radial_segments = 48
	ball.rings = 24
	var tool := SurfaceTool.new()
	tool.append_from(ball, 0, Transform3D(Basis.IDENTITY, MIDDLE))
	return tool.commit()


func _disc(size: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 64:
		for a: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / 64.0), Vector2.from_angle(TAU * (i + 1) / 64.0)] as Array[Vector2]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(MIDDLE + Vector3(a.x, 0.0, a.y) * size)
	return tool.commit()


## A flat strip whose UV is all that counts.
func _strip() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 220:
		for k: int in 6:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				tool.set_uv(Vector2((k + corner.x) / 6.0, (i + corner.y) / 220.0))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3.ZERO)
	return tool.commit()


## A band behind each ring, for its flames.
func _flames() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in 9:
		var low := RINGS[ring] - SERAPHS[ring] * 0.42
		var high := RINGS[ring] + (RANKS[ring] - 1) * SERAPHS[ring] * 0.62 + SERAPHS[ring] * 0.95
		for i: int in 96:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var way := Vector2.from_angle(TAU * (i + corner.x) / 96.0) * lerpf(low, high, corner.y)
				tool.set_color(Color(ring / 16.0, 0, 0))
				tool.set_uv(Vector2((i + corner.x) / 96.0, corner.y))
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(Vector3(way.x, way.y, -0.2))
	return tool.commit()


## From the heart to the seat, wider below.
func _shaft() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := Vector3(0, 0, 7)
	var way := (foot - HEART).normalized()
	var side := way.cross(Vector3.RIGHT).normalized()
	for i: int in 40:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
			var a := TAU * (i + corner.x) / 40.0
			var out := Vector3.RIGHT * cos(a) + side * sin(a)
			tool.set_uv(Vector2((i + corner.x) / 40.0, corner.y))
			tool.set_normal(out)
			tool.add_vertex((HEART if corner.y == 0 else foot + way * 1.0) + out * (0.5 if corner.y == 0 else 1.9))
	return tool.commit()


## One flower on its stem, about a meter tall. The points' colors: r how open, g petal, b its heart.
func _flower() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(points: Array[Vector3], normal: Vector3, colors: Array[Color]) -> void:
		for i: int in 3:
			tool.set_normal(normal)
			tool.set_color(colors[i])
			tool.add_vertex(points[i])
	var green := Color(0.25, 0, 0)
	var leaf := Color(0.9, 0, 0)
	for i: int in 3:
		var a := TAU * i / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		add.call([out * 0.03, side * 0.03, Vector3(0, 0.75, 0)] as Array[Vector3], (out + side).normalized(), [green, green, leaf] as Array[Color])
		var tip := out * 0.42 + Vector3.UP * (0.34 + 0.1 * i)
		var middle := out * 0.22 + Vector3.UP * 0.32
		add.call([Vector3(0, 0.06, 0), middle + side * 0.09, tip] as Array[Vector3], (Vector3.UP + side * 0.5).normalized(), [green, leaf, leaf] as Array[Color])
		add.call([Vector3(0, 0.06, 0), tip, middle - side * 0.09] as Array[Vector3], (Vector3.UP - side * 0.5).normalized(), [green, leaf, leaf] as Array[Color])
	var root := Color(0.3, 1, 0.35)
	var full := Color(1, 1, 0)
	for ring: int in 2:
		for i: int in 6 - ring:
			var a := TAU * (i + 0.5 * ring) / (6 - ring)
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var reach := 0.36 - 0.13 * ring
			var high := 0.98 + 0.12 * ring
			var foot := Vector3(0, 0.74, 0)
			var bow := out * reach * 0.72 + Vector3.UP * (0.86 + 0.09 * ring)
			var tip := out * reach + Vector3.UP * high
			var normal := (Vector3.UP * 0.8 - out * 0.6).normalized()
			for half: float in [-1.0, 1.0]:
				var edge := bow + side * half * reach * 0.52
				add.call([foot, edge, bow] as Array[Vector3], (normal + side * half * 0.4).normalized(), [root, full, Color(0.7, 1, 0)] as Array[Color])
				add.call([bow, edge, tip] as Array[Vector3], (normal + side * half * 0.4).normalized(), [Color(0.7, 1, 0), full, full] as Array[Color])
	for i: int in 5:
		var a := TAU * i / 5.0
		var b := TAU * (i + 1) / 5.0
		add.call([Vector3(0, 0.95, 0), Vector3(cos(a) * 0.07, 0.86, sin(a) * 0.07), Vector3(cos(b) * 0.07, 0.86, sin(b) * 0.07)] as Array[Vector3], Vector3.UP, [Color(1, 1, 1), Color(0.6, 1, 0.9), Color(0.6, 1, 0.9)] as Array[Color])
	return tool.commit()
