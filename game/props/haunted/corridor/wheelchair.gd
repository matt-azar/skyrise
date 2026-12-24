class_name HauntedWheelchair
extends Prop
## A wheelchair that is somewhere else whenever you look round. Sit in it for a
## moment and it takes you to the window at the end.

const ENDS := Vector2(-17.6, 17.8) ## How far along the corridor it goes, by x.
const LANE := -6.62
const NEAREST := 2.6
const STEP := 2.4
const PACE := 0.85
const WAIT := 2.5
const BODY_LANE := -5.95 ## Where the sitter's feet are, clear of the furniture.

var is_away := false ## Taken out of the corridor by the long walk.

var _seat: Seat
var _sat := 0.0
var _speed := 0.0
var _squeak: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_seat = Seat.new()
	_seat.position = Vector3(0, 0.52, 0.02)
	_seat.size = Vector3(0.7, 1.1, 0.8)
	add_child(_seat)
	_squeak = loop("loop_aquarium_squeak", Vector3(0, 0.3, 0), -16.0, 14.0)
	HauntedHouse.behind_back(self, 3.0, Vector3(0, 0.6, 0), _creep)


func capture() -> Variant:
	return position.x


func restore(state: Variant) -> void:
	position.x = clampf(float(state), ENDS.x, ENDS.y)


## Takes it out of the corridor, or puts it back.
func put_away(away: bool) -> void:
	is_away = away
	visible = not away
	collision_layer = 0 if away else 1
	_seat.enabled = not away
	_seat.collision_layer = 0 if away else Seat.SEAT_LAYER


## A little nearer to the player, and facing them.
func _creep() -> void:
	var house := HauntedHouse.of(self)
	if is_away or _seat.sitter != null or house.player_place() != "corridor":
		return
	var there := get_parent_node_3d().to_local(house.player().global_position)
	var gap := there.x - position.x
	if absf(gap) < NEAREST + 0.4:
		return
	position.x = clampf(position.x + signf(gap) * minf(STEP, absf(gap) - NEAREST), ENDS.x, ENDS.y)
	position.z = LANE
	rotation.y = PI / 2.0 * signf(gap)
	if absf(gap) < 9.0:
		sound("creak", Vector3(0, 0.3, 0), -20.0, 1.4)


func _physics_process(delta: float) -> void:
	var player := _seat.sitter
	if player == null:
		_sat = 0.0
		_speed = 0.0
		if _squeak.playing:
			_squeak.stop()
		if collision_layer == 0 and not is_away and _is_clear():
			collision_layer = 1
		return
	collision_layer = 0
	_sat += delta
	if _sat < WAIT:
		return
	var way := Vector3(signf(sin(rotation.y)), 0, 0)
	var left := ENDS.y - position.x if way.x > 0.0 else position.x - ENDS.x
	_speed = move_toward(_speed, PACE if left > 0.6 else 0.0, delta * 0.35)
	if _speed <= 0.0:
		_squeak.stop()
		return
	if not _squeak.playing:
		_squeak.play(randf() * 2.0)
	_squeak.pitch_scale = 0.5 + _speed * 0.4
	position += way * _speed * delta
	position.z = move_toward(position.z, LANE + 0.25, delta * 0.1)
	var feet := get_parent_node_3d().to_local(player.global_position)
	feet = Vector3(position.x, feet.y, BODY_LANE)
	player.carry(get_parent_node_3d().to_global(feet) - player.global_position)


## Whether whoever sat here has stepped out of it.
func _is_clear() -> bool:
	var house := HauntedHouse.of(self)
	return house == null or house.distance(global_position) > 0.85
