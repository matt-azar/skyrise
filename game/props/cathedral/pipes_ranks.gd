class_name CathedralPipesRanks
extends Prop
## Rows of pipes standing on a chest. Each row is {"kind", "n", "x" [from, to], "z", "y", "long" [first, last],
## "wide" (of the longest, as part of its length)}, with "shape" "ramp", "hill" or "valley" for how the lengths run.
## Kinds: "metal", "spotted", "wood" (stopped, with a handle in the top) and "reed".

@export var rows: Array = []
## A tracker the player can pull, to hear one pipe. Its place, or nothing.
@export var tracker_at := Vector3.ZERO
@export var voice := "cathedral_pipes_blow_principal"

const TUNE: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12]

var _next := 0
var _stick: Node3D


func _ready() -> void:
	var parts := CathedralPipesKit.meshes()
	var places: Dictionary[String, Array] = {}
	for row: Dictionary in rows:
		_lay_out(row, places)
	for id: String in places:
		var all: Array[Transform3D] = []
		all.assign(places[id])
		CathedralPipesKit.many(self, parts[id], all)
	if tracker_at != Vector3.ZERO:
		_stick = pivot(tracker_at)
		box(Vector3(0.022, 0.5, 0.008), Vector3(0, 0.1, 0), "#c9a878 r0.7", _stick)
		box(Vector3(0.05, 0.02, 0.03), Vector3(0, -0.14, 0.01), "#7d1d2a r0.7", _stick)
		handle("Pull a tracker", Vector3(0.24, 0.5, 0.16), tracker_at, func(_player: Player) -> void: _pull())


func _lay_out(row: Dictionary, places: Dictionary[String, Array]) -> void:
	var count := int(row.n)
	var kind := String(row.kind)
	var metal := "" if kind == "metal" else "_spotted"
	for i: int in count:
		var along := float(i) / maxi(1, count - 1)
		var part := along
		match String(row.get("shape", "ramp")):
			"hill":
				part = absf(along * 2.0 - 1.0)
			"valley":
				part = 1.0 - absf(along * 2.0 - 1.0)
		var long := float(row.long[0]) * pow(float(row.long[1]) / float(row.long[0]), part)
		var wide := float(row.get("wide", 0.05)) * float(row.long[0]) * pow(long / float(row.long[0]), 0.72)
		var at := Vector3(lerpf(row.x[0], row.x[1], along), row.y, float(row.z) + (0.0 if i % 2 == 0 else float(row.get("zigzag", 0.0))))
		var turn := Basis(Vector3.UP, float(row.get("yaw", 0.0)) + 0.05 * sin(i * 7.7))
		if kind == "reed":
			var cone := minf(long * 0.16, 0.12)
			_put(places, "reed", at + Vector3(0, 0.24 * long * 0.5, 0), turn, Vector3(cone, long, cone))
			continue
		if kind == "wood":
			var foot := wide * 2.9
			_put(places, "wood_mouth", at + Vector3(0, foot, 0), turn, Vector3.ONE * wide)
			_put(places, "wood", at + Vector3(0, foot, 0), turn, Vector3(wide, long, wide))
			_put(places, "stopper", at + Vector3(0, foot + long, 0), turn, Vector3.ONE * wide)
			continue
		var squash := minf(0.2 / (3.0 * wide), 1.0) # Feet are all about as long.
		_put(places, "mouth" + metal, at + Vector3(0, 3.0 * wide * squash, 0), turn, Vector3(wide, wide * squash, wide))
		_put(places, "tube" + metal, at + Vector3(0, 5.18 * wide * squash, 0), turn, Vector3(wide, maxf(long - 2.18 * wide * squash, 0.02), wide))


func _put(places: Dictionary[String, Array], id: String, at: Vector3, turn: Basis, size: Vector3) -> void:
	(places.get_or_add(id, []) as Array).append(Transform3D(turn * Basis.from_scale(size), at))


func _pull() -> void:
	var move := create_tween()
	move.tween_property(_stick, "position:y", tracker_at.y - 0.03, 0.06)
	move.tween_interval(0.4)
	move.tween_property(_stick, "position:y", tracker_at.y, 0.12)
	sound("cathedral_pipes_tracker", tracker_at, -10.0)
	var wind := CathedralPipesKit.wind(self)
	if wind != null and not wind.is_on():
		Captions.say(self, "A click, and nothing. There is no wind.", 2.5)
		return
	sound(voice, tracker_at + Vector3(0, 0.8, -0.2), -7.0, pow(2.0, TUNE[_next] / 12.0))
	_next = (_next + 1) % TUNE.size()
