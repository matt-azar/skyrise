class_name SecurityExam
extends RefCounted
## The Observation Examination: ten questions about what the cameras saw. Each
## is made when it is asked, because opening a still takes a moment.

enum Kind { FLOOR, ROOM, CHANGE }
enum Way { NONE, MIRRORED, DARK, GONE }

const COUNT := 10
const WIDEN_SECONDS := 14.0
const FIRST_SHARE := 0.14
const QUARTERS: Array[String] = ["Top left", "Top right", "Bottom left", "Bottom right"]
const PATCH := Vector2(0.3, 0.36)
const SMALL := Vector2i(48, 30) # A copy to measure changes on.
const ENOUGH := 0.05 # How much a patch has to change, from 0 to 1.

## The questions so far. Each has kind, camera, still, answers, right, middle,
## and for a change its patch and way. `given` and `points` come with the answer.
var questions: Array[Dictionary] = []
var score := 0

var _net: SecurityNet
var _dice := RandomNumberGenerator.new()
var _kinds: Array[int] = [Kind.FLOOR, Kind.FLOOR, Kind.FLOOR, Kind.FLOOR, Kind.ROOM, Kind.ROOM, Kind.ROOM, Kind.CHANGE, Kind.CHANGE, Kind.CHANGE]


func _init(net: SecurityNet, random_seed := -1) -> void:
	_net = net
	if random_seed >= 0:
		_dice.seed = random_seed
	else:
		_dice.randomize()
	_shuffle(_kinds)


func is_over() -> bool:
	return questions.size() == COUNT and questions[-1].has("given")


func current() -> Dictionary:
	return questions[-1] if not questions.is_empty() else {}


## Makes the next question, or returns nothing if there are no stills to ask about.
func next_question() -> Dictionary:
	var kind := _kinds[questions.size()]
	var pool: Array = range(_net.cameras.size())
	_shuffle(pool)
	var seen_floors: Array = questions.map(func(one: Dictionary) -> String: return _net.cameras[one.camera].floor)
	for strict: bool in [true, false]: # First without coming back to a floor.
		var tries := 0
		for index: int in pool:
			var camera := _net.cameras[index]
			if not _can_ask(kind, camera) or (strict and camera.floor in seen_floors) \
					or questions.any(func(one: Dictionary) -> bool: return one.camera == index):
				continue
			tries += 1
			if tries > 30:
				break
			var still := _net.still(index)
			if still == null:
				continue
			var made := _make(kind, index, still)
			questions.append(made)
			return made
	return {}


func answer(which: int, seconds := 0.0) -> bool:
	var asked := current()
	if asked.is_empty() or asked.has("given"):
		return false
	var is_right := which == int(asked.right)
	asked.given = which
	asked.points = 0
	if is_right: # Seeing it early is worth more.
		asked.points = 10 - (int(clampf(seconds / WIDEN_SECONDS, 0.0, 1.0) * 4.0) if asked.kind == Kind.FLOOR else 0)
	score += int(asked.points)
	return is_right


static func grade(points: int) -> Dictionary:
	var ladder: Array[Dictionary] = [
		{"from": 95, "name": "DISTINCTION", "say": "Suitable for nights."},
		{"from": 80, "name": "MERIT", "say": "Suitable for tea, and trusted near the equipment."},
		{"from": 60, "name": "PASS", "say": "Sees most things. Is told about the rest."},
		{"from": 35, "name": "ATTENDED", "say": "Was in the room. The room has confirmed it."},
		{"from": 0, "name": "RESTED", "say": "Has kept both eyes fresh for the next one."},
	]
	for step: Dictionary in ladder:
		if points >= int(step.from):
			return step
	return ladder[-1]


static func floor_name(camera: Dictionary) -> String:
	return String(Building.stop_at(int(camera.level)).get("name", camera.floor))


