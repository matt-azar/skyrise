extends Prop
## Every record in the shop, facing out. Take any of them.

const Records := preload("res://game/props/mall/west16/records.gd")
const COLUMNS := 8
const STEP := Vector2(0.43, 0.46)


func _ready() -> void:
	var list: Array = []
	for i: int in Records.STOCK.size():
		var place := spot(i)
		list.append([i % 4 * 256, i / 4 * 256, 256, 256, 0.33, place.x, place.y, place.z, 0, -9])
		handle("Take " + Records.short_name(i), Vector3(0.34, 0.36, 0.12), place, func(player: Player) -> void:
			sound("page", spot(i), -8.0, 0.8)
			Records.overheard("page", 0.8)
			Hands.of(player).take(Records.held(i))
			Captions.say(self, Records.name_of(i)))
	part(Records.Prints.build("sleeves", list, 0.08), Vector3.ZERO)


func spot(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * STEP.x, 1.72 - i / COLUMNS * STEP.y, 0.14)
