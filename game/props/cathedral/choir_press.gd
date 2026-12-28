class_name CathedralChoirPress
extends Prop
## The music press in the south aisle: two doors, and the choir's part books behind
## them. Each shelf hands out something Dr. Hale wrote in one.

const NOTES: Array[String] = [
	"Treble part, Tallis. In pencil: “Tenors enter four beats later.”",
	"Alto part, Gibbons. In pencil: “E natural.”",
	"Tenor part, Adeste Fideles. In pencil: “Breathe after ‘triumphant’.”",
	"Bass part, plainsong. In pencil: “Stagger the breathing.”",
	"Treble part, second copy, Tallis. In pencil: “Practice is Thursday at four.”",
]

var is_open := false

var _doors: Array[Node3D] = []
var _latch: Interactable
var _shelf: Interactable
var _shut: Interactable
var _next := 0


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(side * 0.586, 0.12, 0.4045))
		rounded(Vector3(0.583, 1.02, 0.026), 0.006, Vector3(-side * 0.2925, 0.51, 0), "cathedral_oak_loose", hinge)
		for y: float in [0.27, 0.75]: # A sunk panel in a molding
			var middle := Vector3(-side * 0.30, y, 0.0135)
			box(Vector3(0.36, 0.38, 0.003), middle, "cathedral_oak_dark", hinge)
			for way: float in [-1.0, 1.0]:
				rounded(Vector3(0.022, 0.402, 0.018), 0.006, middle + Vector3(way * 0.19, 0, 0.003), "cathedral_oak_loose", hinge)
				rounded(Vector3(0.402, 0.022, 0.017), 0.006, middle + Vector3(0, way * 0.20, 0.003), "cathedral_oak_loose", hinge)
		ball(0.014, Vector3(-side * 0.555, 0.51, 0.028), "cathedral_iron", hinge)
		_doors.append(hinge)
	_latch = handle("", Vector3(1.1, 1.0, 0.06), Vector3(0, 0.63, 0.42), func(_player: Player) -> void: _swing(true))
	_shelf = handle("Look through the part books", Vector3(1.04, 0.95, 0.2), Vector3(0, 0.63, 0.3), func(_player: Player) -> void:
		sound("cathedral_choir_page", Vector3(0, 0.8, 0.4), -4.0)
		Captions.say(self, NOTES[_next % NOTES.size()], 5.0)
		_next += 1)
	_shut = handle("Close the press", Vector3(1.1, 0.12, 0.14), Vector3(0, 1.17, 0.40), func(_player: Player) -> void: _swing(false))
	_swing(false, true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_latch.prompt = "Open the music press"
	for each: Interactable in [_latch, _shelf, _shut]:
		each.enabled = now != (each == _latch)
		each.collision_layer = Interactable.LAYER if each.enabled else 0 # Or it would still be in the way.
	for i: int in 2:
		var turn := deg_to_rad(108.0) * (-1.0 if i == 0 else 1.0) if now else 0.0
		if instant:
			_doors[i].rotation.y = turn
		else:
			create_tween().tween_property(_doors[i], ^"rotation:y", turn, 0.6).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("door_open" if now else "door_close", Vector3(0, 0.7, 0.4), -10.0, 1.2)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
