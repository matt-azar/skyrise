class_name RestPastryShowpiece
## Finished things of pulled and blown sugar: {"kind": "rose", "parts": [0.8, ...],
## "shine": 0.9}. Each part is how long that petal or feather was pulled, so no two are alike.

const NAMES: Dictionary[String, String] = {"rose": "Sugar rose", "swan": "Sugar swan", "bubble": "Sugar bubble"}
const NEEDS: Dictionary[String, int] = {"rose": 9, "swan": 7, "bubble": 1}

static var _petals: Dictionary[String, Mesh] = {}


static func held(data: Dictionary) -> Held:
	var made := Held.new("sugar_piece", NAMES[data.kind], Vector3(0.16, 0.16, 0.16))
	made.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.12, -0.3, -0.5))
	made.data = data.duplicate(true)
	made.verb = "Lick it"
	made.on_use = func(_player: Player) -> void:
		Captions.say(made, ["Sweet, and very fragile.", "You should not. You did.", "It tastes the way it shines."].pick_random())
	draw(made, made.data)
	return made


static func draw(root: Node3D, data: Dictionary) -> Node3D:
	var made := Node3D.new()
	root.add_child(made)
	var parts: Array = data.get("parts", [])
	var shine := clampf(float(data.get("shine", 1.0)), 0.0, 1.0)
	match String(data.kind):
		"rose":
			_rose(made, parts, shine)
		"swan":
			_swan(made, parts, shine)
		"bubble":
			_bubble(made, float(parts[0]) if not parts.is_empty() else 0.1, shine)
	Blocks.light_from_probes(made)
	return made


## Dull sugar is only sugar. Pulled well, it shines like satin.
static func _satin(color: String, shine: float) -> String:
	return "%s r%.2f m%.2f" % [color, lerpf(0.6, 0.16, shine), lerpf(0.0, 0.3, shine)]


static func _rose(root: Node3D, parts: Array, shine: float) -> void:
	var pink := _satin("#eba7a4", shine)
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.004), Vector2(0.01, 0.012), Vector2(0.006, 0.03), Vector2(0, 0.03)]), Blocks.material(_satin("#8fc0a8", shine)), 14), Transform3D.IDENTITY)
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0, 0.024), Vector2(0.012, 0.03), Vector2(0.013, 0.05), Vector2(0.004, 0.066), Vector2(0, 0.067)]), Blocks.material(pink), 12), Transform3D.IDENTITY)
	for i: int in parts.size():
		if i >= 8: # The last one is the leaf.
			var leaf := Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 1.35)
			_add(root, _petal(0.05, 0.05 + 0.05 * float(parts[i]), 0.2, _satin("#8fc0a8", shine)), Transform3D(leaf, leaf * Vector3(0, 0.02, 0) + Vector3(0, 0.014, 0)))
			continue
		var ring := 0 if i < 3 else 1
		var way := i * 2.4
		var tall := 0.045 + 0.028 * float(parts[i])
		var basis := Basis(Vector3.UP, way) * Basis(Vector3.RIGHT, 0.2 + 0.075 * i)
		_add(root, _petal(0.05 + 0.007 * i, tall, 0.55 - 0.03 * i, pink), Transform3D(basis, basis.z * (0.007 + 0.0035 * i) * 1.0 + Vector3(0, 0.026 - 0.002 * i - 0.003 * ring, 0)))


