extends Prop
## The executive producer's desk. The drawers open toward the chair, and the
## intercom is answered.

const DRAWERS: Array[Array] = [[Vector3(-0.66, 0.6, -0.39), "memo_ghost", "top drawer"], [Vector3(-0.66, 0.4, -0.39), "memo_shows", "middle drawer"],
		[Vector3(-0.66, 0.2, -0.39), "memo_resign", "bottom drawer"], [Vector3(0.66, 0.6, -0.39), "memo_fan", "right drawer"]]
const ANSWERS := 4

var _open: Array[bool] = [false, false, false, false]
var _fronts: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _notes: Array[Document] = []
var _voice: Voice
var _asked := 0
var _lamp: MeshInstance3D


func _ready() -> void:
	remember()
	for i: int in DRAWERS.size():
		var front := pivot(DRAWERS[i][0])
		front.rotation.y = PI # Its own +Z is toward the chair.
		_fronts.append(front)
		_notes.append(null)
		rounded(Vector3(0.44, 0.18, 0.02), 0.005, Vector3(0, 0, 0.012), "#a87044 r0.45", front)
		box(Vector3(0.42, 0.01, 0.4), Vector3(0, -0.075, -0.2), "#7a4c2c r0.6", front)
		for side: float in [-0.205, 0.205]:
			box(Vector3(0.01, 0.12, 0.4), Vector3(side, -0.02, -0.2), "#7a4c2c r0.6", front)
		tube([Vector3(-0.06, 0, 0.022), Vector3(-0.055, 0, 0.045), Vector3(0.055, 0, 0.045), Vector3(0.06, 0, 0.022)], 0.006, "#b08a45 r0.3 m1", front)
		_handles.append(handle("Open the " + String(DRAWERS[i][2]), Vector3(0.44, 0.18, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void: _set_open(i, not _open[i]), front))
	_voice = Voice.add_to(self, Vector3(0.62, 0.85, 0.1), -6.0)
	_lamp = ball(0.008, Vector3(0.7, 0.835, 0.02), "#ff3a24 g3")
	_lamp.hide()
	handle("Call the outer office", Vector3(0.24, 0.12, 0.18), Vector3(0.62, 0.82, 0.08), func(_player: Player) -> void:
		if _voice.is_speaking():
			return
		sound("button", Vector3(0.62, 0.82, 0.08), -10.0)
		_voice.speak("tv_tapes/intercom_%d" % (_asked % ANSWERS + 1))
		_asked += 1)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	for i: int in mini(_open.size(), (state as Array).size()):
		_set_open(i, bool(state[i]), true)


func _process(_delta: float) -> void:
	_lamp.visible = _voice.is_speaking()


func _set_open(which: int, now: bool, instant := false) -> void:
	_open[which] = now
	_handles[which].prompt = ("Close the " if now else "Open the ") + String(DRAWERS[which][2])
	if now and _notes[which] == null:
		var note := Document.new()
		note.text = "tv_tapes/" + String(DRAWERS[which][1])
		note.position = Vector3(0, -0.066, -0.17)
		_fronts[which].add_child(note)
		_notes[which] = note
	elif not now and _notes[which] != null:
		_notes[which].queue_free()
		_notes[which] = null
	var z := -0.39 - (0.32 if now else 0.0)
	if instant:
		_fronts[which].position.z = z
		return
	sound("tv_drawer", _fronts[which].position, -8.0)
	create_tween().tween_property(_fronts[which], "position:z", z, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
