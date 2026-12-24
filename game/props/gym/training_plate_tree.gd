extends Prop
## The tree the plates hang on. Whatever is not on a bar is back here when the
## player returns to the floor.

const FULL: Dictionary[float, int] = {45.0: 8, 25.0: 4, 10.0: 4, 5.0: 4, 2.5: 4}
## Pounds: height of the peg, and which side.
const PEGS: Dictionary[float, Vector2] = {45.0: Vector2(0.42, 1), 25.0: Vector2(0.42, -1), 10.0: Vector2(0.95, 1), 5.0: Vector2(0.95, -1), 2.5: Vector2(1.26, 1)}

var left: Dictionary[float, int] = {}

var _hung: Dictionary[float, Node3D] = {}


func _ready() -> void:
	for pounds: float in FULL:
		left[pounds] = FULL[pounds]
		var peg := PEGS[pounds]
		_hung[pounds] = pivot(Vector3(peg.y * 0.05, peg.x, 0))
		var radius: float = GymIron.PLATES[pounds][0]
		GymOffer.add(self, Vector3(0.34, radius * 1.9, radius * 1.9), Vector3(peg.y * 0.21, peg.x, 0), _ask.bind(pounds), _use.bind(pounds))
	FloorManager.when_complete(_tidy)


## Counts what the bars kept from last time.
func _tidy() -> void:
	for node: Node in get_tree().get_nodes_in_group(GymBarbell.GROUP):
		for side: Array in (node as GymBarbell).sides:
			for pounds: float in side:
				left[pounds] = maxi(left[pounds] - 1, 0)
	for pounds: float in FULL:
		_dress(pounds)


func _dress(pounds: float) -> void:
	for old: Node in _hung[pounds].get_children():
		old.queue_free()
	var thick: float = GymIron.PLATES[pounds][1]
	for i: int in left[pounds]:
		part(GymIron.plate(pounds), Vector3(PEGS[pounds].y * (0.02 + thick / 2.0 + i * (thick + 0.0015)), -0.012, 0), _hung[pounds])


func _ask(pounds: float) -> String:
	var held := Hands.carried(self)
	if held != null and held.id == StringName("gym_plate:" + GymIron.name_of(pounds)):
		return "Hang up the %s lb plate" % GymIron.name_of(pounds)
	return "Take a %s lb plate" % GymIron.name_of(pounds) if left[pounds] > 0 else ""


func _use(player: Player, pounds: float) -> void:
	if Hands.has(self, "gym_plate:" + GymIron.name_of(pounds)):
		Hands.of(player).discard()
		left[pounds] += 1
	elif left[pounds] > 0:
		left[pounds] -= 1
		Hands.of(player).take(GymIron.held_plate(pounds))
	_dress(pounds)
	sound("gym_training_plate", _hung[pounds].position, -8.0, randf_range(1.0, 1.15))
