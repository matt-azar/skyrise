class_name PierFunHouseGuide
extends PierFunHousePart
## Turns the visitor's head for the Topsy-Turvy House, and punches their card once
## they have come out on the other side.

const GROUP := &"fun_house_guide"
const ROOM := Rect2(-8, -5, 16, 10) # Around this prop, on the floor.
const STEADY := 0.3 # How much is left for players who have turned head bobbing off.

## The turn that is on the visitor's eyes now, in the world's directions.
var turn := Quaternion.IDENTITY

var _asked: Dictionary[StringName, Quaternion] = {}
var _now: Dictionary[StringName, Quaternion] = {}
var _speed: Dictionary[StringName, float] = {}
var _came_from := 0 # -1 for the west side, 1 for the east, 0 while outside.


func build() -> void:
	add_to_group(GROUP)
	process_priority = 10 # After the player has placed the camera.
	reach = 14.0


## Asks for the visitor's eyes to be turned, or turned back with no turn. `quick` is how fast they follow.
func lean(who: StringName, wanted := Quaternion.IDENTITY, quick := 5.0) -> void:
	_asked[who] = wanted
	_speed[who] = quick


func woke() -> void:
	if not awake:
		_asked.clear()
		_now.clear()
		turn = Quaternion.IDENTITY


func _process(delta: float) -> void:
	turn = Quaternion.IDENTITY
	for who: StringName in _asked:
		var now: Quaternion = _now.get(who, Quaternion.IDENTITY)
		now = now.slerp(_asked[who], 1.0 - exp(-_speed[who] * delta)).normalized()
		_now[who] = now
		turn = now * turn
	var player := visitor()
	if player == null or player.station != null or player.frozen or turn.is_equal_approx(Quaternion.IDENTITY):
		return
	player.camera.global_basis = Basis(turn) * player.camera.global_basis


## How strongly to move somebody's head about.
static func strength() -> float:
	return 1.0 if Settings.head_bob else STEADY


func _physics_process(_delta: float) -> void:
	var at := visitor_at()
	var side := -1 if at.x < 0.0 else 1
	if absf(at.y) < 2.5 and ROOM.has_point(Vector2(at.x, at.z)):
		if _came_from == 0:
			_came_from = side
	elif _came_from != 0:
		if side != _came_from and absf(at.x) < 11.0 and absf(at.y) < 1.0:
			Pier.punch(self, "fun_house")
			sound("pier_punch", at + Vector3.UP, -6.0)
			Captions.say(self, "You came out the other side. That's one punch on your card.")
		_came_from = 0
