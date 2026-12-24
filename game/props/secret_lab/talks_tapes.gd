extends Prop
## A rack for five tapes. Four are practice, by the staff, on each other. The fifth place
## was kept for the visitor.

const ORDER: Array[String] = ["dell", "crane", "tull", "nobody", "visitor"]
const STEP := 0.2

var here: Dictionary = {"dell": true, "crane": true, "tull": true, "nobody": true, "visitor": false}

var _boxes: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	for i: int in ORDER.size():
		var id := ORDER[i]
		var spot := pivot(Vector3((i - 2) * STEP, 0.02, 0.02))
		spot.rotation.x = 1.36
		var tape := LabTalksRecorder.hold(id)
		var mesh := tape.get_child(0)
		tape.remove_child(mesh)
		tape.free()
		(mesh as Node3D).position = Vector3(0, 0, -0.09)
		spot.add_child(mesh)
		_boxes[id] = spot
		_handles[id] = handle("", Vector3(0.18, 0.2, 0.09), Vector3((i - 2) * STEP, 0.11, 0.05), func(player: Player) -> void: _use(id, player))
	_show()
	FloorManager.when_complete(func() -> void: # One may have been left on the machine.
		var recorder := get_tree().get_first_node_in_group(LabTalksRecorder.GROUP) as LabTalksRecorder
		if recorder != null and here.get(recorder.tape, false):
			here[recorder.tape] = false
			_show())


func _use(id: String, player: Player) -> void:
	var hands := Hands.of(player)
	sound("lab_talks_thing_down", _boxes[id].position, -8.0, 0.8)
	if here[id]:
		here[id] = false
		hands.take(LabTalksRecorder.hold(id))
	elif Hands.has(self, "lab_talks_tape:" + id):
		hands.discard()
		here[id] = true
	_show()


func _show() -> void:
	for id: String in ORDER:
		_boxes[id].visible = here[id]
		_handles[id].enabled = here[id] or Hands.has(self, "lab_talks_tape:" + id)
		_handles[id].prompt = ("Take " if here[id] else "Put back ") + LabTalksRecorder.NAMES[id]


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 12 == 0 and LabTalksKit.distance(self) < 3.0:
		_show()
