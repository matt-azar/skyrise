extends Prop
## Depths and warnings painted on the deck, in the floor's own coordinates.

const INK_COLOR := Color("1c2b4a")


func _ready() -> void:
	var made := [
		["3.6 M  DEEP", 0.16, -9.0], ["3.6 M", 0.16, -5.0], ["2.4 M", 0.16, 0.0], ["1.2 M", 0.16, 4.2], ["1.2 M  SHALLOW", 0.16, 10.0],
	]
	for mark: Array in made: # Read from the deck, facing the water
		_flat(mark[0], mark[1], Vector3(10.02, 0.004, mark[2]), PI / 2.0 + PI)
		_flat(mark[0], mark[1], Vector3(18.68, 0.004, mark[2]), PI / 2.0)
	_flat("NO DIVING", 0.2, Vector3(15.6, 0.004, 13.1), PI)
	_flat("NO RUNNING", 0.2, Vector3(9.3, 0.004, 5.8), 0.0)
	for lane: int in 3:
		_flat(str(lane + 1), 0.34, Vector3(GymPool.LANES[lane], 0.004, 13.05) if lane > 0 else Vector3(12.45, 0.004, 13.05), PI)


func _flat(text: String, high: float, at: Vector3, turn: float) -> void:
	var label := words(text, high * 1.4, at, INK_COLOR, "round")
	label.basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -PI / 2.0)
	label.visibility_range_end = 26.0
