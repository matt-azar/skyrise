extends Prop
## A table for folding. Put the warm load on it and fold it, a piece at a time.

const PIECES: Array[String] = ["#dfe6e4 r0.95", "#1c8a88 r0.95", "#d8602c r0.95", "#e8e0cc r0.95", "#20383c r0.95"]
const TOP := 0.9

var folded := 0

var _stack: Array[MeshInstance3D] = []
var _heap: Node3D
var _on_table := false
var _handle: Interactable


func _ready() -> void:
	remember()
	_heap = pivot(Vector3(-0.35, TOP, 0))
	for i: int in PIECES.size():
		ball(0.11, Vector3(0.05 * sin(i * 2.4), 0.04 + 0.04 * i, 0.05 * cos(i * 2.4)), PIECES[i], _heap).scale = Vector3(1.15, 0.5, 0.95)
		var flat := rounded(Vector3(0.26, 0.028, 0.2), 0.012, Vector3(0.35, TOP + 0.016 + 0.029 * i, 0), PIECES[i])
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
			Captions.say(self, "A table for folding. Something is done in dryer 5.")
	elif folded < PIECES.size():
		folded += 1
		sound("reststop_cloth", Vector3(0, TOP, 0), -8.0, randf_range(0.92, 1.08))
		if folded == PIECES.size():
			Captions.say(self, "Folded. Somebody will be glad.")
			fact("reststop_folded")
	else:
		Captions.say(self, "It can wait here. Everything does.")
	_show()


func _show() -> void:
	_handle.prompt = ("Put down the laundry" if Hands.has(self, "reststop_laundry") else "Look at the table") if not _on_table else ("Fold a piece" if folded < PIECES.size() else "Pat the pile")
	for i: int in PIECES.size():
		(_heap.get_child(i) as Node3D).visible = _on_table and i < PIECES.size() - folded
		_stack[i].visible = _on_table and i < folded


func _process(_delta: float) -> void:
	if not _on_table:
		_show()
