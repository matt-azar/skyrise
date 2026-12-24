class_name GymReception
## What the parts of the lobby share: its words, who is looking, and paper things to carry.

## Bright even where there is little to mirror.
const CHROME := "#d3d7db r0.2 m0.55"
const DATA := "res://data/gym/reception.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


## How far away the player is, or INF.
static func distance(from: Node3D) -> float:
	var player := from.get_tree().get_first_node_in_group(&"player") as Node3D
	return player.global_position.distance_to(from.global_position) if player != null else INF


## True if the player could see a change at a point, given from the prop's origin.
static func is_watched(from: Node3D, at: Vector3) -> bool:
	var point := from.to_global(at)
	var camera := from.get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


## The clock on the wall, some minutes from now: "9:58".
static func clock(minutes := 0) -> String:
	var now := Time.get_time_dict_from_system()
	var sum := posmod(int(now.hour) * 60 + int(now.minute) + minutes, 1440)
	return "%d:%02d" % [posmod(sum / 60 - 1, 12) + 1, sum % 60]


## A card or slip to carry. Each line is [text, letter height, x, y, color, font],
## counted from its middle. F reads it again.
static func paper(id: StringName, title: String, shape: Vector2, color: String, lines: Array[Array], says: String) -> Held:
	var held := Held.new(id, title, Vector3(shape.x, 0.004, shape.y))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.03, -0.09, -0.27))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(shape.x, 0.0014, shape.y), 0.0006, Vector3(0, 0.001, 0), color)
	for line: Array in lines:
		made.text(line[0], line[1], Vector3(line[2], 0.0019, -float(line[3])), line[4], line[5], Vector3(-90, 0, 0))
	add_mesh(held, made.build())
	held.verb = "Read"
	held.on_use = func(by: Player) -> void: Captions.say(by, says)
	return held


## Handwriting on something lying down. Its letters cross themselves, so they cannot be meshes.
static func handwrite(on: Prop, text: String, height: float, at: Vector3, color: String, parent: Node3D = on) -> void:
	on.words(text, height, at, Color(color), "hand", parent).rotation.x = -PI / 2.0


static func add_mesh(to: Node3D, mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	to.add_child(node)
	return node


## Lines of a head and shoulders, 1 high, in one of a few poses.
static func bust(pose: int) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(-0.46, 0), Vector2(-0.44, 0.14), Vector2(-0.34, 0.24), Vector2(-0.14, 0.31)])
	match posmod(pose, 4):
		0: # Straight ahead
			points.append_array([Vector2(-0.12, 0.4), Vector2(-0.2, 0.5), Vector2(-0.235, 0.66), Vector2(-0.2, 0.84), Vector2(-0.1, 0.95), Vector2(0, 0.975),
					Vector2(0.1, 0.95), Vector2(0.2, 0.84), Vector2(0.235, 0.66), Vector2(0.2, 0.5), Vector2(0.12, 0.4)])
		1: # In profile
			points.append_array([Vector2(-0.13, 0.42), Vector2(-0.23, 0.56), Vector2(-0.25, 0.74), Vector2(-0.18, 0.89), Vector2(-0.03, 0.97), Vector2(0.12, 0.93),
					Vector2(0.2, 0.82), Vector2(0.2, 0.72), Vector2(0.285, 0.6), Vector2(0.22, 0.58), Vector2(0.235, 0.5), Vector2(0.19, 0.42), Vector2(0.1, 0.41)])
		2: # In a swimming cap, with goggles pushed up
			points.append_array([Vector2(-0.12, 0.4), Vector2(-0.2, 0.52), Vector2(-0.22, 0.68), Vector2(-0.27, 0.72), Vector2(-0.27, 0.81), Vector2(-0.2, 0.83), Vector2(-0.12, 0.93), Vector2(0, 0.96),
					Vector2(0.12, 0.93), Vector2(0.2, 0.83), Vector2(0.27, 0.81), Vector2(0.27, 0.72), Vector2(0.22, 0.68), Vector2(0.2, 0.52), Vector2(0.12, 0.4)])
		3: # Moved
			points.append_array([Vector2(-0.02, 0.4), Vector2(-0.08, 0.5), Vector2(-0.06, 0.68), Vector2(0.03, 0.85), Vector2(0.15, 0.93), Vector2(0.27, 0.92),
					Vector2(0.36, 0.82), Vector2(0.38, 0.66), Vector2(0.33, 0.5), Vector2(0.22, 0.41), Vector2(0.2, 0.36)])
	points.append_array([Vector2(0.16, 0.31), Vector2(0.34, 0.24), Vector2(0.44, 0.14), Vector2(0.46, 0)])
	return points
