extends Prop
## The shelves behind the bar. The cupboard doors open, and the labels are worth reading.

const DOOR := Vector3(0.56, 0.72, 0.022)
const DOORS: Array[float] = [-1.89, -1.31, 1.31, 1.89]
const LABELS: Array[String] = [
	"Thornley Reserve. \"Bottled when it was ready.\"",
	"Kestrel & Daughter, dry sherry. The daughter signed it.",
	"Halloran's Tonic Wine. Two spoonfuls, says the label. Somebody has crossed out \"spoonfuls\".",
	"A bottle with no label. It is the emptiest one.",
	"St. Orrin Brandy. A present. The card says: For the view.",
	"Greaves' Crème de Rien. It tastes of nothing, for a great deal of money.",
	"Pell Gin, a full case of it. Someone was expecting a crowd.",
	"Every bottle has been dusted. The shelf under them has not.",
]

var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _open: Array[bool] = [false, false, false, false]
var _read := 0


func _ready() -> void:
	remember()
	for i: int in DOORS.size():
		var side := -1.0 if i % 2 == 0 else 1.0 # Pairs open away from each other.
		var hinge := pivot(Vector3(DOORS[i] + side * DOOR.x / 2.0, 0.5, 0.205))
		var middle := Vector3(-side * DOOR.x / 2.0, 0, 0)
		rounded(DOOR, 0.006, middle, "pent_walnut", hinge)
		for step: int in 3:
			box(Vector3(0.4 - step * 0.11, 0.007, 0.004), middle + Vector3(0, 0.28 - step * 0.03, 0.013), "pent_brass", hinge)
		rounded(Vector3(0.016, 0.16, 0.022), 0.006, middle + Vector3(-side * (DOOR.x / 2.0 - 0.04), 0, 0.022), "pent_brass", hinge)
		_hinges.append(hinge)
		_handles.append(handle("Open the cupboard", DOOR + Vector3(0, 0, 0.05), middle, func(_player: Player) -> void:
			_swing(i, not _open[i]), hinge))
	handle("Read a label", Vector3(1.7, 0.95, 0.12), Vector3(0, 1.6, 0.1), func(_player: Player) -> void:
		Captions.say(self, LABELS[_read % LABELS.size()], 4.5)
		_read += 1)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	for i: int in (state as Array).size():
		_swing(i, bool(state[i]), true)


func _swing(i: int, now: bool, instant := false) -> void:
	_open[i] = now
	_handles[i].prompt = "Close the cupboard" if now else "Open the cupboard"
	var turn := (1.0 if i % 2 == 1 else -1.0) * deg_to_rad(100.0) if now else 0.0
	if instant:
		_hinges[i].rotation.y = turn
		return
	sound("door_open" if now else "door_close", _hinges[i].position, -16.0, 1.35)
	create_tween().tween_property(_hinges[i], "rotation:y", turn, 0.45).set_trans(Tween.TRANS_SINE)
