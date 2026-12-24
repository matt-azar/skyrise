class_name LullCameraCrowd
extends Node3D
## The people in the pictures. They stand in the room for the one frame in which a plate
## is exposed. Places come from the club's own seats, and from a few spots on the
## open floor, so they follow whatever furniture there is. The same people keep the
## same places in every picture.

const MODEL := "res://art/models/jazz_camera_people.glb"
const FACTS := "res://data/jazz_club/camera_people.json"
const MOMENTS := 14
## How many turn up, by how many pictures before could have shown somebody.
const COMING: Array[int] = [0, 0, 1, 2, 4, 7, 11, 16, 22, 28]
const NEAREST := 2.2
const FARTHEST := 17.0
const PRIVATE: Array[String] = ["gallery_ladies", "gallery_gents", "camera_darkroom", "camera_studio"]
const STAGE := Rect2(3, 7.2, 4.85, 7.65)
const STAGE_HEIGHT := 0.6
const TIER := Rect2(-11.5, 12.7, 13.1, 2.15)
const TIER_HEIGHT := 0.3
## Places to stand: x, z, the way they face in degrees (0 is south), and who.
const STANDING: Array[Array] = [
	[-1.6, 8.3, 40, "dance"], [0.7, 9.6, 200, "dance"], [-0.6, 11.2, 110, "dance"], [1.7, 7.7, 300, "dance"], [-2.5, 10.3, 160, "dance"], [1.5, 11.4, 20, "dance"],
	[-16.74, 7.72, -100, "lean_man"], [-16.74, 10.18, -84, "lean_man"], [-16.74, 12.62, -70, "lean_man"],
	[4.2, 10.6, -90, "band_stand"], [5.6, 8.6, -90, "band_stand"], [6.6, 12.6, -100, "band_stand"], [4.4, 13.3, -80, "band_stand"], [5.0, 11.9, -90, "band_stand"],
	[-9.9, 6.3, 20, "stand"], [-9.0, 5.2, 200, "stand"], [-15.6, 6.4, 90, "waiter"], [-14.4, 11.0, 60, "waiter"], [-5.2, 7.0, 120, "waiter"], [-7.6, 11.9, -60, "waiter"],
	[-12.0, 7.2, 90, "stand"], [-4.4, 6.3, 60, "stand"], [-3.6, 6.2, -50, "stand"], [-18.8, 6.5, 120, "stand"], [-16.8, 13.6, -140, "stand"], [-13.6, 13.4, 170, "stand"], [2.2, 6.3, 30, "stand"],
	[-11.0, 0.4, 0, "stand"], [-10.2, -3.4, -90, "stand"], [-12.6, -6.4, 70, "stand"], [-9.2, -8.2, 0, "stand"], [-12.4, 3.4, 90, "stand"], [-7.0, 2.6, -100, "stand"], [-10.6, 4.6, 180, "stand"],
	[-2.0, 3.6, 140, "stand"], [9.0, -2.4, 0, "stand"], [9.0, -4.0, 180, "stand"], [16.4, 5.4, -60, "stand"], [12.2, 6.8, 100, "stand"],
	[12.0, -10.0, 90, "stand"], [15.5, -7.6, 180, "stand"], [-16.6, 0.4, 90, "waiter"], [-16.2, 3.2, 0, "waiter"], [0.0, -8.0, 30, "stand"]]

static var _meshes: Dictionary[String, Mesh] = {}
static var _necks: Dictionary = {}

var spots: Array[Dictionary] = [] ## {"at": Transform3D, "who": String, "seed": float, "turned": float}


## Finds every place where somebody could be on the floor that `near` stands on.
func look_around(near: Node3D) -> void:
	spots.clear()
	var floors := FloorManager.containing(near)
	if floors == null or not floors.floor_root.scene_file_path.contains("jazz_club"):
		return
	var root := floors.floor_root
	var rooms: Array = Building.read_json(Lull.FLOOR).rooms
	for node: Node in root.find_children("*", "Seat", true, false):
		var seat := node as Seat
		var at := root.to_local(seat.global_position)
		var place := _room_at(rooms, at)
		if place.is_empty() or place in PRIVATE:
			continue
		var ground := STAGE_HEIGHT if STAGE.has_point(Vector2(at.x, at.z)) else TIER_HEIGHT if TIER.has_point(Vector2(at.x, at.z)) else 0.0
		var who := _seated(seat, at, at.y - ground)
		if not who.is_empty():
			_add(root, at, seat.global_rotation.y - root.global_rotation.y, who)
	for spot: Array in STANDING:
		var ground := STAGE_HEIGHT if STAGE.has_point(Vector2(spot[0], spot[1])) else 0.0
		var at := Vector3(spot[0], ground, spot[1])
		var kind: String = spot[3]
		if kind == "stand":
			kind = ["stand_man", "stand_woman", "stand_light"][_number(at, 5) % 3]
		_add(root, at, deg_to_rad(spot[2]), kind)


func _seated(seat: Seat, at: Vector3, height: float) -> String:
	var number := _number(at, 3)
	if STAGE.has_point(Vector2(at.x, at.z)):
		if String(seat.get_parent().name).to_lower().contains("piano"):
			return "piano"
		return ["band_reed", "band_brass", "band_reed"][number % 3]
	if height > 0.62:
		return ["stool_man", "stool_woman", "stool_man"][number % 3]
	if height < 0.3:
		return ""
	return ["sit_lean", "sit_woman", "sit_back", "sit_turned", "sit_woman"][number % 5]