## Rooms the building's own list has no proper name for make poor questions.
static func has_proper_name(camera: Dictionary) -> bool:
	var title := String(camera.name)
	for digit: String in "0123456789":
		if title.contains(digit): # Nobody can tell one hotel room's number from another's.
			return false
	return not title.begins_with("Up ")


func _can_ask(kind: int, camera: Dictionary) -> bool:
	if camera.floor in ["elevator", "security"]:
		return false
	return kind != Kind.ROOM or (has_proper_name(camera) and _rooms_beside(camera).size() >= 3)


func _rooms_beside(camera: Dictionary) -> Array:
	var names := []
	for other: Dictionary in _net.cameras:
		if other.floor == camera.floor and has_proper_name(other) and other.name != camera.name and not other.name in names:
			names.append(other.name)
	return names


func _make(kind: int, index: int, still: ImageTexture) -> Dictionary:
	var camera := _net.cameras[index]
	var made := {"kind": kind, "camera": index, "still": still, "way": Way.NONE, "patch": Vector4.ZERO,
			"middle": Vector2(_dice.randf_range(0.25, 0.75), _dice.randf_range(0.35, 0.75))}
	if kind == Kind.CHANGE:
		made.answers = QUARTERS.duplicate()
		made.merge(_find_change(still.get_image()), true)
		return made
	var right: String = floor_name(camera) if kind == Kind.FLOOR else camera.name
	var others := []
	if kind == Kind.ROOM:
		others = _rooms_beside(camera)
	else:
		for other: Dictionary in _net.cameras:
			var title := floor_name(other)
			if not other.floor in ["elevator", "security", camera.floor] and not title in others and title != right:
				others.append(title)
	_shuffle(others)
	var answers := others.slice(0, 3)
	made.right = _dice.randi_range(0, answers.size())
	answers.insert(made.right, right)
	made.answers = answers
	return made


## Picks a patch and a way to alter it that can really be seen in this still.
func _find_change(image: Image) -> Dictionary:
	var small := image.duplicate() as Image
	if small.is_compressed():
		small.decompress()
	small.clear_mipmaps()
	small.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_BILINEAR)
	var good: Array[Dictionary] = []
	var best := {}
	for quarter: int in 4:
		var spot := Vector2(0.06 + _dice.randf_range(0.0, 0.1), 0.06 + _dice.randf_range(0.0, 0.05)) + Vector2(quarter % 2, quarter / 2) * 0.5
		var area := Vector4(spot.x, spot.y, PATCH.x, PATCH.y)
		for way: int in [Way.MIRRORED, Way.DARK, Way.GONE]:
			var one := {"right": quarter, "patch": area, "way": way, "amount": difference(small, area, way)}
			if float(one.amount) > ENOUGH:
				good.append(one)
			if best.is_empty() or float(one.amount) > float(best.amount):
				best = one
	return best if good.is_empty() else good[_dice.randi() % good.size()]


## How far a patch would change on average. Does what photo.gdshader does.
static func difference(image: Image, area: Vector4, way: int) -> float:
	var from := Vector2i(Vector2(area.x, area.y) * Vector2(image.get_size()))
	var size := Vector2i(Vector2(area.z, area.w) * Vector2(image.get_size()))
	var total := 0.0
	for y: int in size.y:
		for x: int in size.x:
			var here := image.get_pixel(from.x + x, from.y + y).get_luminance()
			var other := here * 0.5
			if way == Way.MIRRORED:
				other = image.get_pixel(from.x + size.x - 1 - x, from.y + y).get_luminance()
			elif way == Way.GONE:
				var shift := size.x if area.x + area.z / 2.0 < 0.5 else -size.x
				other = image.get_pixel(clampi(from.x + x + shift, 0, image.get_width() - 1), from.y + y).get_luminance()
			total += absf(here - other)
	return total / maxf(size.x * size.y, 1.0)


func _shuffle(list: Array) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j := _dice.randi_range(0, i)
		var kept: Variant = list[i]
		list[i] = list[j]
		list[j] = kept
