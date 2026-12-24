class_name Cctv
## Every security camera in the building, from data/cameras/<floor>.json.
##
## Only one floor is ever loaded, so what the cameras saw is kept as one wide
## still for each, in art/cctv/<floor>.zip. As the player leaves a floor,
## `CctvRecorder` takes new ones beside the save, and those are shown instead.
## Screens pan and zoom inside a still, which looks like a moving camera.

const PLACES := "res://data/cameras/"
const STILLS := "res://art/cctv/"
const FINISH := "#d9d6cc r0.5"
const SIZE := Vector2i(960, 600)
const NIGHT := 0.2 # Average brightness below which a picture is turned up.
const FIELD := 75.0 # Degrees from the top of a still to its bottom.

static var _all: Array[Dictionary] = []


## All cameras, lowest level first. Each has floor, level, storey, id, name, at
## and aim, and a `key` such as "hotel/bar".
static func all() -> Array[Dictionary]:
	if _all.is_empty():
		for stop: Dictionary in Building.stops():
			if int(stop.get("storey", 0)) == 0:
				_all.append_array(on_floor(stop.floor))
	return _all


## All cameras as the player may know them. A room called after its level, such as
## the Moon Garden, stays a plain camera until the first visit.
static func known() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for camera: Dictionary in all():
		var made := camera
		if not Visited.has(int(camera.level)) and _tells_level(camera):
			made = camera.duplicate()
			made.name = "Camera %d" % (result.size() + 1)
		result.append(made)
	return result


static func _tells_level(camera: Dictionary) -> bool:
	return String(camera.name).to_lower().contains(String(Building.stop_at(int(camera.level)).name).to_lower())


## One floor's cameras, lowest storey first.
static func on_floor(floor_id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var storeys := Building.storeys(floor_id)
	for camera: Dictionary in _read(floor_id).get("cameras", []):
		var storey := int(camera.get("storey", 0))
		if storey >= storeys.size():
			push_error("data/cameras/%s.json: %s is on a storey that isn't there" % [floor_id, camera.id])
			continue
		var made := camera.duplicate()
		made.merge({"floor": floor_id, "storey": storey, "level": int(storeys[storey].level),
				"key": "%s/%s" % [floor_id, camera.id]}, true)
		found.append(made)
	var order := range(found.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return found[a].level < found[b].level or (found[a].level == found[b].level and a < b))
	var sorted: Array[Dictionary] = []
	for i: int in order:
		sorted.append(found[i])
	return sorted


static func _read(floor_id: String) -> Dictionary:
	var path := PLACES + floor_id + ".json"
	return Building.read_json(path) if FileAccess.file_exists(path) else {}


## Hangs a floor's cameras. They are not part of the floor's own scene, so its
## baked light does not depend on them.
static func install(floor_root: Node3D, floor_id: String, breathe: Callable) -> void:
	var cameras := on_floor(floor_id)
	if cameras.is_empty():
		return
	var finish: String = _read(floor_id).get("finish", FINISH)
	var group := Node3D.new()
	group.name = "Cameras"
	floor_root.add_child(group)
	for camera: Dictionary in cameras:
		var on_wall: bool = camera.get("look", "ceiling") == "wall"
		var made := SecurityCamera.make_dome(camera.get("finish", finish), on_wall)
		made.name = String(camera.id).to_pascal_case()
		var up := Vector3.UP * Building.lift(floor_id, camera.storey)
		made.position = _point(camera.at) + up
		made.rotation.y = deg_to_rad(float(camera.get("yaw", 0.0)))
		made.aim_at(_point(camera.aim) + up)
		made.set_meta(&"camera", camera.id)
		group.add_child(made)
		await breathe.call()


## The stills of one floor by camera id, still packed as WebP. The player's own
## come first. Safe to call from a thread, given what `is_ours` said.
static func packed_stills(floor_id: String, ours: bool) -> Dictionary[String, PackedByteArray]:
	var found: Dictionary[String, PackedByteArray] = {}
	for folder: String in ([STILLS, our_folder()] if ours else [STILLS]):
		var path := folder + floor_id + ".zip"
		if not FileAccess.file_exists(path):
			continue
		var zip := ZIPReader.new()
		if zip.open(path) != OK:
			push_warning("Cannot read %s" % path)
			continue
		for file: String in zip.get_files():
			found[file.get_basename()] = zip.read_file(file)
		zip.close()
	return found


## A still as a picture, or null. The cameras see a little better in the dark
## than people do.
static func unpack(still: PackedByteArray) -> Image:
	var image := Image.new()
	if still.is_empty() or image.load_webp_from_buffer(still) != OK:
		return null
	var small := image.duplicate() as Image
	small.resize(12, 8, Image.INTERPOLATE_TRILINEAR)
	var light := 0.0
	for i: int in 96:
		light += small.get_pixel(i % 12, i / 12).get_luminance() / 96.0
	if light < NIGHT:
		image.adjust_bcs(clampf(NIGHT / maxf(light, 0.01), 1.0, 2.6), 1.0, 0.85)
	return image


## Where this game keeps the stills it took.
static func our_folder() -> String:
	return Save.directory.path_join("cctv/")


## True if this game has its own stills of a floor.
static func is_ours(floor_id: String) -> bool:
	return Save.section("cctv").has(floor_id)


## When a floor's stills were taken, in the player's time, or 0 for the first ones.
static func taken(floor_id: String) -> float:
	return float(Save.section("cctv").get(floor_id, 0.0))


static func _point(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])
