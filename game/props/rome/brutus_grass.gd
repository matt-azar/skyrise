extends Prop
## The orchard's grass: long by the walls and trees, short where people walk, and none
## on the path. Its origin is the orchard's northwest corner.

@export var wide := 12.0
@export var long := 12.6
## Places with no grass at all, as [x, z, radius].
@export var bare: Array = []
## Places with long grass round them, the same way.
@export var wild: Array = []

var size := Vector2.ZERO

const STEP := 0.88
const CHUNKS := 3
const KINDS: Array[String] = ["grass_long", "grass_mid", "grass_short"]


func _ready() -> void:
	size = Vector2(wide, long)
	var dice := RandomNumberGenerator.new()
	dice.seed = 15
	var spots: Dictionary[String, Array] = {}
	for row: int in floori(size.y / STEP):
		for column: int in floori(size.x / STEP):
			var at := Vector2((column + 0.5) * STEP + dice.randf_range(-0.1, 0.1), (row + 0.5) * STEP + dice.randf_range(-0.1, 0.1))
			var near := 9.0
			for circle: Array in bare:
				near = minf(near, at.distance_to(Vector2(circle[0], circle[1])) - float(circle[2]))
			if near < 0.15:
				continue
			var thick := minf(minf(at.x, size.x - at.x), size.y - at.y) < 1.0
			for circle: Array in wild:
				thick = thick or at.distance_to(Vector2(circle[0], circle[1])) < float(circle[2])
			var kind := 2 if near < 0.55 else 0 if thick else 1
			var chunk := "%d %d %d" % [kind, int(at.x / size.x * CHUNKS), int(at.y / size.y * CHUNKS)]
			var tall := dice.randf_range(0.8, 1.25)
			(spots.get_or_add(chunk, []) as Array).append(Transform3D(
					Basis(Vector3.UP, dice.randi_range(0, 3) * PI / 2.0 + dice.randf_range(-0.2, 0.2)).scaled(Vector3(1.07, tall, 1.07)), Vector3(at.x, 0, at.y)))
	for chunk: String in spots:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = RomeBrutusModels.mesh(KINDS[chunk.get_slice(" ", 0).to_int()])
		many.instance_count = spots[chunk].size()
		for i: int in many.instance_count:
			many.set_instance_transform(i, spots[chunk][i] as Transform3D)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = Flora.material(0.3)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)
