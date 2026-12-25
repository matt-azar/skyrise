class_name HauntedStatue
extends Prop
## A stone mourner. Once in a long while it is turned a few degrees from where it was.

const STEP := 0.15

var turned := 0.0

var _home := 0.0


func _ready() -> void:
	remember()
	_home = rotation.y
	handle("Look at the statue", Vector3(0.9, 1.5, 0.8), Vector3(0, 1.0, 0), func(_by: Player) -> void:
		Captions.say(self, "A mourner in marble. There is soil on the hem."))
	HauntedHouse.behind_back(self, 170.0, Vector3(0, 1.1, 0), _turn)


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
	rotation.y = rotate_toward(rotation.y, atan2(away.x, away.z), STEP)
	turned = wrapf(rotation.y - _home, -PI, PI)
