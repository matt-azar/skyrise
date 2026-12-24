class_name HauntedCorridorWatcher
extends HauntedProp
## Somebody at the window at the far end of the corridor, looking out. There is
## nobody there by the time you arrive, except on the glass.

const SEEN_FROM := 13.0
const GONE_AT := 8.5

var is_away := false:
	set(value):
		is_away = value
		if value and _ghost != null:
			_ghost.fade(0.2)

var _ghost: HauntedGhost
var _rest := 0.0


func _ready() -> void:
	# This faces west, so she looks out behind it.
	_ghost = HauntedGhost.add_to(self, "stranger", Vector3(0, 0, 0.05), PI)
	var print_ := pivot(Vector3(0.12, 1.42, -0.42))
	for finger: int in 5:
		var spread := (finger - 2) * 0.3
		var long := [0.045, 0.062, 0.068, 0.062, 0.046][finger] as float
		var spot := rounded(Vector3(0.015, long, 0.002), 0.001, Vector3(sin(spread) * 0.07, cos(spread) * 0.07 + 0.01, 0), "#b8ffd8 r1 g0.8 a0.6", print_)
		spot.rotation.z = -spread
	rounded(Vector3(0.07, 0.065, 0.002), 0.001, Vector3(0, 0.005, 0), "#b8ffd8 r1 g0.8 a0.6", print_)
	words("it is a nice view. i keep it for you.", 0.03, Vector3(0, -0.12, 0), Color("#b8ffd8"), "hand", print_)
	HauntedVeil.over(print_)


func _process(delta: float) -> void:
	_rest -= delta
	var house := HauntedHouse.of(self)
	if house == null or house.player() == null or is_away:
		return
	var away := house.distance(global_position)
	if _ghost.presence > 0.0:
		if away < GONE_AT:
			_ghost.fade(1.2)
			_rest = 40.0
	elif _rest <= 0.0 and away > SEEN_FROM and away < 42.0 and house.player_place() == "corridor":
		_rest = 5.0
		_ghost.appear(2.5, 0.75)
