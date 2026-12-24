class_name HauntedStatue
extends Prop
## A stone mourner who turns when nobody looks, always a little further toward
## whoever is in the room.

const STEP := 0.7

var turned := 0.0

var _home := 0.0


func _ready() -> void:
	remember()
	_home = rotation.y
	handle("Look at the statue", Vector3(0.9, 1.5, 0.8), Vector3(0, 1.0, 0), func(_by: Player) -> void:
		Captions.say(self, ["She was facing the other way.", "There is fresh soil on the hem.", "Stone. Cold, and a little out of breath."].pick_random()))
	HauntedHouse.behind_back(self, 3.5, Vector3(0, 1.1, 0), _turn)


func capture() -> Variant:
	return turned


func restore(state: Variant) -> void:
	turned = float(state)
	rotation.y = _home + turned


func _turn() -> void:
	var house := HauntedHouse.of(self)
	if house.player() == null or house.is_at_peace() or house.distance(global_position) > 9.0 or house.distance(global_position) < 1.5:
		return
	var away := house.player().global_position - global_position
	var before := rotation.y
	rotation.y = rotate_toward(rotation.y, atan2(away.x, away.z), STEP)
	turned = wrapf(rotation.y - _home, -PI, PI)
	if absf(angle_difference(before, rotation.y)) > 0.3:
		sound("museum_scrape", Vector3.ZERO, -16.0, 0.6)
