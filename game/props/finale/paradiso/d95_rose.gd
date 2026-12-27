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
const ROUND := 15.5 ## Petals in one turn of the spiral they stand on. As in d95.gdshaderinc.
const TURNS := 5.0
const APART_U := 1.267 ## From one petal to the next, in the measure across a petal: TAU / ROUND / 0.32.
const BRIM := 24
const EYE := 1.7
const FIRST := 8 ## Petals before the first whole turn. They run out behind the leaf with the elevator.
const BEDS := 20 ## The banks are drawn in so many pieces, and those near the eye with finer flowers.
const KINDS := 4 ## Of flowers.
const FINE_WITHIN := 10.0
const RINGS: Array[float] = [2.3, 3.9, 6.0, 8.6, 11.7, 15.4, 19.6, 24.4, 29.8]
const SERAPHS: Array[float] = [0.95, 1.1, 1.3, 1.5, 1.8, 2.1, 2.4, 2.7, 3.0] ## How large they are in each ring.
const APART := 0.7 ## Between two of them, in their sizes.
const RANKS: Array[int] = [1, 1, 1, 2, 2, 2, 2, 2, 2]
## Where the heads are in the pictures, as tools/finale/d95_sprites.py prints them.
const HEADS: Array[Vector2] = [Vector2(0.496, 0.203), Vector2(0.495, 0.25), Vector2(0.481, 0.19), Vector2(0.512, 0.263),
	Vector2(0.494, 0.218), Vector2(0.501, 0.216), Vector2(0.473, 0.32), Vector2(0.49, 0.213)]
const FLOWERS := 3400
const SPARKS := 900
const ANGELS := 260

var crown := Node3D.new() ## The rings and the point.
var spin := PackedFloat32Array()
var speed := 0.0 ## How fast the rings turn, from 0 to 1.

var _paints: Dictionary[String, ShaderMaterial] = {}
var _buffers: Dictionary[String, PackedFloat32Array] = {}
var _shown: Dictionary[String, GeometryInstance3D] = {}
var _beds: Array[MultiMeshInstance3D] = [] # For each piece of the banks one of every kind.
var _fine: Array[Mesh] = []
var _plain: Array[Mesh] = []
var _bend := -1.0


## Works out where everything is. It may run on any thread.
func prepare() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 95
	_buffers["petal"] = _petals()
	_buffers["soul"] = _souls(dice)
	_buffers["ring"] = _seraphs(dice)
	for i: int in BEDS * KINDS:
		_buffers["flower_%d" % i] = PackedFloat32Array()
	for i: int in FLOWERS:
		var s := dice.randf()
		var side := -1.0 if dice.randf() < 0.5 else 1.0
		var across := side * (3.7 + 2.6 * pow(dice.randf(), 1.6))
		var size := dice.randf_range(0.3, 0.66) * (1.25 if dice.randf() < 0.1 else 1.0)
		if absf(s - 0.5) < (0.0105 if across > 0.0 else 0.027) or s < 0.011 or s > 0.989:
			continue # The way to the seat, the elevator, and the gate.
		var kind := int(fposmod(s * 37.0 + dice.randf() * 1.7, KINDS)) # They stand in drifts.
		_add(_buffers["flower_%d" % (int(s * BEDS) * KINDS + kind)], Color(s, across, dice.randf(), size), Color.WHITE)
	var sparks := PackedFloat32Array()
	for i: int in SPARKS:
		_add(sparks, Color(dice.randf(), dice.randf_range(-1.0, 1.0), dice.randf(), dice.randf()), Color.WHITE)
	_buffers["spark"] = sparks
	var angels := PackedFloat32Array()
	for i: int in ANGELS:
		var w := dice.randi_range(0, int(TURNS * ROUND * 0.8)) / ROUND
		_add(angels, Color(w, TAU * w, dice.randf_range(-0.7, 0.7), dice.randf()), Color(dice.randf(), 0, dice.randf_range(2.8, 4.2) / 8.0))
	_buffers["bee"] = angels


