extends SceneTree
## Works out where the foam of the model volcano runs, and writes it as a mesh.
##
##   godot --headless --path . --script res://tools/school/eruption.gd
##
## Drops leave the crater and roll down the real surface of the model. Where they
## pass becomes how thick the foam lies there and when it arrives.
## game/props/school/eruption.gdshader reads that from the points of the mesh:
## CUSTOM0 is thickness in meters, arrival from 0 to 1, how much it is crater, and
## how much it is tray. CUSTOM1 is the way the thick foam faces.

const MODEL := "res://art/models/school_machines/volcano.glb"
const OUT := "res://art/models/school_machines/eruption.res"
const AROUND := 160
const RIM := 0.052
const FOOT := 0.236
const EDGE := 0.287
const DROPS := 5200

var _solid: TriangleMesh
var _rows: Array[float] = []
var _high := PackedFloat32Array()


func _initialize() -> void:
	seed(9)
	_read_model()
	for i: int in 12:
		_rows.append(RIM * i / 12.0)
	for i: int in 48:
		_rows.append(lerpf(RIM, FOOT, i / 48.0))
	for i: int in 15:
		_rows.append(lerpf(FOOT, EDGE, i / 14.0))
	for r: float in _rows:
		for a: int in AROUND:
			_high.append(_height(_spot(a, r)))
	var wet := _run()
	_write(wet[0], wet[1])
	quit()


func _read_model() -> void:
	var scene := (load(MODEL) as PackedScene).instantiate()
	var faces := PackedVector3Array()
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		faces.append_array((node as MeshInstance3D).mesh.get_faces())
	scene.free()
	_solid = TriangleMesh.new()
	_solid.create_from_faces(faces)


func _spot(a: int, r: float) -> Vector2:
	return Vector2.from_angle(TAU * a / AROUND) * r


func _height(at: Vector2) -> float:
	var hit := _solid.intersect_ray(Vector3(at.x, 0.6, at.y), Vector3.DOWN)
	var y: float = (hit.position as Vector3).y if not hit.is_empty() else 0.02
	return minf(y, 0.03) if at.length() > 0.25 else y # Not onto the trees.


## The height from the grid, smoothly.
func _ground(at: Vector2) -> float:
	return _read(_high, at)


func _row_of(r: float) -> float:
	if r < RIM:
		return r / RIM * 12.0
	if r < FOOT:
		return 12.0 + (r - RIM) / (FOOT - RIM) * 48.0
	return minf(60.0 + (r - FOOT) / (EDGE - FOOT) * 14.0, _rows.size() - 1.001)


func _read(grid: PackedFloat32Array, at: Vector2) -> float:
	var row := _row_of(at.length())
	var turn := fposmod(at.angle() / TAU, 1.0) * AROUND
	var i := int(row)
	var a := int(turn) % AROUND
	var b := (a + 1) % AROUND
	var u := turn - floorf(turn)
	return lerpf(lerpf(grid[i * AROUND + a], grid[i * AROUND + b], u), lerpf(grid[(i + 1) * AROUND + a], grid[(i + 1) * AROUND + b], u), row - i)


