class_name MobyChapelCupboard
extends Prop
## The small door in the gallery's end. Behind it are the sexton's things. Its
## latch is worn, so it does not stay shut. The door is hung on its left, and the front faces +Z.

const DOOR := Vector3(0.52, 1.36, 0.024)
const AT := Vector3(0, 0.86, 0.352)

var is_open := false

var _hinge: Node3D
var _handle: Interactable
var _shut_by_hand := false
var _clock: Timer


func _ready() -> void:
	remember()
	_hinge = pivot(AT - Vector3(DOOR.x / 2.0, 0, 0))
	rounded(DOOR, 0.004, Vector3(DOOR.x / 2.0, 0, 0), "#b3afa3 r0.6", _hinge)
	for x: float in [0.13, 0.26, 0.39]: # The joints of its planks
		box(Vector3(0.004, DOOR.y - 0.01, 0.002), Vector3(x, 0, 0.0122), "#4c4a45 r0.9", _hinge)
	for y: float in [-0.44, 0.44]:
		rounded(Vector3(DOOR.x - 0.03, 0.09, 0.016), 0.004, Vector3(DOOR.x / 2.0, y, 0.017), "#b3afa3 r0.6", _hinge)
		box(Vector3(0.24, 0.028, 0.005), Vector3(0.12, y, 0.027), "#26282a r0.6 m0.6", _hinge)
	tube([Vector3(DOOR.x - 0.06, 0.05, 0.012), Vector3(DOOR.x - 0.06, 0.05, 0.045), Vector3(DOOR.x - 0.06, -0.05, 0.045), Vector3(DOOR.x - 0.06, -0.05, 0.012)], 0.006, "#26282a r0.6 m0.6", _hinge)
	_handle = handle("", DOOR + Vector3(0, 0, 0.05), Vector3(DOOR.x / 2.0, 0, 0.01), func(_player: Player) -> void:
		_shut_by_hand = is_open
		_swing(not is_open)
		if _shut_by_hand:
			_clock.start(), _hinge)
	_clock = Timer.new()
	_clock.wait_time = 60.0
	_clock.timeout.connect(_ajar)
	add_child(_clock)
	_swing(is_open, true)


## A while after it is shut, it stands a little open again.
func _ajar() -> void:
	var pequod := Pequod.of(self)
	if is_open:
		_clock.stop()
	elif pequod != null and not pequod.is_watched(to_global(AT + Vector3(0, 0, 0.3))):
		_clock.stop()
		_hinge.rotation.y = deg_to_rad(-19.0)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Shut the small door" if now else "Open the small door"
	var turn := deg_to_rad(-118.0) if now else 0.0
	if instant:
		_hinge.rotation.y = turn if now else deg_to_rad(-19.0)
		return
	sound("moby_chapel_pew_door", AT, -7.0, 1.12)
	create_tween().tween_property(_hinge, ^"rotation:y", turn, 0.6).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