static func _swan(root: Node3D, parts: Array, shine: float) -> void:
	var white := _satin("#f4ece4", shine)
	_add(root, Shapes.sphere(Vector3(0.13, 0.055, 0.075), Blocks.material(white), 20), Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)))
	_add(root, Shapes.sphere(Vector3(0.17, 0.006, 0.11), Blocks.material(_satin("#8fc7cf", shine)), 20), Transform3D(Basis.IDENTITY, Vector3(0, 0.003, 0))) # Water.
	_add(root, _petal(0.04, 0.05, 0.4, white), Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, 0.7), Vector3(-0.05, 0.035, 0)))
	if parts.is_empty():
		return
	var tall := 0.05 + 0.055 * float(parts[0])
	var path := PackedVector3Array()
	for i: int in 15: # The curve of a neck.
		var t := i / 14.0
		path.append(Vector3(0.052 + 0.032 * sin(t * PI * 1.0) - 0.034 * t * t + 0.045 * pow(t, 6.0), 0.036 + tall * 1.35 * sin(t * PI * 0.56) - 0.012 * pow(t, 8.0), 0))
	_add(root, Shapes.tube(path, 0.0085, Blocks.material(white), 10), Transform3D.IDENTITY)
	var head := path[14]
	_add(root, Shapes.sphere(Vector3(0.03, 0.02, 0.02), Blocks.material(white), 14), Transform3D(Basis(Vector3.BACK, -0.35), head + Vector3(0.006, 0, 0)))
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0.006, 0), Vector2(0.004, 0.012), Vector2(0, 0.02)]), Blocks.material(_satin("#e08a3a", shine)), 8), Transform3D(Basis(Vector3.BACK, -PI / 2.0 - 0.35), head + Vector3(0.018, -0.005, 0)))
	for side: float in [-1.0, 1.0]:
		_add(root, Shapes.sphere(Vector3.ONE * 0.0035, Blocks.material("#1d1a18 r0.3"), 6), Transform3D(Basis.IDENTITY, head + Vector3(0.011, 0.003, side * 0.0085)))
	for i: int in range(1, parts.size()): # Feathers, one side and then the other.
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := (i - 1) / 2
		var basis := Basis(Vector3.RIGHT, side * (0.32 + 0.14 * row)) * Basis(Vector3.BACK, 0.35 + 0.33 * row) * Basis(Vector3.UP, PI / 2.0 * -side)
		_add(root, _petal(0.045, 0.055 + 0.045 * float(parts[i]), 0.25, white), Transform3D(basis, Vector3(0.026 - 0.02 * row, 0.03, side * 0.028)))


static func _bubble(root: Node3D, size: float, shine: float) -> void:
	var across := 0.05 + 0.085 * size
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.006), Vector2(0.012, 0.014), Vector2(0.008, 0.022), Vector2(0, 0.022)]), Blocks.material(_satin("#f0d2a0", shine)), 16), Transform3D.IDENTITY)
	_add(root, Shapes.sphere(Vector3.ONE * across, Blocks.material("#f7d9c4 r%.2f m0.1 a%.2f" % [lerpf(0.3, 0.03, shine), lerpf(0.75, 0.32, clampf(size, 0.0, 1.0))]), 28), Transform3D(Basis.IDENTITY, Vector3(0, 0.018 + across / 2.0, 0)))
	_add(root, Shapes.sphere(Vector3(across * 0.16, across * 0.24, 0.002), Blocks.material("#ffffff r0.1 g0.6 a0.6"), 10), Transform3D(Basis.from_euler(Vector3(-0.5, 0.6, 0.3)), Vector3(across * 0.24, 0.018 + across * 0.74, across * 0.34)))


## A curved petal that stands on its foot: `cup` bends it round its middle. Seen from both sides.
static func _petal(wide: float, tall: float, cup: float, paint: String) -> Mesh:
	var key := "%.3f %.3f %.2f %s" % [wide, tall, cup, paint]
	if _petals.has(key):
		return _petals[key]
	const ACROSS := 6
	const UP := 6
	var points: Array[Vector3] = []
	for j: int in UP + 1:
		var v := float(j) / UP
		var half := wide * 0.5 * sin(PI * minf(0.12 + v * 0.8, 1.0)) * (1.0 if v < 0.75 else 1.0 - (v - 0.75) * 0.8)
		for i: int in ACROSS + 1:
			var u := float(i) / ACROSS * 2.0 - 1.0
			var lip := tall * 0.18 * maxf(v - 0.72, 0.0) / 0.28 # The edge rolls out.
			points.append(Vector3(u * half, tall * v - tall * 0.12 * u * u * v, cup * wide * (0.45 * sin(v * PI * 0.8) - u * u * 0.8 * sin(v * PI * 0.5 + 0.3)) + lip))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		for j: int in UP:
			for i: int in ACROSS:
				var a := j * (ACROSS + 1) + i
				var quad: Array[int] = [a, a + 1, a + ACROSS + 2, a, a + ACROSS + 2, a + ACROSS + 1]
				if side > 0.0:
					quad.reverse()
				for k: int in quad:
					var at := points[k]
					var x := k % (ACROSS + 1)
					var y := k / (ACROSS + 1)
					var along := points[y * (ACROSS + 1) + mini(x + 1, ACROSS)] - points[y * (ACROSS + 1) + maxi(x - 1, 0)]
					var rise := points[mini(y + 1, UP) * (ACROSS + 1) + x] - points[maxi(y - 1, 0) * (ACROSS + 1) + x]
					var normal := along.cross(rise).normalized() * side
					tool.set_normal(normal)
					tool.add_vertex(at + normal * 0.0006)
	tool.set_material(Blocks.material(paint))
	_petals[key] = tool.commit()
	return _petals[key]


static func _add(root: Node3D, mesh: Mesh, where: Transform3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = where
	root.add_child(node)
	return node
