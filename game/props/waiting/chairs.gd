extends Prop
## Five molded chairs on a steel beam. They come in two colors, and over the
## years somebody has had to replace a few.

const ORANGE := Color("c9743a")
const TEAL := Color("3c8482")
const PITCH := 0.58

@export var seed := 0

static var _shell: ArrayMesh


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7400 + seed * 13
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = shell()
	many.instance_count = 5
	var teal := dice.randf() < 0.34
	for i: int in 5:
		var tilt := Basis.from_euler(Vector3(dice.randf_range(-0.012, 0.012), dice.randf_range(-0.02, 0.02), 0))
		many.set_instance_transform(i, Transform3D(tilt, Vector3((i - 2) * PITCH, 0, 0)))
		var tint := TEAL if teal != (dice.randf() < 0.1) else ORANGE
		if seed == 19 and i == 3: # Not from the same year.
			tint = Color("d8cdb0")
		many.set_instance_color(i, (tint * dice.randf_range(0.9, 1.04)).srgb_to_linear())
	var node := MultiMeshInstance3D.new()
	node.name = "Shells"
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	for child: Node in get_children():
		var seat := child as Seat
		if seat != null:
			seat.used.connect(_on_sat.bind(seat))


func _on_sat(_player: Player, seat: Seat) -> void:
	sound("creak", seat.position, -18.0, randf_range(1.1, 1.3))
	var bureau := WaitingBureau.of(self)
	if bureau != null:
		bureau.memory["seat"] = [global_position.x + (global_basis * seat.position).x, global_position.z + (global_basis * seat.position).z]
		bureau.memory["sat"] = int(bureau.memory.get("sat", 0)) + 1


## One chair: a sheet of plastic bent once and curled at its edges.
static func shell() -> ArrayMesh:
	if _shell != null:
		return _shell
	var bend: Array[Vector2] = [Vector2(0.235, 0.392), Vector2(0.226, 0.42), Vector2(0.19, 0.437), Vector2(0.1, 0.434), Vector2(0.0, 0.424), Vector2(-0.09, 0.424), Vector2(-0.15, 0.437),
		Vector2(-0.19, 0.468), Vector2(-0.212, 0.52), Vector2(-0.228, 0.6), Vector2(-0.244, 0.69), Vector2(-0.258, 0.77), Vector2(-0.266, 0.81), Vector2(-0.268, 0.826)]
	const ACROSS := 10
	var rows := bend.size()
	var top: Array[PackedVector3Array] = []
	for v: int in rows:
		var row := PackedVector3Array()
		var back := smoothstep(5.0, 9.0, float(v))
		var end := maxf(1.0 - v / 1.6, (v - rows + 2.6) / 1.6)
		var half := 0.25 - 0.045 * pow(maxf(end, 0.0), 2.0) - 0.02 * back
		for u: int in ACROSS + 1:
			var x := lerpf(-1.0, 1.0, float(u) / ACROSS)
			var curl := pow(absf(x), 3.0)
			row.append(Vector3(x * half, bend[v].y + curl * 0.028 * (1.0 - back), bend[v].x + curl * 0.05 * back))
		top.append(row)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for v: int in rows - 1:
		for u: int in ACROSS:
			var quad := [top[v][u], top[v][u + 1], top[v + 1][u + 1], top[v + 1][u]]
			for i: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(quad[i])
	tool.index()
	tool.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.4
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(material)
	_shell = tool.commit()
	return _shell
