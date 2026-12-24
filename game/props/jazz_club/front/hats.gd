class_name LullFrontHats
## Hats: their shapes, their names, and what it is like to wear one. A hat is written
## "fedora/gray/coral": its shape, its felt and its band. The brim is at the origin and the front is +Z.

## Outlines from the middle of the underside, out around the brim and up to the crown, and the stretch in x and z.
const SHAPES: Dictionary[String, Array] = {
	"fedora": [[[0.0, 0.004], [0.1, 0.0], [0.148, -0.006], [0.16, 0.004], [0.148, 0.004], [0.102, 0.006], [0.1, 0.03], [0.093, 0.085], [0.08, 0.118], [0.055, 0.126], [0.0, 0.124]], [0.92, 1.1], "fedora", 0.034],
	"homburg": [[[0.0, 0.004], [0.1, 0.0], [0.135, 0.002], [0.15, 0.018], [0.143, 0.02], [0.128, 0.008], [0.102, 0.006], [0.101, 0.04], [0.095, 0.1], [0.08, 0.126], [0.05, 0.132], [0.0, 0.13]], [0.9, 1.1], "homburg", 0.036],
	"porkpie": [[[0.0, 0.004], [0.1, 0.0], [0.132, 0.004], [0.14, 0.014], [0.132, 0.013], [0.102, 0.007], [0.1, 0.04], [0.098, 0.074], [0.092, 0.084], [0.082, 0.082], [0.076, 0.072], [0.0, 0.072]], [0.93, 1.08], "porkpie hat", 0.028],
	"bowler": [[[0.0, 0.004], [0.1, 0.0], [0.126, 0.004], [0.138, 0.018], [0.13, 0.019], [0.119, 0.009], [0.1, 0.007], [0.103, 0.045], [0.098, 0.085], [0.08, 0.115], [0.045, 0.133], [0.0, 0.138]], [0.92, 1.1], "bowler", 0.03],
	"boater": [[[0.0, 0.003], [0.1, 0.0], [0.156, 0.0], [0.158, 0.003], [0.156, 0.006], [0.1, 0.006], [0.1, 0.07], [0.096, 0.076], [0.0, 0.077]], [0.95, 1.06], "straw boater", 0.05],
	"topper": [[[0.0, 0.004], [0.095, 0.0], [0.122, 0.004], [0.134, 0.016], [0.126, 0.016], [0.115, 0.008], [0.096, 0.008], [0.094, 0.06], [0.1, 0.15], [0.099, 0.158], [0.0, 0.16]], [0.92, 1.1], "top hat", 0.03],
	"cloche": [[[0.0, 0.03], [0.09, 0.0], [0.122, -0.03], [0.128, -0.03], [0.118, -0.005], [0.108, 0.03], [0.1, 0.08], [0.08, 0.115], [0.045, 0.135], [0.0, 0.14]], [0.94, 1.04], "cloche", 0.03],
	"pillbox": [[[0.0, 0.004], [0.084, 0.0], [0.089, 0.004], [0.091, 0.05], [0.086, 0.058], [0.0, 0.06]], [1.0, 1.0], "pillbox", 0.018],
	"beret": [[[0.0, 0.004], [0.082, 0.0], [0.09, 0.01], [0.13, 0.03], [0.138, 0.042], [0.125, 0.055], [0.07, 0.064], [0.0, 0.066]], [1.0, 1.0], "beret", 0.012],
	"picture": [[[0.0, 0.004], [0.1, 0.0], [0.152, -0.014], [0.164, -0.012], [0.152, -0.008], [0.104, 0.008], [0.098, 0.05], [0.084, 0.072], [0.0, 0.08]], [1.0, 1.0], "wide-brimmed hat", 0.034],
}
const COLORS: Dictionary[String, String] = {
	"gray": "8b8b8a", "dove": "b9b6ae", "black": "1c1b1f", "navy": "222c4d", "brown": "5a3e2c", "tan": "a5855c", "green": "40523f", "coral": "c96a52", "cream": "ded0ae",
	"straw": "d3b071", "red": "8c2c2a", "blue": "4a6c9c", "copper": "a8623c", "plum": "4f3048", "white": "e9e3d5",
}

static var _felts: Dictionary[String, ArrayMesh] = {}
static var _materials: Dictionary[String, StandardMaterial3D] = {}
static var _bands: Dictionary[String, ArrayMesh] = {}


## "A gray fedora with a coral band"
static func title(id: String) -> String:
	var words := id.split("/")
	return "%s %s, %s band" % ["Dove gray" if words[1] == "dove" else words[1].capitalize(), SHAPES[words[0]][2], words[2]]


static func color(name: String) -> Color:
	return Color(COLORS[name])


## The felt, without color, so many can be drawn as one MultiMesh.
static func felt(shape: String) -> ArrayMesh:
	if not _felts.has(shape):
		_felts[shape] = _spin(shape, SHAPES[shape][0], 22)
	return _felts[shape]


