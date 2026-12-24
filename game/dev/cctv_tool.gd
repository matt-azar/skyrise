extends Node
## Finds places for a floor's security cameras, or records their stills, then
## quits. Use through scripts/cctv.

const SKIP: Array[String] = ["restroom", "bath", "toilet"]
const LOW := 2.2 # Metres. A camera hangs higher than this.
const HIGH := 4.6 # A ceiling above this gets a camera on the wall instead.
const ON_WALL := 3.1
const INSET := 0.45 # From the walls.
const AIM := 1.1 # Metres. How high it looks.
const POINTS := 11 # Each way across a room, to judge a view.

var _game: Game
var _space: PhysicsDirectSpaceState3D


func _ready() -> void:
	_game = get_parent() as Game
	_game.hud.hide()
	_game.player.frozen = true
	_game.player.global_position.y -= 500.0
	var failed := false
	for floor_id: String in Args.value("floors").split(",", false):
		var storeys := Building.storeys(floor_id)
		if storeys.is_empty() or _game.floors.level != int(storeys[0].level) and not await _game.floors.load_floor(int(storeys[0].level)):
			printerr("cctv: no floor called ", floor_id)
			failed = true
			continue
		_game.elevator.place_at(int(storeys[0].level))
		if Args.value("cctv") == "suggest":
			for i: int in 3:
				await get_tree().physics_frame
			_suggest(floor_id)
		else:
			await _record(floor_id)
	get_tree().quit(1 if failed else 0)


func _record(floor_id: String) -> void:
	# Reflection probes draw one after another, and props settle.
	for i: int in 24 if Args.has("quick") else 150:
		await get_tree().process_frame
	var old := ProjectSettings.globalize_path(Cctv.STILLS + floor_id + ".zip")
	if FileAccess.file_exists(old): # Or cameras that are gone would stay in it.
		DirAccess.remove_absolute(old)
	var recorder := CctvRecorder.new()
	add_child(recorder)
	var count := await recorder.record(_game.floors, ProjectSettings.globalize_path(Cctv.STILLS), 3600000)
	recorder.finish()
	recorder.free()
	print("cctv: %s, %d stills" % [floor_id, count])


## Writes data/cameras/<floor>.json with one camera for each room without one.
func _suggest(floor_id: String) -> void:
	_space = _game.get_world_3d().direct_space_state
	var path := Cctv.PLACES + floor_id + ".json"
	var data := Building.read_json(path) if FileAccess.file_exists(path) else {"finish": Cctv.FINISH, "cameras": []}
	var had := {}
	for camera: Dictionary in data.cameras:
		had[camera.id] = true
	var plan := Building.read_json("res://data/floors/%s.json" % floor_id)
	for room: Dictionary in plan.rooms:
		if had.has(room.id) or SKIP.any(func(word: String) -> bool: return String(room.id).contains(word)):
			continue
		var best := _best(room, plan)
		if best.is_empty():
			print("cctv: nowhere to hang one in %s/%s" % [floor_id, room.id])
			continue
		(data.cameras as Array).append(best)
	DirAccess.make_dir_recursive_absolute(Cctv.PLACES)
	var file := FileAccess.open(path, FileAccess.WRITE)
	var lines: Array = (data.cameras as Array).map(func(camera: Dictionary) -> String: return "    " + JSON.stringify(camera, "", false))
	file.store_string("{\n  \"$schema\": \"../schema/cameras.schema.json\",\n  \"finish\": %s,\n  \"cameras\": [\n%s\n  ]\n}\n" % [
			JSON.stringify(data.finish), ",\n".join(lines)])
	print("cctv: %s, %d cameras" % [floor_id, data.cameras.size()])


