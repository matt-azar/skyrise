class_name SecurityIntake
extends Prop
## The board that shows how far a visitor has been processed. The machines in
## the room report to it. No step waits for another.

signal changed
signal called(number: int)

const GROUP := &"security_intake"
const STEPS: Array[StringName] = [&"ticket", &"form", &"bag", &"arch", &"photo", &"fingers"]
const NAMES: Array[String] = ["NUMBER", "FORM", "BAG", "ARCH", "FACE", "FINGERS"]
const FIRST := 48
const WAIT := 5.0 # Seconds for each number.
const LIT := "#e0a040 g2.2"
const DARK := "#3a2c18 r0.3"

var done: Array[StringName] = []
## The visitor's number, or 0 before they have one.
var number := 0
var visits := 0
var serving := FIRST - 3
## What the form says, by question.
var answers: Dictionary = {}

var _bulbs: Array[MeshInstance3D] = []
var _count := 0.0


static func of(node: Node) -> SecurityIntake:
	return node.get_tree().get_first_node_in_group(GROUP) as SecurityIntake


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	for i: int in STEPS.size():
		var x := (i - 2.5) * 0.36
		_bulbs.append(cylinder(0.045, 0.03, Vector3(x, 0.02, 0.06), DARK))
		_bulbs[i].rotation.x = PI / 2.0
		words(str(i + 1), 0.09, Vector3(x, 0.17, 0.05), Color("dfe6dc"), "sign")
		words(NAMES[i], 0.055, Vector3(x, -0.12, 0.05), Color("dfe6dc"), "sign")
	words("HOW FAR ALONG YOU ARE", 0.075, Vector3(0, 0.33, 0.05), Color("e0b060"), "sign")
	words("SOMEBODY IS LOOKING AFTER YOU.", 0.05, Vector3(0, -0.29, 0.05), Color("9fb0a6"), "sign")
	_show()


func capture() -> Variant:
	return {"done": done.map(func(step: StringName) -> String: return String(step)), "number": number, "visits": visits, "serving": serving, "answers": answers}


func restore(state: Variant) -> void:
	done.clear()
	for step: Variant in state.get("done", []):
		done.append(StringName(String(step)))
	number = int(state.get("number", 0))
	visits = int(state.get("visits", 0))
	serving = int(state.get("serving", FIRST - 3))
	answers = state.get("answers", {})
	_show()
	changed.emit()


## A new number, and everything from the beginning.
func begin() -> int:
	done.clear()
	number = FIRST + visits * 3
	serving = number - 3
	visits += 1
	_count = 0.0
	finish(&"ticket")
	return number


func finish(step: StringName) -> void:
	if step in done:
		return
	done.append(step)
	sound("click", _bulbs[STEPS.find(step)].position, -8.0, 0.8)
	_show()
	changed.emit()


func missing() -> Array[String]:
	var left: Array[String] = []
	for i: int in STEPS.size():
		if STEPS[i] not in done:
			left.append(NAMES[i].to_lower())
	return left


func _show() -> void:
	for i: int in _bulbs.size():
		(_bulbs[i].mesh as CylinderMesh).material = Blocks.material(LIT if STEPS[i] in done else DARK)
	set_process(serving < number)


func _process(delta: float) -> void:
	_count += delta
	if _count < WAIT:
		return
	_count = 0.0
	serving += 1
	called.emit(serving)
	changed.emit()
	set_process(serving < number)
