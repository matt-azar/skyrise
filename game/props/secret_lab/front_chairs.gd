extends Prop
## Three chairs of different heights, for somebody whose size was not known, and a
## board that counts which one was sat in.

const HEIGHTS: Array[String] = ["LOW", "MIDDLE", "HIGH"]
const APART := 0.85

var sat: Array = [0, 0, 0]

var _counts: Array[Label3D] = []


func _ready() -> void:
	remember()
	part(LabFrontKit.picture("chairs"), Vector3(-0.38, 1.56, -0.442))
	for i: int in 3:
		words(HEIGHTS[i], 0.04, Vector3(0.23 + i * 0.22, 1.67, -0.442), LabFrontKit.INK, "sign").visibility_range_end = 12.0
		_counts.append(words("0", 0.13, Vector3(0.23 + i * 0.22, 1.54, -0.442), Color("2d3d6e"), "hand"))
		var seat := get_node_or_null("Seat%d" % (i + 1)) as Seat
		if seat != null:
			seat.used.connect(func(_player: Player) -> void:
				sat[i] += 1
				sound("pen_scratch", Vector3(0.4, 1.5, -0.4), -10.0)
				_show())


func capture() -> Variant:
	return sat


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), 3):
		sat[i] = int(state[i])
	_show()


func _show() -> void:
	for i: int in 3:
		_counts[i].text = str(sat[i])
