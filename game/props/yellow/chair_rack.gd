extends YellowProp
## Folded chairs on a rolling rack. It remembers where the ones taken from it were opened.

const FULL := 8

var left := FULL

var _stack: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	piece("furniture/rack")
	for i: int in FULL:
		var one := pivot(Vector3(0, 0.12, -0.24 + i * 0.065))
		YellowChair.folded_parts(one, Vector3.ZERO)
		_stack.append(one)
	_handle = handle("", Vector3(0.5, 1.1, 0.62), Vector3(0, 0.6, 0), _use)
	_show()


func _process(_delta: float) -> void:
	var full_hands := Hands.has(self, "yellow_chair")
	_handle.prompt = "Put the chair back" if full_hands else "Take a folding chair"
	_handle.enabled = left < FULL if full_hands else left > 0


func _use(by: Player) -> void:
	if Hands.has(self, "yellow_chair"):
		Hands.of(by).discard()
		left += 1
	else:
		left -= 1
		give(by, YellowChair.folded())
	sound("yellow_chair", Vector3.UP * 0.5, -9.0, 1.1)
	_show()


func _show() -> void:
	for i: int in FULL:
		_stack[i].visible = i < left


func capture() -> Variant:
	var out: Array = []
	for node: Node in get_tree().get_nodes_in_group(&"yellow_chair"):
		var chair := node as YellowChair
		if chair.loose and not chair.is_queued_for_deletion():
			out.append([chair.position.x, chair.position.z, chair.rotation.y])
	return out


func restore(state: Variant) -> void:
	var out: Array = state
	left = clampi(FULL - out.size(), 0, FULL)
	_show()
	for one: Array in out:
		FloorManager.when_complete(YellowChair.set_out.bind(self, Vector3(one[0], 0, one[1]), float(one[2])))
