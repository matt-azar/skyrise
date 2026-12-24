class_name MobyTownSafe
extends Prop
## The owners' iron safe. It isn't locked: nobody on the island would, and there is a Bible on top of
## the money.

const ANGLE := 112.0

var is_open := false

var _hinge: Node3D
var _door: Interactable
var _money: Interactable
var _counted := 0


func _ready() -> void:
	var iron := "#23292b r0.55 m0.45"
	_hinge = pivot(Vector3(-0.355, 0.51, 0.28))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.7, 0.88, 0.06), 0.008, Vector3(0.355, 0, 0.03), iron)
	made.box(Vector3(0.56, 0.72, 0.012), Vector3(0.355, 0, 0.064), "#2b3335 r0.55 m0.45")
	for x: float in [0.06, 0.65]:
		for y: float in [-0.38, -0.13, 0.13, 0.38]:
			made.ball(Vector3(0.026, 0.026, 0.016), Vector3(x, y, 0.063), "#9a7a3e r0.4 m0.85", Vector3.ZERO, 8)
	made.cylinder(0.035, 0.02, Vector3(0.52, 0.05, 0.08), "#9a7a3e r0.4 m0.85", Vector3(90, 0, 0))
	made.tube([Vector3(0.52, 0.05, 0.09), Vector3(0.52, 0.05, 0.12), Vector3(0.52, -0.05, 0.12)], 0.009, "#9a7a3e r0.4 m0.85")
	part(made.build(), Vector3.ZERO, _hinge)
	var plate := words("PELEG & BILDAD", 0.035, Vector3(0.355, 0.24, 0.072), Color("b89a58"), "serif_bold", _hinge)
	plate.visibility_range_end = 7.0
	var tray := BowlingAssembly.new()
	for i: int in 26:
		tray.cylinder(0.013, 0.003, Vector3(0.05 + sin(i * 2.1) * 0.05, 0.225 + (i % 5) * 0.003, cos(i * 2.7) * 0.05), "#8f8b80 r0.4 m0.8" if i % 3 else "#8a5a38 r0.45 m0.7", Vector3(sin(i) * 14.0, 0, cos(i) * 14.0), 12)
	part(tray.build(), Vector3.ZERO)
	_door = handle("", Vector3(0.7, 0.88, 0.08), Vector3(0.355, 0, 0.04), func(_player: Player) -> void: _swing(not is_open), _hinge)
	_money = handle("Count the money", Vector3(0.5, 0.26, 0.24), Vector3(0, 0.2, 0.16), _count)
	remember()
	_swing(false, true)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_door.prompt = "Close the safe" if now else "Open the safe"
	_money.enabled = now
	var turn := deg_to_rad(-ANGLE) if now else 0.0
	if instant:
		_hinge.rotation.y = turn
		return
	sound("moby_town_safe_open" if now else "moby_town_safe_shut", Vector3(0, 0.5, 0.3), -4.0)
	create_tween().tween_property(_hinge, "rotation:y", turn, 0.7).set_trans(Tween.TRANS_SINE)


func _count(_player: Player) -> void:
	sound("moby_town_coins", Vector3(0, 0.25, 0.1), -6.0)
	Captions.say(self, ["Eleven dollars, and a button that Bildad has entered as a coin.", "Still eleven dollars. The button has gone up."][mini(_counted, 1)])
	_counted += 1
