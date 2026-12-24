extends MoonSuitsWorks
## Eight batteries and a dial that tries them one at a time.

const VOLTS: Array[float] = [2.10, 2.08, 2.11, 2.05, 2.10, 2.02, 2.40, 2.09]
const NOTES := {5: "Six is tired. So is everybody.", 6: "Seven never needs charging. E.P. has stopped asking."}

var picked := 0

var _knob: Node3D
var _hand: Node3D
var _shown := 0.0


func _ready() -> void:
	for i: int in 8:
		sign_words(str(i + 1), 0.06, Vector3(-0.63 + 0.18 * i, 0.29, 0.434), INK if i != 6 else Color("c4501c"))
	_hand = needle(Vector3(0.18, 0.86, 0.184), 0.10, "VOLTS")
	_knob = pivot(Vector3(0.48, 0.86, 0.19))
	cylinder(0.032, 0.03, Vector3(0, 0, 0.015), BLACK, _knob).rotation.x = PI / 2.0
	box(Vector3(0.006, 0.03, 0.004), Vector3(0, 0.016, 0.031), PANEL, _knob)
	for i: int in 8:
		var a := deg_to_rad(120.0 - 240.0 * i / 7.0)
		sign_words(str(i + 1), 0.018, Vector3(0.48 - sin(a) * 0.055, 0.86 + cos(a) * 0.055, 0.191))
	tape("BATTERIES    TRY ANY", 0.02, Vector3(0.35, 0.705, 0.182))
	handle("Try the next battery", Vector3(0.24, 0.24, 0.12), Vector3(0.48, 0.86, 0.21), func(_player: Player) -> void: _next())
	join()
	_show()


func _next() -> void:
	picked = (picked + 1) % 8
	sound("moon_suits_click", _knob.position, -6.0, 0.9)
	_show()
	if NOTES.has(picked):
		Captions.say(self, NOTES[picked])


func _show() -> void:
	_knob.rotation.z = deg_to_rad(120.0 - 240.0 * picked / 7.0)
	set_process(true)


func _process(delta: float) -> void:
	var goal := (VOLTS[picked] - 1.6) / 1.0
	_shown = lerpf(_shown, goal, 1.0 - exp(-7.0 * delta))
	point(_hand, _shown)
	if absf(_shown - goal) < 0.001:
		set_process(false)
