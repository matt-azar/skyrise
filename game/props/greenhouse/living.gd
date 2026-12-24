class_name GreenhouseLiving
extends Prop
## Base for greenhouse things that notice the player. They look around a few
## times a second instead of every frame, and do nothing while alone.

const CREAM := Color("ece6d2")


## The player, or null in previews.
func visitor() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## How far the player is along the ground.
func away() -> float:
	var player := visitor()
	if player == null:
		return INF
	var gap := player.global_position - global_position
	if absf(gap.y) > 2.5: # Another storey.
		return INF
	return Vector2(gap.x, gap.z).length()


## Calls something again and again, at a slow beat.
func every(seconds: float, action: Callable) -> Timer:
	var timer := Timer.new()
	timer.wait_time = seconds
	timer.autostart = true
	timer.timeout.connect(action)
	add_child(timer)
	return timer


## Calls something once, unless the prop is gone by then.
func after(seconds: float, action: Callable) -> void:
	create_tween().tween_callback(action).set_delay(seconds)


## Where the player points, on a level plane through this prop.
func pointed(height: float) -> Vector3:
	var player := visitor()
	if player == null:
		return Vector3(0, height, 0)
	var eye := to_local(player.camera.global_position)
	var ahead := global_basis.inverse() * -player.camera.global_basis.z
	if ahead.y > -0.05:
		return Vector3(0, height, 0)
	return eye + ahead * ((height - eye.y) / ahead.y)


## Words on a sign that leans back by `lean` degrees. `at` is the middle of its
## face, and each line is [text, height, how far up the sign].
func sign_words(at: Vector3, lean: float, lines: Array[Array], color := CREAM, font := "serif_bold", rest := "serif") -> void:
	var face := pivot(at)
	face.rotation.x = deg_to_rad(-lean)
	for i: int in lines.size():
		words(lines[i][0], lines[i][1], Vector3(0, lines[i][2], 0.0012), color, font if i == 0 else rest, face)


## A smooth bar through a few points that gets thinner, such as a spout.
func spout(points: Array[Vector3], thick: float, thin: float, material: String, parent: Node3D = self) -> MeshInstance3D:
	var kit := Flora.new()
	kit.stem(smooth(points), thick, thin, Color.WHITE, 12)
	return part(kit.mesh(Blocks.material(material)), Vector3.ZERO, parent)


## The same path without corners.
static func smooth(points: Array[Vector3], steps := 6) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in points.size() - 1:
		var before := points[i - 1] if i > 0 else points[0] * 2.0 - points[1]
		var beyond := points[i + 2] if i + 2 < points.size() else points[-1] * 2.0 - points[-2]
		for step: int in steps:
			path.append(points[i].cubic_interpolate(points[i + 1], before, beyond, float(step) / steps))
	path.append(points[-1])
	return path


## A mesh that draws all of a few small copies at once.
func many(mesh: Mesh, places: Array[Transform3D], parent: Node3D = self) -> MultiMeshInstance3D:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.mesh = mesh
	made.instance_count = places.size()
	for i: int in places.size():
		made.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = made
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node