func _best(room: Dictionary, plan: Dictionary) -> Dictionary:
	var storey := int(room.get("storey", 0))
	var ground := Building.elevation(_game.floors.base) + Building.lift(plan.id, storey)
	var tall := float(room.get("height", plan.height))
	var rect := Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1])
	var inner := rect.grow(-INSET)
	var middle := rect.get_center()
	var best := {}
	var most := 0.0
	for across: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		for along: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var edge := (across in [0.0, 1.0]) or (along in [0.0, 1.0])
			if not edge:
				continue
			var spot := inner.position + inner.size * Vector2(across, along)
			var made := {}
			if tall <= HIGH and room.ceiling != "none":
				made = _on_ceiling(spot, ground, tall)
			if made.is_empty():
				made = _on_wall(spot, middle, ground, minf(ON_WALL, tall - 0.3))
			if made.is_empty():
				continue
			var from: Vector3 = made.lens
			var opposite := middle * 2.0 - spot
			for target: Vector2 in [middle, middle.lerp(opposite, 0.4), middle.lerp(opposite, 0.8)] as Array[Vector2]:
				var aim := Vector3(target.x, ground + AIM, target.y)
				var score := _view(from, aim, rect) * (1.0 if made.look == "ceiling" else 0.9)
				if across in [0.0, 1.0] and along in [0.0, 1.0]:
					score *= 1.15 # Corners are where cameras belong.
				if Args.has("why"):
					print("cctv: ", room.id, " ", spot, " ", target, " ", made.look, " ", snappedf(score, 0.01))
				if score > most:
					most = score
					best = {"id": room.id, "name": _name_of(room.id)}
					if storey > 0:
						best["storey"] = storey
					if made.look == "wall":
						best["look"] = "wall"
						best["yaw"] = made.yaw
					best["at"] = _numbers(made.at - Vector3.UP * ground)
					best["aim"] = _numbers(aim - Vector3.UP * ground)
	return best


## "back_office" becomes "Back office". Ids with codes in them need better names by hand.
func _name_of(id: String) -> String:
	var words := id.replace("_", " ")
	return words.left(1).to_upper() + words.substr(1)


func _on_ceiling(spot: Vector2, ground: float, tall: float) -> Dictionary:
	var start := Vector3(spot.x, ground + LOW, spot.y)
	var hit := _ray(start, start + Vector3.UP * (tall - LOW + 0.3))
	if hit.is_empty() or (hit.normal as Vector3).y > -0.9 or hit.position.y < ground + LOW + 0.15 or not _is_free(start):
		return {}
	return {"look": "ceiling", "at": hit.position, "lens": hit.position + Vector3.DOWN * 0.08}


func _on_wall(spot: Vector2, middle: Vector2, ground: float, high: float) -> Dictionary:
	var start := Vector3(spot.x, ground + high, spot.y)
	if not _is_free(start):
		return {}
	var out := spot - middle
	for way: Vector2 in ([Vector2(signf(out.x), 0), Vector2(0, signf(out.y))] as Array[Vector2]):
		if way == Vector2.ZERO:
			continue
		var hit := _ray(start, start + Vector3(way.x, 0, way.y) * (INSET + 0.4))
		if hit.is_empty() or absf((hit.normal as Vector3).y) > 0.05:
			continue
		var normal: Vector3 = hit.normal
		return {"look": "wall", "at": hit.position, "lens": hit.position + normal * 0.25 + Vector3.DOWN * 0.08,
				"yaw": snappedf(rad_to_deg(atan2(normal.x, normal.z)), 0.1)}
	return {}


## How much of the room a wide still from here would show: the share of points
## spread through it that are in the picture with nothing in between.
func _view(from: Vector3, aim: Vector3, rect: Rect2) -> float:
	var ground := aim.y - AIM
	var back := Basis.looking_at(aim - from).inverse()
	var tall := tan(deg_to_rad(Cctv.FIELD / 2.0)) * 0.95
	var seen := 0
	for i: int in POINTS:
		for j: int in POINTS:
			var on_plan := rect.position + rect.size * Vector2(i + 0.5, j + 0.5) / POINTS
			for high: float in [0.15, 1.0]:
				var to := Vector3(on_plan.x, ground + high, on_plan.y)
				var way := back * (to - from)
				if way.z > -1.0 or absf(way.y) > -way.z * tall or absf(way.x) > -way.z * tall * 1.6:
					continue
				if _ray(from, to).is_empty():
					seen += 1
	return seen / (2.0 * POINTS * POINTS)


func _is_free(at: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = at
	return _space.intersect_point(query, 1).is_empty()


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


func _numbers(at: Vector3) -> Array:
	return [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)]