func _run() -> Array[PackedFloat32Array]:
	var deep := PackedFloat32Array()
	deep.resize(_high.size())
	var when := PackedFloat32Array()
	when.resize(_high.size())
	when.fill(1000.0)
	var wander := FastNoiseLite.new()
	wander.seed = 4
	wander.frequency = 1.0
	# The mouths where it spills over, with how much goes there and how late.
	var mouths: Array[Vector3] = [Vector3(1.35, 1.0, 0.0), Vector3(2.35, 0.55, 0.5), Vector3(0.35, 0.7, 0.25), Vector3(3.5, 0.6, 0.35), Vector3(4.55, 0.75, 0.15), Vector3(5.5, 0.45, 0.6), Vector3(1.8, 0.35, 0.9)]
	var whole := 0.0
	for mouth: Vector3 in mouths:
		whole += mouth.y
	for i: int in DROPS:
		var pick := randf() * whole
		var mouth := mouths[0]
		for one: Vector3 in mouths:
			mouth = one
			pick -= one.y
			if pick <= 0.0:
				break
		var at := Vector2.from_angle(mouth.x + randfn(0.0, 0.3)) * RIM * 0.9
		var speed := at.normalized() * 0.04
		var time := mouth.z + absf(randfn(0.0, 0.12))
		var own := randfn(0.0, 0.35) # Its own mind about the way, so that streams have a width.
		var drift := randfn(0.0, 0.16)
		var rest := FOOT + absf(randfn(0.014, 0.018)) * (0.6 + mouth.y) # Where on the tray it stops.
		for step: int in 1600:
			const STEP := 0.01
			const D := 0.006
			var slope := Vector2(_ground(at + Vector2(D, 0)) - _ground(at - Vector2(D, 0)), _ground(at + Vector2(0, D)) - _ground(at - Vector2(0, D))) / (2.0 * D)
			var out := at.normalized()
			var side := out.orthogonal()
			# Sideways it feels the dents more than the fall, or everything would run straight.
			var pull := -slope.dot(out) * 0.16 * out - slope.dot(side) * 0.75 * side
			pull += side * wander.get_noise_3d(at.x * 26.0, at.y * 26.0, mouth.x * 9.0 + own) * 0.7
			if at.length() < RIM * 1.15:
				pull = out * 0.2
			elif at.length() > FOOT:
				pull = out * 0.06 + side * drift + Vector2(randfn(0, 1), randfn(0, 1)) * 0.6
			speed += pull * STEP
			speed *= 0.93 if at.length() < FOOT else 0.9
			speed = speed.limit_length(0.11)
			at += speed * STEP * 2.2
			time += STEP
			if at.length() >= minf(rest, EDGE - 0.004) or step == 1599:
				_drop(deep, when, at, time, 4.0)
				break
			_drop(deep, when, at, time, minf(speed.length() * STEP * 2.2 / 0.0025, 1.0))
	for turn: int in 3:
		deep = _soften(deep)
	var last := 0.0
	for i: int in when.size():
		if when[i] < 999.0:
			last = maxf(last, when[i])
	# Ground nobody reached takes the time of the nearest that was.
	for turn: int in 60:
		var next := when.duplicate()
		for i: int in when.size():
			if when[i] > 999.0:
				var near := 1000.0
				for other: int in _beside(i):
					near = minf(near, when[other])
				if near < 999.0:
					next[i] = near + 0.02
		when = next
	for i: int in when.size():
		when[i] = minf(when[i], last)
	for turn: int in 4:
		when = _soften(when)
	print("the last drop stops after %.2f" % last)
	return [deep, when]


func _drop(deep: PackedFloat32Array, when: PackedFloat32Array, at: Vector2, time: float, amount: float) -> void:
	var i := roundi(_row_of(at.length())) * AROUND + roundi(fposmod(at.angle() / TAU, 1.0) * AROUND) % AROUND
	deep[i] += amount / maxf(at.length(), 0.02) # Cells are smaller near the middle.
	when[i] = minf(when[i], time)


func _beside(i: int) -> Array[int]:
	var row := i / AROUND
	var a := i % AROUND
	var found: Array[int] = [row * AROUND + (a + 1) % AROUND, row * AROUND + (a + AROUND - 1) % AROUND]
	if row > 0:
		found.append(i - AROUND)
	if row < _rows.size() - 1:
		found.append(i + AROUND)
	return found


func _soften(grid: PackedFloat32Array) -> PackedFloat32Array:
	var next := grid.duplicate()
	for i: int in grid.size():
		var sum := grid[i] * 2.0
		var others := _beside(i)
		for other: int in others:
			sum += grid[other]
		next[i] = sum / (2.0 + others.size())
	return next


