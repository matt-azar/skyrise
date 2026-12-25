class_name LabSaucerMap
extends RefCounted
## What the craft knows of the city: how high it is everywhere, and where its walls are.
## Worked out from data/city on another thread, in the same way as CityBuilder builds it.

const CELL := 5.0
const AREA := Rect2(-2600, -3400, 5600, 6100) ## x and z, in meters from the tower.
const BLOCK := 40.0
const TOWER := Rect2(-20.6, -15.6, 41.2, 31.2)
const TOWER_TOP := 331.0
const PARK := Rect2(-224, -4180, 840, 3770) ## The lawn north of the last buildings.
const SHORE := Vector2(-1400, 1970) ## Manhattan's west and east edges.
const COARSE := 80.0 ## The size of a block in the little city in the dish.

var is_ready := false
var tops := PackedFloat32Array()
## Eight numbers for each wall: its ends, bottom, top, style and lowest storey.
var walls := PackedFloat32Array()
## The city in the dish: x, z and height of each coarse block with something on it.
var relief := PackedFloat32Array()

var _wide := int(AREA.size.x / CELL)
var _deep := int(AREA.size.y / CELL)
var _near: Dictionary[Vector2i, PackedInt32Array] = {}
var _task := -1
var _stop := false


func start() -> void:
	if _task < 0:
		_task = WorkerThreadPool.add_task(_build)


## Call before letting go of the map.
func finish() -> void:
	_stop = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -2


func wait() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -2


## The height of whatever stands at a point, 0 for streets and water.
func height_at(x: float, z: float) -> float:
	if TOWER.has_point(Vector2(x, z)):
		return TOWER_TOP
	var column := int((x - AREA.position.x) / CELL)
	var row := int((z - AREA.position.y) / CELL)
	if not is_ready or column < 0 or row < 0 or column >= _wide or row >= _deep:
		return 0.0
	return tops[row * _wide + column]


## What the ground is at a point: "park", "water", "roof" or "street".
func ground_at(x: float, z: float) -> StringName:
	if x < SHORE.x or (x > SHORE.y and x < 2720.0) or CityBuilder.in_lake(Vector2(x, z)):
		return &"water"
	if height_at(x, z) > 0.0:
		return &"roof"
	return &"park" if PARK.has_point(Vector2(x, z)) else &"street"


## True where the park has no trees.
static func is_lawn(at: Vector2) -> bool:
	return sin(at.x * 0.021) * sin(at.y * 0.017) > 0.55


## The first of each wall's numbers for the walls around a point.
func walls_near(at: Vector3) -> PackedInt32Array:
	var found := PackedInt32Array()
	if is_ready:
		var middle := Vector2i((Vector2(at.x, at.z) / BLOCK).floor())
		for x: int in range(-1, 2):
			for z: int in range(-1, 2):
				found.append_array(_near.get(middle + Vector2i(x, z), PackedInt32Array()))
	return found


func _build() -> void:
	tops.resize(_wide * _deep)
	for building: Array in Building.read_json("res://data/city/buildings.json").buildings:
		if _stop:
			return
		var ring := CityBuilder.points_of(building[3])
		if absf(ring[0].x) < 3100.0 and absf(ring[0].y) < 3500.0:
			_raise(ring, building[2], building[1])
	var each := int(COARSE / CELL)
	for row: int in _deep / each:
		for column: int in _wide / each:
			var at := AREA.position + (Vector2(column, row) + Vector2.ONE * 0.5) * COARSE
			if at.distance_to(Vector2(200, -400)) > 2950.0:
				continue
			var highest := 0.0
			for z: int in range(0, each, 2):
				for x: int in range(0, each, 2):
					highest = maxf(highest, tops[(row * each + z) * _wide + column * each + x])
			if highest > 0.0:
				relief.append_array([at.x, at.y, highest])
	is_ready = true


## The same steps as CityBuilder._raise.
func _raise(ring: PackedVector2Array, height: float, year: int) -> void:
	var style := CityBuilder.style_of(year, height)
	var tiers: Array[Vector2] = [Vector2(0, height)]
	var step := 0.0
	if year < 1946 and height > 60.0:
		tiers = [Vector2(0, height * 0.42), Vector2(height * 0.42, height * 0.72), Vector2(height * 0.72, height * 0.9), Vector2(height * 0.9, height)]
		step = clampf(sqrt(absf(_area(ring))) * 0.09, 1.5, 9.0)
	elif height > 200.0 and year < 2000:
		tiers = [Vector2(0, height * 0.12), Vector2(height * 0.12, height)]
		step = 5.0
	for tier: Vector2 in tiers:
		if tier.x > 0.0:
			var smaller := Geometry2D.offset_polygon(ring, -step, Geometry2D.JOIN_MITER)
			if not smaller.is_empty() and absf(_area(smaller[0])) > 90.0:
				ring = smaller[0]
		if _area(ring) < 0.0:
			ring.reverse()
		_fill(ring, tier.y)
		var storey: float = [3.5, 3.6, 3.7, 3.9][style]
		for i: int in ring.size():
			var a := ring[i]
			var b := ring[(i + 1) % ring.size()]
			if a.distance_squared_to(b) < 9.0:
				continue
			var first := walls.size()
			walls.append_array([a.x, a.y, b.x, b.y, tier.x, tier.y, style, roundf(tier.x / storey)])
			var middle := Vector2i(((a + b) / 2.0 / BLOCK).floor())
			if not _near.has(middle):
				_near[middle] = PackedInt32Array()
			_near[middle].append(first)


func _fill(ring: PackedVector2Array, height: float) -> void:
	var low := INF
	var high := -INF
	for point: Vector2 in ring:
		low = minf(low, point.y)
		high = maxf(high, point.y)
	var count := ring.size()
	for row: int in range(maxi(int((low - AREA.position.y) / CELL), 0), mini(int((high - AREA.position.y) / CELL) + 1, _deep)):
		var z := AREA.position.y + (row + 0.5) * CELL
		var crossings: Array[float] = []
		var a := ring[count - 1]
		for b: Vector2 in ring:
			if (a.y > z) != (b.y > z):
				crossings.append(a.x + (b.x - a.x) * (z - a.y) / (b.y - a.y))
			a = b
		crossings.sort()
		for i: int in range(0, crossings.size() - 1, 2):
			var from := maxi(roundi((crossings[i] - AREA.position.x) / CELL), 0)
			var to := mini(roundi((crossings[i + 1] - AREA.position.x) / CELL), _wide)
			for cell: int in range(row * _wide + from, row * _wide + to):
				if tops[cell] < height:
					tops[cell] = height


func _area(ring: PackedVector2Array) -> float:
	var total := 0.0
	for i: int in ring.size():
		total += ring[i].cross(ring[(i + 1) % ring.size()])
	return total / 2.0
