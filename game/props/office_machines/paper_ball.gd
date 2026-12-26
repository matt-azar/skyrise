class_name PaperBall
extends Held
## A crumpled sheet. F throws it, and PaperBin counts the ones that go in.

const RADIUS := 0.036
const SPEED := 6.2
const LIFT := 1.9
const GIVE_UP := 6.0 # Seconds before a throw stops counting.


func _init() -> void:
	super(&"paper_ball", "Crumpled paper", Vector3.ONE * RADIUS * 1.7)
	verb = "Throw"
	own_throw = true
	mass = 0.05
	on_use = _throw
	OfficeItems.add(self, mesh(randi() % 3), OfficeItems.at(0, RADIUS, 0, randf() * TAU))


## A ball of creases: a sphere whose corners are pushed in and out, with flat faces.
static func mesh(which: int) -> Mesh:
	return OfficeItems.shared("paper_ball_%d" % which, func() -> Mesh:
		var dice := RandomNumberGenerator.new()
		dice.seed = 40 + which
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		tool.set_material(Blocks.material("#f1efe8 r0.85"))
		var rows := 8
		var turns := 11
		var points: Array[PackedVector3Array] = []
		for row: int in rows + 1:
			var ring := PackedVector3Array()
			for turn: int in turns:
				var up := PI * row / rows - PI / 2.0
				var angle := TAU * (turn + 0.5 * (row % 2)) / turns
				var way := Vector3(cos(up) * sin(angle), sin(up), cos(up) * cos(angle))
				ring.append(way * RADIUS * (dice.randf_range(0.76, 1.08) if row > 0 and row < rows else 0.85))
			points.append(ring)
		for row: int in rows:
			for turn: int in turns:
				var next := (turn + 1) % turns
				for corner: Vector3 in [points[row][turn], points[row + 1][turn], points[row][next],
						points[row][next], points[row + 1][turn], points[row + 1][next]]:
					tool.add_vertex(corner)
		tool.generate_normals()
		return tool.commit())


func _throw(player: Player) -> void:
	var hands := Hands.of(player)
	var floors := player.get_tree().root.find_children("*", "FloorManager", true, false)
	if floors.is_empty() or (floors[0] as FloorManager).floor_root == null:
		return
	var ahead := -player.camera.global_basis.z
	var from := player.camera.global_position
	var start := from + ahead * 0.4 + Vector3.DOWN * 0.08
	var hit := player.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, start, 1, [player.get_rid()]))
	if not hit.is_empty(): # Not through a wall.
		start = from.lerp(hit.position, 0.6)
	var flying := Hands.Dropped.new(hands.give())
	(floors[0] as FloorManager).floor_root.add_child(flying)
	flying.global_position = start
	flying.linear_velocity = ahead * SPEED + Vector3.UP * LIFT + player.velocity * 0.5
	flying.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	Sounds.play(player.camera, "page", Vector3(0.2, -0.1, -0.3), -14.0, 1.7)
	var flight := Flight.new()
	flight.from = player.global_position
	flying.add_child(flight)


## Watches one throw until it lands in a bin or comes to rest.
class Flight extends Node:
	var from := Vector3.ZERO
	var _left := GIVE_UP

	func _physics_process(delta: float) -> void:
		var ball := get_parent() as RigidBody3D
		_left -= delta
		for node: Node in get_tree().get_nodes_in_group(PaperBin.GROUP):
			var bin := node as PaperBin
			if bin.holds(ball.global_position):
				bin.catch(ball, Vector2(from.x - bin.global_position.x, from.z - bin.global_position.z).length())
				set_physics_process(false)
				return
		if _left < 0.0 or ball.sleeping or (_left < GIVE_UP - 1.0 and ball.linear_velocity.length() < 0.05):
			PaperBin.streak = 0
			queue_free()
