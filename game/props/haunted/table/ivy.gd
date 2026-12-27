class_name HauntedIvy
extends Prop
## Ivy on wires, trained into a word as a display for funerals.

const WORD := "REST"
const HIGH := 0.8
## Strokes of each letter on a grid 4 wide and 6 high.
const LETTERS: Dictionary[String, Array] = {
	"R": [[0, 0, 0, 6, 3, 6, 4, 5, 4, 4, 3, 3, 0, 3], [2, 3, 4, 0]], "E": [[4, 6, 0, 6, 0, 0, 4, 0], [0, 3, 3, 3]], "S": [[4, 5, 3, 6, 1, 6, 0, 5, 0, 4, 4, 2, 4, 1, 3, 0, 1, 0, 0, 1]], "T": [[0, 6, 4, 6], [2, 6, 2, 0]],
}

var _leaves: MultiMeshInstance3D
var _stems: MeshInstance3D


func _ready() -> void:
	_stems = part(null, Vector3.ZERO)
	_leaves = MultiMeshInstance3D.new()
	_leaves.multimesh = MultiMesh.new()
	_leaves.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_leaves.multimesh.use_colors = true
	var green := StandardMaterial3D.new()
	green.vertex_color_use_as_albedo = true
	green.roughness = 0.6
	green.cull_mode = BaseMaterial3D.CULL_DISABLED
	var outline := PackedVector2Array([Vector2(0, -0.035), Vector2(0.03, -0.022), Vector2(0.042, 0.004), Vector2(0.022, 0.01), Vector2(0.0, 0.05), Vector2(-0.022, 0.01), Vector2(-0.042, 0.004), Vector2(-0.03, -0.022)])
	_leaves.multimesh.mesh = HauntedShapes.prism(outline, 0.002, green)
	add_child(_leaves)
	handle("Read the ivy", Vector3(2.9, 1.0, 0.12), Vector3(0, 0, 0.05), func(_by: Player) -> void:
		sound("greenhouse_leaves", Vector3.ZERO, -14.0)
		Captions.say(self, "The ivy is tied to wires that spell REST."))
	_grow()


func _grow() -> void:
	var text := WORD
	var unit := HIGH / 6.0
	var wide := text.length() * 5.4 * unit - 1.4 * unit
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var spots: Array[Transform3D] = []
	var tool := SurfaceTool.new()
	for i: int in text.length():
		var left := Vector2(-wide / 2.0 + i * 5.4 * unit, -3.0 * unit)
		for stroke: Array in LETTERS[text[i]]:
			var path := PackedVector3Array()
			for k: int in range(0, stroke.size(), 2):
				var at := left + Vector2(stroke[k], stroke[k + 1]) * unit
				path.append(Vector3(at.x, at.y, 0.016))
			tool.append_from(Shapes.loose(HauntedShapes.tube(path, 0.007, null, 5)), 0, Transform3D.IDENTITY)
			for k: int in path.size() - 1:
				var steps := ceili(path[k].distance_to(path[k + 1]) / 0.012)
				for n: int in steps:
					_leaf(spots, dice, path[k].lerp(path[k + 1], float(n) / steps), 0.017, 0.85)
	for i: int in 90: # And loose strands above and below.
		var x := dice.randf_range(-wide * 0.62, wide * 0.62)
		_leaf(spots, dice, Vector3(x, (0.62 + 0.08 * sin(x * 4.0)) * (1.0 if i % 2 else -1.0), 0.016), 0.05, 0.8)
	tool.set_material(Blocks.material("#3a2c1c r1"))
	_stems.mesh = tool.commit()
	_leaves.multimesh.instance_count = 0
	_leaves.multimesh.instance_count = spots.size()
	for i: int in spots.size():
		_leaves.multimesh.set_instance_transform(i, spots[i])
		_leaves.multimesh.set_instance_color(i, Color("#55743c").lerp(Color("#96a45a"), dice.randf()).darkened(dice.randf() * 0.35))
	_leaves.custom_aabb = AABB(Vector3(-2, -1, -0.1), Vector3(4, 2, 0.4))


func _leaf(spots: Array[Transform3D], dice: RandomNumberGenerator, at: Vector3, spread: float, size: float) -> void:
	var turn := Basis.from_euler(Vector3(dice.randf_range(-0.7, 0.3), dice.randf_range(-0.6, 0.6), dice.randf_range(-PI, PI)))
	spots.append(Transform3D(turn.scaled(Vector3.ONE * size * dice.randf_range(0.7, 1.25)), at + Vector3(dice.randfn(0.0, spread * 0.6), dice.randfn(0.0, spread * 0.6), dice.randf_range(0.004, 0.035))))
