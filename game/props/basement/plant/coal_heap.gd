extends Prop
## A heap of coal, rough enough to climb. A shovel takes some, and so does a hand.

const FINE := 0.42 # Meters between points.

@export var size := Vector3(6, 2, 6)
@export var shape_seed := 1


func _ready() -> void:
	var rough := FastNoiseLite.new()
	rough.seed = shape_seed
	rough.frequency = 0.33
	var across := maxi(ceili(size.x / FINE), 4)
	var along := maxi(ceili(size.z / FINE), 4)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("plant_coal"))
	var rows: Array[PackedVector3Array] = []
	var hull := PackedVector3Array()
	for i: int in across + 1:
		var row := PackedVector3Array()
		for j: int in along + 1:
			var at := Vector2(i / float(across) * 2.0 - 1.0, j / float(along) * 2.0 - 1.0)
			var edge := clampf(1.0 - pow(pow(absf(at.x), 2.6) + pow(absf(at.y), 2.6), 1.0 / 2.6), 0.0, 1.0)
			var high := size.y * minf(edge * 1.25, 1.0) * (0.86 + 0.24 * rough.get_noise_2d(at.x * size.x, at.y * size.z))
			var point := Vector3(at.x * size.x / 2.0, high + rough.get_noise_2d(i * 9.0, j * 9.0) * 0.12 * signf(edge) - 0.04, at.y * size.z / 2.0)
			row.append(point)
			if (i + j) % 3 == 0:
				hull.append(point + Vector3.UP * 0.05)
		rows.append(row)
	for i: int in across:
		for j: int in along:
			for corner: Vector3 in [rows[i][j], rows[i + 1][j], rows[i][j + 1], rows[i][j + 1], rows[i + 1][j], rows[i + 1][j + 1]]:
				tool.add_vertex(corner)
	tool.index()
	tool.generate_normals()
	var mesh := tool.commit()
	part(mesh, Vector3.ZERO)
	var solid := CollisionShape3D.new()
	solid.shape = mesh.create_trimesh_shape()
	(solid.shape as ConcavePolygonShape3D).backface_collision = true
	add_child(solid)
	var grab := Interactable.new()
	grab.prompt = "Take some coal"
	var shape := CollisionShape3D.new()
	var outline := ConvexPolygonShape3D.new()
	outline.points = hull
	shape.shape = outline
	grab.add_child(shape)
	grab.used.connect(_on_used)
	add_child(grab)


func _on_used(player: Player) -> void:
	var hands := Hands.of(player)
	var at := to_local(player.global_position) + Vector3.UP
	if hands.item is PlantShovel:
		(hands.item as PlantShovel).fill(true)
		sound("plant_shovel", at, -3.0, randf_range(0.93, 1.07))
		return
	var lump := Held.new(&"plant_coal", "Lump of coal", Vector3.ONE * 0.12)
	var made := BowlingAssembly.new()
	made.ball(Vector3(0.13, 0.1, 0.11), Vector3(0, 0.05, 0), "#121214 r0.25", Vector3(20, 40, 0), 6)
	made.box(Vector3(0.07, 0.07, 0.07), Vector3(0.02, 0.06, 0.01), "#17171a r0.2", Vector3(40, 30, 20))
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	lump.add_child(node)
	hands.take(lump)
	sound("plant_shovel", at, -14.0, 1.5)
