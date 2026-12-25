class_name CasinoVowsFlowers
extends MultiMeshInstance3D
## A bunch of flowers that will never wilt: paper, silk or plastic, drawn all at once.

const KINDS: Array[String] = ["paper", "silk", "plastic"]
const COLORS: Array[Array] = [
	[Color("f7efe0"), Color("f2c9b8"), Color("e98b76"), Color("bfe3dc")],
	[Color("f4e3dc"), Color("e7a7ad"), Color("c8606f"), Color("f3e7c4")],
	[Color("ff6f86"), Color("ffd24a"), Color("ff9a3c"), Color("4fd0c8")],
]

static var _petals: ArrayMesh

var _paint: StandardMaterial3D
var _luck := RandomNumberGenerator.new()


## Flowers at these places, each facing its own way. `large` is a flower's width.
static func at(parent: Node3D, places: Array[Transform3D], kind := 0, large := 0.11) -> CasinoVowsFlowers:
	var made := CasinoVowsFlowers.new()
	made._fill(places, large)
	made.show_kind(kind)
	parent.add_child(made)
	return made


func show_kind(kind: int) -> void:
	_luck.seed = 11
	_paint.roughness = [0.95, 0.5, 0.12][kind]
	for i: int in multimesh.instance_count:
		var color: Color = COLORS[kind][_luck.randi() % 4]
		multimesh.set_instance_color(i, color if i % 4 != 3 else Color("2f7a4c").lerp(Color("7aa05a"), _luck.randf()))


func _fill(places: Array[Transform3D], large: float) -> void:
	if _petals == null:
		_petals = _build()
	_paint = StandardMaterial3D.new()
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _petals
	multimesh.instance_count = places.size()
	for i: int in places.size():
		multimesh.set_instance_transform(i, places[i] * Transform3D(Basis.from_scale(Vector3.ONE * large * (1.0 if i % 4 != 3 else 0.8)), Vector3.ZERO))
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Two rounds of cupped petals, one metre across, facing +Z.
static func _build() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in 2:
		var count := 6 - ring
		var far := 0.5 - ring * 0.2
		for i: int in count:
			var turn := TAU * i / count + ring * 0.5
			var way := Vector3(cos(turn), sin(turn), 0)
			var side := Vector3(-way.y, way.x, 0) * far * 0.6
			var root := Vector3(0, 0, 0.02 + ring * 0.05)
			var middle := way * far * 0.7 + Vector3(0, 0, 0.12 + ring * 0.12)
			var tip := way * far + Vector3(0, 0, 0.1 + ring * 0.2)
			for face: Array in [[root, middle - side, tip], [root, tip, middle + side]]:
				var normal := ((face[2] as Vector3) - (face[0] as Vector3)).cross((face[1] as Vector3) - (face[0] as Vector3)).normalized()
				if normal.z < 0.0: # The front of every petal faces out.
					face = [face[0], face[2], face[1]]
					normal = -normal
				for corner: Vector3 in face:
					tool.set_color(Color.WHITE if corner == tip else Color(0.94, 0.92, 0.9) if corner != root else Color(0.72, 0.62, 0.55))
					tool.set_normal(normal.lerp(way * 0.4 + Vector3(0, 0, 0.6), 0.5).normalized())
					tool.add_vertex(corner)
	return tool.commit()