func _write(deep: PackedFloat32Array, when: PackedFloat32Array) -> void:
	var points := PackedVector3Array()
	for row: int in _rows.size():
		for a: int in AROUND:
			var at := _spot(a, _rows[row])
			points.append(Vector3(at.x, _high[row * AROUND + a], at.y))
	var order := PackedInt32Array()
	for row: int in _rows.size() - 1:
		for a: int in AROUND:
			var b := (a + 1) % AROUND
			var i := row * AROUND
			order.append_array([i + a, i + AROUND + a, i + AROUND + b])
			if row > 0:
				order.append_array([i + a, i + AROUND + b, i + b])
	var faces := _normals(points, order)
	var most := 0.0
	for i: int in range(18 * AROUND, 58 * AROUND):
		most = maxf(most, deep[i])
	var first := 1000.0
	var last := 0.0
	for i: int in when.size():
		first = minf(first, when[i])
		last = maxf(last, when[i])
	var custom := PackedFloat32Array()
	var thick := PackedVector3Array()
	var covered := 0
	for i: int in points.size():
		var r := _rows[i / AROUND]
		var crater := 1.0 - smoothstep(RIM * 0.86, RIM * 1.12, r)
		var tray := smoothstep(FOOT - 0.012, FOOT + 0.008, r)
		var brim := 1.0 - smoothstep(EDGE - 0.012, EDGE, r)
		var how := pow(clampf(deep[i] / most, 0.0, 1.0), 0.36)
		how = smoothstep(0.2, 0.9, how) * lerpf(0.0155, 0.0125, tray) * brim
		how = maxf(how, crater * 0.022)
		covered += int(how > 0.001 and crater < 0.5)
		custom.append_array([how, clampf(inverse_lerp(first, last, when[i]) * (1.0 - crater), 0.0, 1.0), crater, tray])
		thick.append(points[i] + faces[i].lerp(Vector3.UP, crater) * how)
	var full := _normals(thick, order)
	var second := PackedFloat32Array()
	for normal: Vector3 in full:
		second.append_array([normal.x, normal.y, normal.z])
	print("most %.1f" % most)
	print("%d of %d points under foam" % [covered, points.size()])
	_look(custom)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = faces
	arrays[Mesh.ARRAY_CUSTOM0] = custom
	arrays[Mesh.ARRAY_CUSTOM1] = second
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	mesh.custom_aabb = AABB(Vector3(-0.3, 0, -0.3), Vector3(0.6, 0.45, 0.6))
	print("written: ", error_string(ResourceSaver.save(mesh, OUT, ResourceSaver.FLAG_COMPRESS)))


## With `-- --look=FILE.png`, a picture from above: brighter is thicker, and bluer is later.
func _look(custom: PackedFloat32Array) -> void:
	for word: String in OS.get_cmdline_user_args():
		if not word.begins_with("--look="):
			continue
		var how := PackedFloat32Array()
		var when := PackedFloat32Array()
		for i: int in range(0, custom.size(), 4):
			how.append(custom[i])
			when.append(custom[i + 1])
		var picture := Image.create_empty(480, 480, false, Image.FORMAT_RGB8)
		for x: int in 480:
			for y: int in 480:
				var at := Vector2(x - 240, y - 240) / 240.0 * 0.3
				if at.length() < EDGE:
					var light := _read(how, at) / 0.0155
					picture.set_pixel(x, y, Color(light, light * 0.6 + 0.1 * float(at.length() < FOOT), light * _read(when, at)))
		picture.save_png(word.trim_prefix("--look="))


func _normals(points: PackedVector3Array, order: PackedInt32Array) -> PackedVector3Array:
	var made := PackedVector3Array()
	made.resize(points.size())
	for i: int in range(0, order.size(), 3):
		var a := points[order[i]]
		var way := (points[order[i + 2]] - a).cross(points[order[i + 1]] - a)
		for k: int in 3:
			made[order[i + k]] += way
	for a: int in range(1, AROUND): # The middle is one point many times.
		made[0] += made[a]
	for a: int in range(1, AROUND):
		made[a] = made[0]
	for i: int in made.size():
		made[i] = made[i].normalized() if made[i].length_squared() > 0.0 else Vector3.UP
	return made