func _ready() -> void:
	if _buffers.is_empty():
		prepare()
	spin.resize(9)
	for i: int in 9:
		spin[i] = i * 1.7
	_part("dome", _dome())
	_part("lake", _disc(64.0))
	_part("river", _strip(), 5.0)
	var petals := PlaneMesh.new()
	petals.size = Vector2(2, 2)
	petals.subdivide_width = 23
	petals.subdivide_depth = 15
	_crowd("petal", petals)
	var quad := QuadMesh.new()
	_crowd("soul", quad)
	for kind: int in KINDS:
		_fine.append(_flower(kind, true))
		_plain.append(_flower(kind, false))
	for i: int in BEDS * KINDS:
		_beds.append(_crowd("flower_%d" % i, _plain[i % KINDS]))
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
	var bands := PackedVector4Array()
	for i: int in 9:
		bands.append(Vector4(RINGS[i], SERAPHS[i], RANKS[i], TAU * RINGS[i] / (SERAPHS[i] * APART)))
	put_in("lake", &"rings", bands)
	put(&"ground", global_position.y)
	_lay_beds(0.0)


func _process(delta: float) -> void:
	var eye := to_local(get_viewport().get_camera_3d().global_position)
	for i: int in _beds.size():
		var meshes := _fine if _beds[i].custom_aabb.get_center().distance_to(eye) < FINE_WITHIN else _plain
		if _beds[i].multimesh.mesh != meshes[i % KINDS]:
			_beds[i].multimesh.mesh = meshes[i % KINDS]
	if speed <= 0.0:
		return
	for i: int in 9: # The nearest is the swiftest.
		spin[i] = fposmod(spin[i] + delta * speed * 0.9 / (1.0 + i * 1.25) * (1.0 if i % 2 == 0 else -1.0), TAU)
	for id: String in ["ring", "fire", "lake"]:
		_paints[id].set_shader_parameter(&"spin", spin)


## Sets a value in every shader that has it.
func put(value: StringName, to: Variant) -> void:
	for paint: ShaderMaterial in _paints.values():
		paint.set_shader_parameter(value, to)


func put_in(id: String, value: StringName, to: Variant) -> void:
	_paints[id].set_shader_parameter(value, to)


## Leaves out what can't be seen anyway.
func reveal(id: String, on: bool) -> void:
	if id == "flower":
		for bed: MultiMeshInstance3D in _beds:
			bed.visible = on
	else:
		_shown[id].visible = on


## How far the river has bent round, from 0 to 1.
func bend(share: float) -> void:
	if share == _bend:
		return
	_lay_beds(share)
	put(&"bend", share)


## Where the river's middle is. As in d95.gdshaderinc.
static func river_at(s: float, share: float) -> Vector3:
	var fall := Vector3(24.0 * sin(s * 5.2 + 0.4) * (1.0 - s * 0.25), 74.0 * pow(1.0 - s, 1.6), lerpf(-62.0, 47.0, s))
	var a := (s - 0.5) * TAU
	var mine := smoothstep(0.0, 1.0, clampf(share * 1.8 - (1.0 - s) * 0.8, 0.0, 1.0))
	return fall.lerp(MIDDLE + Vector3(sin(a), 0, -cos(a)) * 43.6, mine) + Vector3.UP * sin(mine * PI) * 3.0


## Boxes round the pieces of the banks, so that those behind the eye aren't drawn.
func _lay_beds(share: float) -> void:
	_bend = share
	for bed: int in BEDS:
		var box := AABB(river_at(bed / float(BEDS), share), Vector3.ZERO)
		for i: int in 4:
			box = box.expand(river_at((bed + (i + 1) / 4.0) / BEDS, share))
		for kind: int in KINDS:
			_beds[bed * KINDS + kind].custom_aabb = box.grow(7.0)


