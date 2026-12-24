extends Prop
## A row of folding theater seats. They fold themselves up when nobody sits in
## them, all but one with a broken spring.

const COUNT := 8
const PITCH := 0.56
const KEPT := 5 # The broken one, which stays down.
const UP := -1.25

var _cushions: Array[Node3D] = []
var _seats: Array[Seat] = []
var _down: Array[bool] = []


func _enter_tree() -> void:
	add_to_group(&"radio_drama_house")


func _ready() -> void:
	for i: int in COUNT:
		var cushion := pivot(Vector3((i - (COUNT - 1) / 2.0) * PITCH, 0.4, -0.17))
		rounded(Vector3(0.47, 0.085, 0.43), 0.036, Vector3(0, 0.02, 0.215), "radio_orange", cushion)
		rounded(Vector3(0.45, 0.024, 0.41), 0.01, Vector3(0, -0.03, 0.212), "radio_walnut", cushion)
		cylinder(0.014, 0.49, Vector3.ZERO, "metal_dark", cushion).rotation.z = PI / 2.0
		RadioParts.fuse(cushion)
		_cushions.append(cushion)
		var down := i == KEPT
		_down.append(down)
		cushion.rotation.x = 0.0 if down else UP
		var seat := get_node("Seat%d" % (i + 1)) as Seat
		_seats.append(seat)
		seat.used.connect(_on_sat.bind(i))
	set_process(false)


func is_down(which: int) -> bool:
	return _down[which]


## The tape of applause for a perfect show.
func applaud() -> void:
	sound("radio_applause", Vector3(0, 1.0, 0), 3.0)


func _on_sat(_player: Player, which: int) -> void:
	_fold(which, true)
	set_process(true)


## Runs only while somebody sits.
func _process(_delta: float) -> void:
	var taken := false
	for i: int in COUNT:
		if _seats[i].sitter != null:
			taken = true
		elif _down[i] and i != KEPT:
			_fold(i, false)
	set_process(taken)


func _fold(which: int, down: bool) -> void:
	if _down[which] == down:
		return
	_down[which] = down
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_cushions[which], "rotation:x", 0.0 if down else UP, 0.22 if down else 0.45)
	if not down:
		tween.tween_callback(sound.bind("radio_seat", _cushions[which].position, -6.0, randf_range(0.92, 1.1)))
