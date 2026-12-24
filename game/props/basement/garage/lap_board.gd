extends Prop
## The attendants' chalkboard of laps, facing +Z. Beat one of them and it is on it.

const TIMES := {"Ivy": 36.4, "Sal": 41.0, "Moe": 44.7, "Big Dennis": 62.3}
const CHALK := Color("e8d9a0")

var _yours: Label3D
var _laps: Label3D


func _ready() -> void:
	var size := Vector2(0.95, 1.125)
	box(Vector3(size.x + 0.09, size.y + 0.09, 0.03), Vector3(0, 0, 0.015), "#6b4322 r0.6")
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = GarageCar.picture("laps.webp", 0.95)
	part(quad, Vector3(0, 0, 0.032))
	box(Vector3(size.x, 0.025, 0.06), Vector3(0, -size.y / 2.0 - 0.02, 0.05), "#6b4322 r0.6")
	box(Vector3(0.06, 0.012, 0.012), Vector3(0.2, -size.y / 2.0, 0.055), "#e8e4d6 r1")
	_yours = words("", 0.095, Vector3(0, -0.275, 0.035), CHALK, "hand")
	_laps = words("", 0.06, Vector3(0, -0.42, 0.035), Color("9fb0a0"), "hand")
	Blocks.light_from_probes(self)
	Facts.fact_changed.connect(_on_fact)
	_show()


func _on_fact(id: String, _value: Variant) -> void:
	if id.begins_with("garage:"):
		_show()


func _show() -> void:
	var best: float = Facts.value(GarageLap.BEST, 0.0)
	if best <= 0.0:
		_yours.text = "You     - : - -"
		_laps.text = "take the red one"
		return
	_yours.text = "You     %s" % GarageLap.clock(best)
	var beaten := 0
	for who: String in TIMES:
		if best < float(TIMES[who]):
			beaten += 1
	_laps.text = ["Dennis was carrying soup", "not last", "Moe wants a rematch", "Sal wants a rematch", "she says well done"][beaten]
