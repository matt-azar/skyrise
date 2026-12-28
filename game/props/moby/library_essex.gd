extends Prop
## A builder's half-model of the Essex on a board: only one side of her,
## as builders made them.

## Her lines at each station: where, the keel, the deck and her half beam.
const STATIONS: Array[Array] = [[-0.75, 0.03, 0.175, 0.07], [-0.66, -0.055, 0.155, 0.112], [-0.52, -0.11, 0.137, 0.14], [-0.34, -0.14, 0.122, 0.157],
	[-0.14, -0.153, 0.114, 0.165], [0.06, -0.156, 0.112, 0.166], [0.24, -0.152, 0.115, 0.161], [0.42, -0.142, 0.124, 0.14], [0.56, -0.128, 0.136, 0.108],
	[0.66, -0.108, 0.15, 0.066], [0.72, -0.085, 0.162, 0.033], [0.75, -0.06, 0.17, 0.006]]
## The lifts she is built up from, keel to rail: two woods by turns.
const LIFTS: Array[float] = [-0.16, -0.125, -0.092, -0.06, -0.028, 0.004, 0.036, 0.068, 0.1, 0.18]
const PROUD := 0.025 # The board's face


func _ready() -> void:
	var woods: Array[String] = ["#7a5a3a r0.4", "#4e3421 r0.4"]
	var tools: Array[SurfaceTool] = []
	for wood: String in woods:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(wood))
		tools.append(tool)
	for k: int in LIFTS.size() - 1:
		for i: int in STATIONS.size() - 1:
			_face(tools[k % 2], _skin(i, LIFTS[k]), _skin(i + 1, LIFTS[k]), _skin(i + 1, LIFTS[k + 1]), _skin(i, LIFTS[k + 1]))
	for i: int in STATIONS.size() - 1: # The deck
		var here: Vector3 = _skin(i, 1.0)
		var next: Vector3 = _skin(i + 1, 1.0)
		_face(tools[0], here, next, Vector3(next.x, next.y, PROUD), Vector3(here.x, here.y, PROUD))
	var hull := ArrayMesh.new()
	for tool: SurfaceTool in tools:
		tool.generate_normals()
		tool.commit(hull)
	part(hull, Vector3.ZERO)
	var keel := PackedVector3Array()
	var rail := PackedVector3Array()
	for i: int in STATIONS.size():
		keel.append(Vector3(STATIONS[i][0], STATIONS[i][1], PROUD + 0.01))
		rail.append(_skin(i, 1.0))
	keel.append(Vector3(0.765, 0.175, PROUD + 0.01)) # Her stem
	part(Shapes.tube(keel, 0.01, Blocks.material("#2c1d12 r0.5"), 6), Vector3.ZERO)
	part(Shapes.tube(rail, 0.006, Blocks.material("#d8caa6 r0.6"), 6), Vector3.ZERO)
	handle("Look at the half-model", Vector3(1.9, 0.75, 0.25), Vector3(0, 0.08, 0.1), func(_player: Player) -> void:
		sound("moby_library_ivory", Vector3.ZERO, -16.0, 0.6)
		Captions.say(self, "The whaleship Essex, of Nantucket, built in 1799."))


## The point of her planking at a station and a height.
func _skin(i: int, height: float) -> Vector3:
	var keel: float = STATIONS[i][1]
	var deck: float = STATIONS[i][2]
	var y := clampf(height, keel, deck)
	var turn := lerpf(keel, deck, 0.6) # Below this she rounds in to the keel
	var wide := 1.0
	if y < turn:
		wide = pow(maxf(0.0, 1.0 - pow((turn - y) / (turn - keel), 2.2)), 1.0 / 2.2)
	else:
		wide = 1.0 - 0.1 * pow((y - turn) / (deck - turn), 2.0)
	return Vector3(STATIONS[i][0], y, PROUD + float(STATIONS[i][3]) * wide)


func _face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for corners: Array[Vector3] in [[a, c, b], [a, d, c]] as Array[Array]:
		if (corners[1] - corners[0]).cross(corners[2] - corners[0]).length_squared() < 1e-12:
			continue
		for corner: Vector3 in corners:
			tool.add_vertex(corner)