## Where the rings are: 0 upright round the point, 1 over the lake.
func raise(share: float) -> void:
	var up := smoothstep(0.0, 0.85, share)
	crown.position = TOUCH.lerp(HEART, up)
	crown.rotation.x = deg_to_rad(LEAN) * smoothstep(0.12, 1.0, share)
	put_in("lake", &"crown_place", Projection(crown.transform.affine_inverse()))
	put_in("lake", &"point_at", crown.position)


func scale_point(size: float) -> void:
	_shown["point"].scale = Vector3.ONE * size


func _part(id: String, mesh: Mesh, order := 0.0, parent: Node3D = self) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	_dress(id, node, order, parent)


func _crowd(id: String, mesh: Mesh, order := 0.0, parent: Node3D = self) -> MultiMeshInstance3D:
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
	return node


func _dress(id: String, node: GeometryInstance3D, order: float, parent: Node3D) -> void:
	var kind := id.get_slice("_", 0) # Pieces of one kind share their paint.
	if kind not in _paints:
		_paints[kind] = ShaderMaterial.new()
		_paints[kind].shader = load(SHADERS % kind)
		_paints[kind].render_priority = 1 if order > 0.0 else 0
	node.name = id.capitalize()
	node.material_override = _paints[kind]
	node.sorting_offset = order
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400)) # Bent in the shader.
	parent.add_child(node)
	_shown[id] = node


static func _add(to: PackedFloat32Array, custom: Color, color: Color) -> void:
	to.append_array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, color.r, color.g, color.b, color.a, custom.r, custom.g, custom.b, custom.a])


func _petals() -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in range(-FIRST, int(TURNS * ROUND) + 1):
		var w := i / ROUND
		_add(result, Color(w, TAU * w, rows_in(w), fposmod(i * 0.618, 1.0)), Color.WHITE)
	return result


## Rows of seats on a petal. As in d95.gdshaderinc.
static func rows_in(w: float) -> int:
	return int(5.0 + w * 1.2)


