class_name LullFrontCashCarrier
extends Prop
## A cash carrier: a cup on a wire that flies to the office and comes back with a slip.
## The office is through the wall, and answers. The origin is on the counter's top.

const LOW := Vector3(0, 0.62, 0)
const SLIPS: Array[Array] = [
	["RECEIVED", "one empty cup", "Change: none"], ["RECEIVED", "one empty cup, again", "Change: patience"],
	["TO THE COUNTER", "We close at six. We open at nine. Same night.", "A.L."], ["CREDIT", "2 yds. moonlight, returned, too long", "$0.00"],
	["MEMO", "Velvet is not for sale. Velvet is a door.", "Burn this"], ["RECEIPT", "one tune, whistled", "Paid in full"],
	["TO THE COUNTER", "Who is this?", "A.L."],
]

@export var far := Vector3(-2.6, 1.55, 0.35) # From the origin, where the wire goes through the wall.

var sent := 0

var _cup: Node3D
var _slip: Node3D
var _handle: Interactable
var _busy := false


func _ready() -> void:
	remember()
	var still := pivot(Vector3.ZERO)
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.055, 0.012), Vector2(0.018, 0.024), Vector2(0.012, 0.6), Vector2(0.012, 0.72), Vector2(0, 0.73)], Vector3.ZERO, LullFront.BRASS, still)
	tube([LOW + Vector3(0, 0.07, 0), far + Vector3(0, 0.07, 0)], 0.0025, LullFront.IRON, still)
	var out := far + (far - LOW).normalized() * 0.02
	var plate := cylinder(0.12, 0.02, out + Vector3(0, 0.02, 0), LullFront.BRASS, still)
	plate.rotation.z = PI / 2.0
	plate = cylinder(0.085, 0.024, out + Vector3(0, 0.02, 0), "#08080a r1", still)
	plate.rotation.z = PI / 2.0
	LullFront.merge(still)
	_cup = pivot(LOW)
	lathe([Vector2(0, -0.075), Vector2(0.03, -0.072), Vector2(0.034, -0.06), Vector2(0.034, 0.01), Vector2(0.037, 0.012), Vector2(0.037, 0.022), Vector2(0, 0.024)], Vector3.ZERO, LullFront.WOOD, _cup)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.025, 0.02, 0), Vector3(side * 0.025, 0.06, 0)], 0.003, LullFront.BRASS, _cup)
		var wheel := cylinder(0.012, 0.006, Vector3(side * 0.025, 0.075, 0), LullFront.BRASS, _cup)
		wheel.rotation.x = PI / 2.0
	tube([Vector3(0, -0.075, 0), Vector3(0, -0.2, 0)], 0.002, "#e2d6b4 r0.9", _cup)
	ball(0.012, Vector3(0, -0.205, 0), LullFront.WOOD, _cup)
	_slip = pivot(Vector3(0.02, 0.05, 0), _cup)
	box(Vector3(0.05, 0.06, 0.001), Vector3.ZERO, "#efe6cc r0.9", _slip).rotation.z = 0.2
	_slip.hide()
	_handle = handle("Pull the cord", Vector3(0.18, 0.34, 0.18), LOW + Vector3(0, -0.08, 0), _use)


func _use(player: Player) -> void:
	if _busy:
		return
	if _slip.visible:
		_slip.hide()
		_handle.prompt = "Pull the cord"
		Hands.of(player).take(_paper(sent - 1))
		sound("page", LOW, -10.0, 1.2)
		return
	_busy = true
	_handle.enabled = false
	sent += 1
	sound("jazz_front_carrier", LOW, -3.0)
	var tween := create_tween()
	tween.tween_property(_cup, "position", far, 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_cup.hide)
	tween.tween_interval(2.4)
	tween.tween_callback(func() -> void:
		_cup.show()
		_slip.show()
		sound("jazz_front_carrier", far, -4.0, 1.1))
	tween.tween_property(_cup, "position", LOW, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		_busy = false
		_handle.enabled = true
		_handle.prompt = "Take the slip")


func _paper(number: int) -> Held:
	var lines: Array = SLIPS[number % SLIPS.size()]
	var held := Held.new(&"jazz_slip", "Slip from the office", Vector3(0.09, 0.004, 0.12))
	box(Vector3(0.09, 0.0008, 0.12), Vector3(0, 0.0004, 0), "#efe6cc r0.9", held)
	for line: Array in [["A. LULL & CO.", 0.0075, -0.048, "deco"], [lines[0], 0.009, -0.03, "typed"], [lines[1], 0.0115, 0.002, "hand"], [lines[2], 0.0095, 0.043, "typed"]]:
		var label := words(line[0], line[1], Vector3(0, 0.0012, line[2]), LullFront.INK, line[3], held)
		label.rotation.x = -PI / 2.0
		label.width = 0.08 / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0.05, -0.05, -0.2))
	held.mass = 0.002
	return held


func capture() -> Dictionary:
	return {"sent": sent, "slip": _slip.visible}


func restore(state: Dictionary) -> void:
	sent = int(state.get("sent", 0))
	_slip.visible = bool(state.get("slip", false)) and sent > 0
	_handle.prompt = "Take the slip" if _slip.visible else "Pull the cord"
