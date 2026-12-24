extends Prop
## A row of folding theater seats. They fold themselves up when nobody sits in
## them, all but one.

const COUNT := 8
const PITCH := 0.56
const KEPT := 5 # This one stays down.
const UP := -1.25

var _cushions: Array[Node3D] = []
var _seats: Array[Seat] = []
var _down: Array[bool] = []
var _clapping := false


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


## A perfect show brings the house down, and then the house goes home.
func applaud() -> void:
	sound("radio_applause", Vector3(0, 1.0, 0), 3.0)
	_clapping = true
	create_tween().tween_callback(func() -> void: _clapping = false).set_delay(8.5)
	for i: int in COUNT:
		create_tween().tween_callback(_fold.bind(i, true, false)).set_delay(0.1 + 0.07 * absi(i - 3))
		if i != KEPT:
			create_tween().tween_callback(_leave_seat.bind(i)).set_delay(6.4 + 0.23 * ((i * 5) % COUNT))


func _leave_seat(which: int) -> void:
	if _seats[which].sitter == null:
		_fold(which, false)


func _on_sat(_player: Player, which: int) -> void:
	_fold(which, true)
	if which == KEPT and not Facts.has("radio_drama.still_warm"):
		Facts.put("radio_drama.still_warm")
		Captions.say(self, "It was already down. It is still warm.")
	set_process(true)


## Runs only while somebody sits.
func _process(_delta: float) -> void:
	var taken := false
	for i: int in COUNT:
		if _seats[i].sitter != null:
			taken = true
		elif _down[i] and i != KEPT and not _clapping:
			_fold(i, false)
	set_process(taken)


func _fold(which: int, down: bool, heard := true) -> void:
	if _down[which] == down:
		return
	_down[which] = down
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_cushions[which], "rotation:x", 0.0 if down else UP, 0.22 if down else 0.45)
	if heard and not down:
		tween.tween_callback(sound.bind("radio_seat", _cushions[which].position, -6.0, randf_range(0.92, 1.1)))
