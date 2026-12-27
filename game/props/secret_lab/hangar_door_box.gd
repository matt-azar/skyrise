class_name LabHangarDoorBox
extends Prop
## The three buttons for the bay doors. One box stands in the gallery and one hangs
## on the wall beside the doors.

## Hangs on a wall instead of standing on its post.
@export var hangs := false

var buttons: Array[Interactable] = []

var _doors: LabHangarDoors
var _lamps: Array[MeshInstance3D] = []
var _caps: Array[Node3D] = []
var _voice: Voice


func _ready() -> void:
	var face := pivot(Vector3(0, 1.32, 0.075) if hangs else Vector3(0, 1.0, 0.03))
	face.rotation_degrees.x = 0.0 if hangs else -58.0
	LabHangarKit.model(face, "button_box")
	LabHangarKit.faces(face, [["door_plate", Vector2(0.42, 0.4), Vector3(0, 0, 0.0035)]])
	for i: int in 3:
		var x := -0.13 + i * 0.13
		var cap := pivot(Vector3(x, -0.005, 0.02), face)
		LabHangarKit.model(cap, "button_cap")[0].material_override = Blocks.material(["#4d7a52 r0.4", "#2a2a2a r0.4", LabHangarKit.MAGENTA][i])
		_caps.append(cap)
		buttons.append(handle(["Open the bay doors", "Stop the doors", "Shut the bay doors"][i], Vector3(0.11, 0.12, 0.08), Vector3(x, -0.005, 0.03), _press.bind(i), face))
		_lamps.append(LabHangarKit.pilot(self, face, Vector2(-0.115 + i * 0.115, 0.108), 0.013))
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0), -2.0)
	FloorManager.when_complete(_link)


func _link() -> void:
	_doors = LabHangarDoors.on(self)
	if _doors != null:
		_doors.moved.connect(_show)
	_show()


func _press(_player: Player, which: int) -> void:
	sound("button", Vector3(0, 1.1, 0.1), -4.0)
	var press := create_tween()
	press.tween_property(_caps[which], "position:z", 0.01, 0.06)
	press.tween_property(_caps[which], "position:z", 0.02, 0.15)
	if _doors == null:
		return
	if which == 1:
		_doors.stop()
	elif which == 2 and _doors.is_away:
		Captions.say(self, "The doors stay open while the Article is out.", 3.0)
	else:
		var opens := which == 0
		if opens and not _doors.wants_open and not hangs:
			_voice.speak("lab_hangar/rourke_doors")
		var lab := SecretLab.of(self)
		if lab != null:
			lab.tell(&"door_wanted", {"open": opens})
		else:
			_doors.want(opens)
	_show()


func _show() -> void:
	var known := _doors != null
	LabHangarKit.light(_lamps[0], known and _doors.open <= 0.0 and not _doors.is_moving, LabHangarKit.LAMP_GREEN)
	LabHangarKit.light(_lamps[1], known and _doors.is_moving)
	LabHangarKit.light(_lamps[2], known and _doors.open >= 1.0 and not _doors.is_moving, LabHangarKit.LAMP_RED)
