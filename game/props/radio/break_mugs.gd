extends Prop
## Mugs on hooks under a shelf. Each belongs to somebody.

const GAP := 0.125

@export var names := "DEL|IVY|HALFLIGHT|NO. 1 DAD"
@export var colors := "#b8532a|#f4f0e6|#e8dcc0|#1f4a4c"

var _here: Array = []
var _pegs: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in names.split("|").size():
		_here.append(true)
		var at := Vector3((i - (names.split("|").size() - 1) / 2.0) * GAP, 0, 0)
		var peg := pivot(at)
		var mug := BreakMug.shape(names.split("|")[i], colors.split("|")[i])
		peg.add_child(mug)
		Blocks.light_from_probes(mug)
		_pegs.append(peg)
		_handles.append(handle("Take the mug", Vector3(0.11, 0.12, 0.12), at + Vector3(0, 0.05, 0), _on_used.bind(i)))
	_show()


func capture() -> Variant:
	return _here


func restore(state: Variant) -> void:
	_here = (state as Array).duplicate()
	_show()


func _on_used(player: Player, which: int) -> void:
	var hands := Hands.of(player)
	var held := hands.item as BreakMug
	if held != null and not _here[which]:
		if held.data.words != names.split("|")[which]:
			Captions.say(self, "That mug goes on another hook.")
			return
		hands.discard()
		_here[which] = true
	elif _here[which]:
		_here[which] = false
		hands.take(BreakMug.new(names.split("|")[which], colors.split("|")[which]))
	sound("click", _pegs[which].position, -10.0, 0.7)
	_show()


func _show() -> void:
	for i: int in _pegs.size():
		_pegs[i].visible = _here[i]


func _process(_delta: float) -> void:
	var held := Hands.carried(self) as BreakMug
	for i: int in _handles.size():
		_handles[i].enabled = _here[i] or held != null
		_handles[i].prompt = "Take the mug" if _here[i] else "Hang up the mug"