## The blessed, in rows on every petal.
func _souls(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in range(-FIRST, int(TURNS * ROUND * 0.94)):
		var w := i / ROUND
		var brim := _brim((i + 1) / ROUND)
		var rows := rows_in(w)
		var size := lerpf(1.9, 2.9, w / TURNS)
		var wide := 61.0 * pow(1.19, w) * 0.315 # Half a petal, in meters.
		for row: int in rows:
			var v := 0.50 + 0.29 / rows * (row + 0.35)
			var reach := 0.8 - 0.012 * row
			var count := int(wide * reach * 2.0 / (size * 0.56))
			for k: int in count:
				var u := ((k + 0.25 + 0.5 * (row % 2) + dice.randf_range(-0.05, 0.05)) / count * 2.0 - 1.0) * reach
				# The next petal stands before this one there. Whoever would show no more than a halo isn't seated.
				var beside := (u - APART_U + 1.0) * BRIM
				if beside >= 0.0:
					var seat := petal_at(w, u, v)
					var hidden := lerpf(brim[int(beside)], brim[int(beside) + 1], fposmod(beside, 1.0))
					if (seat.y + 0.36 * size - EYE) / seat.x < hidden:
						continue
				if dice.randf() < 0.02:
					continue
				var kind := dice.randi_range(0, 3)
				if w < 0.6 or (w < 1.4 and row < 2):
					kind = 6 if dice.randf() < 0.45 else kind # Children sit lowest.
				_add(result, Color(w, TAU * w, u, v), Color(kind / 8.0, dice.randf(), size * dice.randf_range(0.95, 1.05) / 8.0))
	return result


## How steeply someone in the middle of the lake looks up to the brim of a petal, from its one side (u is -1) to the
## other, in so many steps.
static func _brim(w: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in BRIM + 2:
		var most := -1.0
		for v: float in [0.6, 0.7, 0.8, 0.88, 0.94, 1.0] as Array[float]:
			var at := petal_at(w, i / float(BRIM) - 1.0, v)
			most = maxf(most, (at.y - EYE) / at.x)
		result.append(most)
	return result


## How far out from the middle a place on an open petal is, and how high. As in d95.gdshaderinc.
static func petal_at(w: float, u: float, v: float) -> Vector2:
	var seed_ := _dice(Vector2(floorf(w * ROUND + 0.5), 3.0))
	var tall := 29.0 * pow(1.22, w)
	var side := absf(u)
	var h := v * (1.0 - 0.40 * pow(side, 2.3) + 0.035 * exp(-side * side * 22.0))
	var s := 1.0 - h
	var out := 61.0 * pow(1.19, w) + tall * (-0.52 * s * s - 0.30 * s * h)
	var up := (13.0 + 60.33 * (pow(1.22, w) - 1.0)) * (0.96 + 0.08 * seed_) - tall * (s * s + 0.86 * s * h)
	var curl := smoothstep(0.8, 1.0, v)
	var side_curl := smoothstep(0.76, 1.0, side) * smoothstep(0.25, 0.6, v)
	var ruffle := sin(u * 4.6 + seed_ * 40.0) * 0.5 + sin(u * 9.0 + seed_ * 71.0) * 0.28
	out += tall * (-0.075 * u * u * v + 0.05 * u + (0.15 * curl * curl + 0.07 * side_curl * side_curl) * (1.0 + 0.3 * ruffle))
	return Vector2(out, up - tall * 0.055 * pow(curl, 3.0) + tall * 0.012 * ruffle * v * v)


static func _dice(p: Vector2) -> float:
	var q := Vector3(fposmod(p.x * 0.1031, 1.0), fposmod(p.y * 0.1030, 1.0), fposmod(p.x * 0.0973, 1.0))
	q += Vector3.ONE * q.dot(Vector3(q.y, q.z, q.x) + Vector3.ONE * 33.33)
	return fposmod((q.x + q.y) * q.z, 1.0)


func _seraphs(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for ring: int in 9:
		for rank: int in RANKS[ring]:
			var out := RINGS[ring] + rank * SERAPHS[ring] * 0.62
			var count := int(TAU * out / (SERAPHS[ring] * APART))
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
	tool.append_from(Shapes.loose(ball), 0, Transform3D(Basis.IDENTITY, MIDDLE))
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


## One flower on its stem, about a meter tall. Four kinds: a lily with petals bent back, a full rose, an
## anemone, open and flat, and a bell. The points' colors: r how open, g petal, b its heart, a how thin.
func _flower(kind: int, fine: bool) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var bow := func(t: float) -> Vector3: return Vector3(0.05 * sin(t * PI), t * 0.76, 0.04 * t * t)
	var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]
	var sides := 4 if fine else 3
	var steps := 5 if fine else 1
	for i: int in steps:
		for k: int in sides:
			for corner: Vector2i in corners:
				var t := (i + corner.y) / float(steps)
				var a := TAU * ((k + corner.x) % sides) / sides
				tool.set_color(Color(0.25 + 0.6 * t, 0, 0, 0))
				tool.set_uv(Vector2(0, t))
				tool.add_vertex((bow.call(t) as Vector3) + Vector3(cos(a), 0, sin(a)) * lerpf(0.014, 0.009, t))
	# `line` gives how far out and how high a leaf or petal is at t, `half` how wide it is.
	var sheet := func(turn: float, along: int, wide: int, line: Callable, half: Callable, hollow: float, petal: float, foot: Vector3) -> void:
		var out := Vector3(cos(turn), 0, sin(turn))
		var side := Vector3(-out.z, 0, out.x)
		for i: int in along:
			for k: int in wide:
				for corner: Vector2i in corners:
					var t := (i + corner.y) / float(along)
					var x := (k + corner.x) / float(wide) * 2.0 - 1.0
					var at: Vector2 = line.call(t)
					var w: float = half.call(t)
					tool.set_color(Color(lerpf(0.3, 1.0, t) if petal > 0.0 else lerpf(0.3, 0.9, t), petal, 0, t * 0.6 + absf(x) * 0.4))
					tool.set_uv(Vector2(x * 0.5, t))
					tool.add_vertex(foot + out * (at.x - hollow * x * x * w) + side * x * w + Vector3.UP * (at.y + hollow * x * x * w * 0.5))
	for i: int in 2 + kind % 2:
		sheet.call(TAU * i / (2.0 + kind % 2) + 0.4, 5 if fine else 2, 2 if fine else 1,
				func(t: float) -> Vector2: return Vector2(0.4 * t, 0.55 * sin(t * 2.2) - 0.06 * t),
				func(t: float) -> float: return 0.055 * sin(PI * pow(t, 0.7)) + 0.004, 0.3, 0.0, Vector3(0, 0.05 + 0.05 * i, 0))
	var top: Vector3 = bow.call(1.0)
	var rings: Array = [[3, 3], [5, 4, 3], [8], [5]][kind]
	for ring: int in rings.size():
		if not fine and ring > 1:
			break
		for i: int in int(rings[ring]):
			var turn := TAU * (i + 0.5 * ring) / float(rings[ring]) + 0.1 * sin(i * 5.0)
			var line: Callable
			var half: Callable
			var hollow := 0.35
			match kind:
				0:
					line = func(t: float) -> Vector2: return Vector2(0.03 + 0.34 * pow(t, 1.5), 0.30 * sin(t * 2.5) - 0.02 * ring)
					half = func(t: float) -> float: return 0.085 * pow(sin(PI * clampf(t * 0.93 + 0.07, 0.0, 1.0)), 0.8)
				1:
					line = func(t: float) -> Vector2: return Vector2((0.27 - 0.08 * ring) * sin(t * 1.75), (0.13 + 0.07 * ring) * t * (1.45 - 0.55 * t * (1.5 - 0.5 * ring)))
					half = func(t: float) -> float: return (0.17 - 0.035 * ring) * sqrt(maxf(sin(PI * clampf(t * 0.82 + 0.05, 0.0, 1.0)), 0.0)) * 1.05
					hollow = 0.6
				2:
					line = func(t: float) -> Vector2: return Vector2(0.03 + 0.27 * t, 0.09 * sin(t * 2.6) + 0.02 * (i % 2))
					half = func(t: float) -> float: return 0.105 * sqrt(maxf(sin(PI * clampf(pow(t, 1.3) * 0.86 + 0.06, 0.0, 1.0)), 0.0))
				_:
					line = func(t: float) -> Vector2: return Vector2(0.15 * sin(t * 2.3) + 0.09 * pow(t, 5.0), 0.34 * t)
					half = func(t: float) -> float: return 0.115 * pow(sin(PI * clampf(t * 0.9 + 0.08, 0.0, 1.0)), 0.7)
					hollow = 0.55
			sheet.call(turn, 4 if fine else 2, 3 if fine and kind == 1 else (2 if fine else 1), line, half, hollow, 1.0, top)
	# Its heart: threads with gold ends, or a round one.
	for i: int in (6 if fine else 3):
		var a := TAU * i / (6.0 if fine else 3.0)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var reach := 0.09 if kind == 0 else 0.05
		var high: float = [0.2, 0.12, 0.05, 0.16][kind]
		for point: Vector3 in [Vector3.UP * 0.02, out * reach + side * 0.018 + Vector3.UP * high, out * reach - side * 0.018 + Vector3.UP * high * 1.06] as Array[Vector3]:
			tool.set_color(Color(1, 1, 1, 0.3))
			tool.set_uv(Vector2(0, 0.5))
			tool.add_vertex(top + point)
	tool.index()
	tool.generate_normals()
	return tool.commit()
