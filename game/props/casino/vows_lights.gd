extends CasinoVowsProp
## The suite's lights: a brass starburst inside the door, bulbs along the ceiling and small
## stars over the bed. Low, bright and rose.

const LEVELS: Array[Array] = [["Low", 0.35, Color("ffc26b"), 0.0], ["Bright", 1.0, Color("ffd9a0"), 2.4], ["Rose", 0.8, Color("ff6f86"), 1.7]]
const HUB := Vector3(0, 3.05, 0)

var level := 0

var _rows: Array[CasinoBulbs] = []
var _light: OmniLight3D


func _ready() -> void:
	remember()
	join_remote(&"lights")
	var still := pivot(Vector3.ZERO)
	ball(0.11, HUB, BRASS, still)
	tube([HUB, Vector3(0, 3.75, 0)], 0.014, BRASS, still)
	var tips := PackedVector3Array()
	for i: int in 22:
		var up := 1.0 - 2.0 * (i + 0.5) / 22.0
		var way := Vector3(cos(i * 2.4) * sqrt(1.0 - up * up), up, sin(i * 2.4) * sqrt(1.0 - up * up))
		var tip := HUB + way * (0.5 if i % 2 == 0 else 0.36)
		tube([HUB, tip], 0.006, BRASS, still)
		tips.append(tip)
	merge_parts(still)
	_rows.append(CasinoBulbs.at(self, tips, Color.WHITE, 0.0, 0.026))
	var cove := PackedVector3Array()
	for side: float in [-7.8, 7.8]: # The room runs from 1.6 m behind this to 7.4 m before it.
		cove.append_array(PackedVector3Array([Vector3(side, 3.62, -1.4), Vector3(side, 3.62, 7.2)] if side < 0.0 else [Vector3(side, 3.62, 7.2), Vector3(side, 3.62, -1.4)]))
	_rows.append(CasinoBulbs.along(self, cove, 0.24, Color.WHITE, 0.0, 0.017, true))
	var stars := PackedVector3Array()
	var luck := RandomNumberGenerator.new()
	luck.seed = 61
	for i: int in 70:
		var turn := luck.randf() * TAU
		stars.append(Vector3(-5.35 + cos(turn) * 1.8 * sqrt(luck.randf()), 3.735, 4.3 + sin(turn) * 1.8 * sqrt(luck.randf())))
	_rows.append(CasinoBulbs.at(self, stars, Color.WHITE, 0.0, 0.011))
	_light = lamp(HUB - Vector3(0, 0.6, -1.6), Color.WHITE, 1.0, 8.5)
	_show()


func capture() -> Variant:
	return level


func restore(state: Variant) -> void:
	level = clampi(int(state), 0, 2)
	_show()


func work() -> void:
	level = (level + 1) % LEVELS.size()
	_show()
	Captions.say(self, "Lights: %s." % String(LEVELS[level][0]).to_lower(), 1.8)


func is_working() -> bool:
	return level > 0


func _show() -> void:
	for row: CasinoBulbs in _rows:
		row._paint.set_shader_parameter(&"color", LEVELS[level][2])
		row.dim(LEVELS[level][1])
	_light.light_color = LEVELS[level][2]
	_light.light_energy = LEVELS[level][3]
	_light.visible = float(LEVELS[level][3]) > 0.0
	tell_panel()
