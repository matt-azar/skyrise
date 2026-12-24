class_name PenthouseRoofs
## Finds what is under something falling over the city: a roof, the street, the
## park or a river. The buildings are read once, away from the main thread.

const CELL := 80.0
const SHORES := Vector2(-1400, 1970) # Manhattan's two edges, as in game/city/city.gd.

static var _cells: Dictionary[Vector2i, Array] = {}
static var _task := -1
static var _done := false


static func prepare() -> void:
	if _task < 0:
		_task = WorkerThreadPool.add_task(_read)


static func is_ready() -> bool:
	if not _done and _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_done = true
	return _done


## The place a point has come down on, such as "on a roof", or "" while in the air.
static func landed(at: Vector3) -> String:
	if is_ready():
		for building: Array in _cells.get(Vector2i((Vector2(at.x, at.z) / CELL).floor()), []):
			if at.y < building[0] and Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), building[1]):
				return "on a roof" if at.y > building[0] - 6.0 else "against a window"
	if at.y > 0.5:
		return ""
	if at.x < SHORES.x or at.x > SHORES.y:
		return "in the river"
	if at.x > CityBuilder.PARK[0].x and at.x < CityBuilder.PARK[1].x and at.z < CityBuilder.PARK[0].y and at.z > -4190:
		return "in the park"
	return "in the street"


static func _read() -> void:
	var cells: Dictionary[Vector2i, Array] = {}
	for building: Array in Building.read_json("res://data/city/buildings.json").get("buildings", []):
		var ring := CityBuilder.points_of(building[3])
		if ring.is_empty():
			continue
		var area := Rect2(ring[0], Vector2.ZERO)
		for point: Vector2 in ring:
			area = area.expand(point)
		var entry := [float(building[2]), ring]
		var first := Vector2i((area.position / CELL).floor())
		var last := Vector2i((area.end / CELL).floor())
		for x: int in range(first.x, last.x + 1):
			for y: int in range(first.y, last.y + 1):
				(cells.get_or_add(Vector2i(x, y), []) as Array).append(entry)
	_cells = cells
