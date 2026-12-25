extends Prop
## A table for folding. Put the warm load on it and fold it, a piece at a time.

const Washer := preload("res://game/props/reststop/washer.gd")
const PIECES := 5
const TOP := 0.9

var folded := 0

var _stack: Array[MeshInstance3D] = []
var _heap: Node3D
var _on_table := false
var _handle: Interactable


func _ready() -> void:
	remember()
	_heap = pivot(Vector3(-0.35, TOP, 0))
	for i: int in PIECES:
		part(Washer.model("clothes", "heap_%d" % i), Vector3.ZERO, _heap) # The first lies on top.
		var flat := part(Washer.model("folded", "folded_%d" % i), Vector3(0.35, TOP + 0.001 + 0.029 * i, 0))
		flat.rotation.y = 0.05 * sin(i * 3.0)
		_stack.append(flat)
	_handle = handle("Fold", Vector3(1.2, 0.4, 0.6), Vector3(0, TOP + 0.15, 0), _use)
	_show()


func capture() -> Variant:
	return [_on_table, folded]


func restore(state: Variant) -> void:
	_on_table = bool(state[0])
	folded = int(state[1])
	_show()


func _use(player: Player) -> void:
	if not _on_table:
		if Hands.has(self, "reststop_laundry"):
			Hands.of(player).discard()
			_on_table = true
			folded = 0
		else:
			Captions.say(self, "A table for folding laundry. Dryer 5 has finished.")
	elif folded < PIECES:
		folded += 1
		sound("reststop_cloth", Vector3(0, TOP, 0), -8.0, randf_range(0.92, 1.08))
		if folded == PIECES:
			Captions.say(self, "The laundry is folded.")
			fact("reststop_folded")
	else:
		Captions.say(self, "The laundry is already folded.")
	_show()


func _show() -> void:
	_handle.prompt = ("Put down the laundry" if Hands.has(self, "reststop_laundry") else "Look at the table") if not _on_table else ("Fold a piece" if folded < PIECES else "Pat the pile")
	for i: int in PIECES:
		(_heap.get_child(i) as Node3D).visible = _on_table and i >= folded
		_stack[i].visible = _on_table and i < folded


func _process(_delta: float) -> void:
	if not _on_table:
		_show()