func _add(root: Node3D, at: Vector3, yaw: float, who: String) -> void:
	spots.append({"at": root.global_transform * Transform3D(Basis(Vector3.UP, yaw + (float(_number(at, 11) % 100) / 100.0 - 0.5) * 0.3), at), "who": who, "seed": float(_number(at, 17) % 1000) / 1000.0})


## The same number for the same place, every time.
func _number(at: Vector3, salt: int) -> int:
	return absi(hash(Vector3i(roundi(at.x * 10.0), roundi(at.z * 10.0), salt)))


static func _room_at(rooms: Array, at: Vector3) -> String:
	for room: Dictionary in rooms:
		if Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).has_point(Vector2(at.x, at.z)):
			return room.id
	return ""


## The places a lens could see somebody in, the best for `count` people first.
func in_view(eye: Transform3D, tall: float, wide: float, count: int) -> Array[Dictionary]:
	var space := get_world_3d().direct_space_state
	var seen: Array[Dictionary] = []
	var player := get_tree().get_first_node_in_group(&"player") as Player
	for spot: Dictionary in spots:
		var place: Transform3D = spot.at
		var is_up: bool = not (String(spot.who).begins_with("sit") or String(spot.who).begins_with("stool") or spot.who in ["piano", "band_reed", "band_brass"])
		var chest := place.origin + Vector3.UP * (1.25 if is_up else 0.42)
		var from := eye.affine_inverse() * chest
		var away := -from.z
		if away < NEAREST or away > FARTHEST or absf(from.x) > away * tan(wide / 2.0) * 1.02 or absf(from.y) > away * tan(tall / 2.0) * 1.1:
			continue
		if player != null and Vector2(player.global_position.x - chest.x, player.global_position.z - chest.z).length() < 0.9:
			continue
		if player != null and player.seat != null and player.seat.global_position.distance_to(place.origin) < 0.3:
			continue
		if is_up and not _is_free(space, place.origin):
			continue
		var clear := 0
		for high: float in [0.0, 0.3]:
			var ray := PhysicsRayQueryParameters3D.create(eye.origin, chest + Vector3.UP * high, 1)
			if player != null:
				ray.exclude = [player.get_rid()]
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or (hit.position as Vector3).distance_to(chest) < 0.3:
				clear += 1
		if clear == 0:
			continue
		# Few people keep to the far side with their backs turned.
		var facing := place.basis.z.dot((eye.origin - place.origin).normalized())
		var shy := clampf(1.0 - count / 8.0, 0.0, 1.0)
		var score := float(clear) * 0.6 - absf(away - lerpf(5.5, 7.5, shy)) * lerpf(0.1, 0.16, shy) - facing * lerpf(0.15, 0.9, shy) - absf(from.x / away) * 0.7 + float(spot.seed) * 0.9
		spot["score"] = score
		spot["turned"] = _away_from(place, eye.origin)
		seen.append(spot)
	seen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	return seen


## How far a head turns, so that its face is not to the camera.
func _away_from(place: Transform3D, eye: Vector3) -> float:
	var way := place.basis.inverse() * (eye - place.origin)
	var angle := atan2(way.x, way.z) # 0 is straight at the camera.
	if absf(angle) > 1.9:
		return 0.0
	return clampf(-signf(angle if absf(angle) > 0.05 else 1.0) * (2.1 - absf(angle)), -1.0, 1.0)


func _is_free(space: PhysicsDirectSpaceState3D, at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.18
	body.height = 1.4
	query.shape = body
	query.collision_mask = 1
	query.transform.origin = at + Vector3.UP * 0.95
	return space.intersect_shape(query, 1).is_empty()


## Puts people in some places. Call `clear()` as soon as the frame is drawn.
func bring(places: Array[Dictionary]) -> void:
	_read()
	var sets: Dictionary[String, Array] = {}
	for spot: Dictionary in places:
		(sets.get_or_add(spot.who, []) as Array).append(spot)
	for who: String in sets:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = _meshes[who]
		many.instance_count = sets[who].size() * MOMENTS
		var i := 0
		for spot: Dictionary in sets[who]:
			var number := float(spot.seed)
			var tall := 0.96 + 0.08 * fract(number * 5.7)
			var place := (spot.at as Transform3D).scaled_local(Vector3(1.0, tall, 1.0) * lerpf(0.97, 1.02, number))
			for k: int in MOMENTS:
				many.set_instance_transform(i, place)
				many.set_instance_custom_data(i, Color(k, number, 0.6 + 0.9 * fract(number * 3.3), spot.get("turned", 0.0)))
				i += 1
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.top_level = true
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		var look := ShaderMaterial.new()
		look.shader = load("res://game/props/jazz_club/camera/people.gdshader")
		var neck: Array = _necks[who].neck
		look.set_shader_parameter(&"neck", Vector3(neck[0], neck[1], neck[2]))
		node.material_override = look
		add_child(node)


func fract(number: float) -> float:
	return number - floorf(number)


func clear() -> void:
	for node: Node in get_children():
		(node as Node3D).hide()
		node.queue_free()


func count() -> int:
	return get_children().filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()).size()


static func _read() -> void:
	if not _meshes.is_empty():
		return
	_necks = Building.read_json(FACTS)
	var scene := (load(MODEL) as PackedScene).instantiate()
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		_meshes[String(node.name)] = (node as MeshInstance3D).mesh
	scene.free()
