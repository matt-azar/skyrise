class_name SeaLife
## The facts about tanks and animals in data/aquarium/.

const FOLDER := "res://data/aquarium/"

static var _read: Dictionary[String, Dictionary] = {}


static func tanks() -> Dictionary:
	return _file("tanks")


static func species() -> Dictionary:
	return _file("species")


## Any other file there, such as "guide".
static func _file(id: String) -> Dictionary:
	if not _read.has(id):
		_read[id] = Building.read_json(FOLDER + id + ".json")
	return _read[id]


static func vector(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])


static func box(facts: Dictionary) -> AABB:
	var from := vector(facts.from)
	return AABB(from, vector(facts.to) - from)