static func band(shape: String) -> ArrayMesh:
	if not _bands.has(shape):
		var outline: Array = SHAPES[shape][0]
		var foot := Vector2.ZERO # Where the crown leaves the brim: the last point below 8 mm.
		for point: Array in outline.slice(3):
			if point[1] <= 0.0085 or (shape == "cloche" and point[1] < 0.0) or (shape == "beret" and point[1] < 0.02):
				foot = Vector2(point[0], point[1])
		if shape == "pillbox" or shape == "beret":
			foot = Vector2(0.0895 if shape == "pillbox" else 0.09, 0.006)
		var high: float = SHAPES[shape][3]
		var top := foot.x
		for i: int in range(3, outline.size() - 1):
			var a: Array = outline[i]
			var b: Array = outline[i + 1]
			if a[1] <= foot.y + high and b[1] >= foot.y + high:
				top = lerpf(a[0], b[0], (foot.y + high - a[1]) / maxf(b[1] - a[1], 0.0001))
				break
		var made := _spin(shape, [[foot.x + 0.0018, foot.y], [top + 0.0018, foot.y + high], [top - 0.001, foot.y + high + 0.001]], 22)
		_bands[shape] = made
	return _bands[shape]


static func _spin(shape: String, outline: Array, sides: int) -> ArrayMesh:
	var points := PackedVector2Array()
	for point: Array in outline:
		points.append(Vector2(point[0], point[1]))
	var stretch: Array = SHAPES[shape][1]
	var surface := Shapes.arrays_of(Shapes.lathe(points, null, sides, Vector2(stretch[0], stretch[1])))
	if shape == "fedora" or shape == "homburg":
		var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		for i: int in vertices.size():
			vertices[i] = _pinch(vertices[i], shape == "fedora")
		surface[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, _material(shape))
	return mesh


## The crease along the crown, and the two dents where fingers go.
static func _pinch(at: Vector3, dented: bool) -> Vector3:
	var up := smoothstep(0.05, 0.12, at.y)
	at.y -= up * 0.03 * exp(-pow(at.x / 0.03, 2.0)) * (1.0 if at.y > 0.09 else 0.0)
	if dented:
		var ahead := smoothstep(0.0, 0.09, at.z)
		at.x *= 1.0 - 0.42 * up * ahead
		at.y += up * ahead * -0.008
		if at.y < 0.01 and at.z > 0.1: # The brim is snapped down in front.
			at.y -= (at.z - 0.1) * 0.25
	return at


static func _material(shape: String) -> StandardMaterial3D:
	var id := "straw" if shape == "boater" else "silk" if shape == "topper" else "felt"
	if not _materials.has(id):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
		made.roughness = {"straw": 0.8, "silk": 0.3, "felt": 0.95}[id]
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[id] = made
	return _materials[id]


## Many hats drawn together, one draw call for each shape. Returns what shows or hides one: `call(i, shown)`.
static func crowd(root: Node3D, ids: Array[String], places: Array[Transform3D]) -> Callable:
	var of_shape: Dictionary[String, Array] = {}
	for i: int in ids.size():
		(of_shape.get_or_add(ids[i].get_slice("/", 0), []) as Array).append(i)
	var where: Dictionary[int, Array] = {}
	for shape: String in of_shape:
		var group: Array = of_shape[shape]
		for part: int in 2:
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.use_colors = true
			many.mesh = felt(shape) if part == 0 else band(shape)
			many.instance_count = group.size()
			for n: int in group.size():
				many.set_instance_transform(n, places[group[n]])
				many.set_instance_color(n, color(ids[group[n]].get_slice("/", 1 + part)))
				(where.get_or_add(group[n], []) as Array).append([many, n])
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			node.custom_aabb = AABB(Vector3(-4, 0, -1), Vector3(8, 3, 2))
			root.add_child(node)
	return func(i: int, shown: bool) -> void:
		for spot: Array in where[i]:
			(spot[0] as MultiMesh).set_instance_transform(spot[1], places[i] if shown else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), places[i].origin))


static func node(id: String) -> Node3D:
	var root := Node3D.new()
	var words := id.split("/")
	for part: int in 2:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = felt(words[0]) if part == 0 else band(words[0])
		many.instance_count = 1
		many.set_instance_transform(0, Transform3D.IDENTITY)
		many.set_instance_color(0, color(words[1 + part]))
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = many
		shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(shown)
	return root


## A hat to carry, which can be put on: from inside, only the front of the brim shows.
static func held(id: String) -> Held:
	var item := Held.new(&"jazz_hat", title(id), Vector3(0.3, 0.12, 0.32))
	item.data = {"hat": id}
	item.mass = 0.15
	var hat := node(id)
	item.add_child(hat)
	var hand := Transform3D(Basis.from_euler(Vector3(0.35, 0.5, 0)), Vector3(0.2, -0.32, -0.58))
	var worn := Transform3D(Basis.from_euler(Vector3(0.1, PI, 0)), Vector3(0, 0.115, -0.045))
	item.pose = hand
	item.verb = "Put on"
	item.on_use = func(player: Player) -> void:
		var on := item.pose != worn
		item.pose = worn if on else hand
		item.transform = item.pose
		item.verb = "Take off" if on else "Put on"
		Hands.of(player).describe()
		Sounds.play(player.camera, "jazz_front_fold", Vector3(0, 0, -0.2), -16.0, 1.5)
		if on:
			Captions.say(player, _fit(id))
	return item


static func _fit(id: String) -> String:
	match id.get_slice("/", 0):
		"fedora": return "It fits. You feel owed an explanation."
		"homburg": return "It fits. You feel like a bank."
		"porkpie": return "It fits. You feel like taking a solo."
		"bowler": return "It fits. You feel punctual."
		"boater": return "It fits. You feel like a quartet."
		"topper": return "It fits. You feel slightly overdressed for the time."
		"cloche": return "It fits. It is 1928 again, from the ears up."
		"pillbox": return "It fits, at an angle. It is meant to."
		"beret": return "It fits. You have opinions about tempo."
	return "It fits. Nobody will see past you."
