class_name HauntedRockingChair
extends HauntedSleep
## A rocking chair. It rocks with whoever sits in it, and sometimes with nobody.
## The chair is a downloaded model, moved under a pivot that rolls on the floor.

const GROUP := &"haunted_sleep_rocker"
const ROUND := 0.9 ## The runners' radius, in meters.

var _roll: Node3D
var _seat: Seat
var _swing := 0.0
var _phase := 0.0
var _until := 12.0


func _ready() -> void:
	add_to_group(GROUP)
	_roll = pivot(Vector3.ZERO)
	for child: Node in get_children():
		if child is Seat or String(child.name).begins_with("Rockingchair"):
			child.reparent(_roll)
	_seat = _roll.find_children("*", "Seat", true, false)[0] as Seat
	_seat.used.connect(func(_player: Player) -> void: rock(0.13))
	tend(9.0)


func rock(amount: float) -> void:
	_swing = maxf(_swing, amount)


func _process(delta: float) -> void:
	_until -= delta
	if _until <= 0.0:
		_until = randf_range(20.0, 50.0)
		var home := house()
		if home != null and home.is_restless() and not home.is_watched(to_global(Vector3(0, 0.6, 0))):
			rock(0.16) # Still going when you turn to look.
	var before := sin(_phase)
	_phase += delta * 2.5
	if before < 0.0 and sin(_phase) >= 0.0 and _swing > 0.035:
		sound(A + "creak", Vector3(0, 0.1, 0), -20.0 + 60.0 * _swing, randf_range(0.92, 1.05))
	var rest := 0.075 if _seat.sitter != null else 0.0
	_swing = lerpf(_swing, rest, delta * (0.5 if rest > 0.0 else 0.13))
	var angle := sin(_phase) * _swing
	_roll.rotation.x = angle
	_roll.position = Vector3(0, ROUND * (1.0 - cos(angle)), ROUND * angle * 0.6)
