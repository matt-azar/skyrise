class_name HauntedCandelabrum
extends HauntedProp
## Three tall candles by Josiah's coffin. When all of these in the chapel are lit,
## the first step of his service is done.

const GROUP := &"haunted_service_candles"
const SPOTS: Array[Vector3] = [Vector3(-0.22, 1.29, 0), Vector3(0, 1.39, 0), Vector3(0.22, 1.29, 0)]
const TALL := 0.2

var flames: Array[HauntedFlame] = []

var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	for i: int in SPOTS.size():
		var at := SPOTS[i]
		lathe([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.0125, TALL - 0.006), Vector2(0.009, TALL), Vector2(0, TALL - 0.004)], at, "haunted_wax")
		tube([at + Vector3(0.011, TALL - 0.006, 0.005), at + Vector3(0.0145, TALL - 0.05, 0.006), at + Vector3(0.014, TALL - 0.09, 0.006)], 0.003, "haunted_wax")
		cylinder(0.0014, 0.014, at + Vector3(0, TALL + 0.004, 0), "#15100c r0.9")
		var flame := HauntedFlame.add_to(self, at + Vector3(0, TALL + 0.008, 0), 1.3, 0.75 if i == 1 else 0.0, 4.5)
		flame.lit = false
		flames.append(flame)
		_handles.append(handle("Light the candle", Vector3(0.13, 0.36, 0.13), at + Vector3(0, 0.14, 0), func(_by: Player) -> void: set_lit(i, not flames[i].lit, true)))


func set_lit(index: int, now: bool, heard := false) -> void:
	flames[index].lit = now
	_handles[index].prompt = "Snuff the candle" if now else "Light the candle"
	if not heard:
		return
	sound("hotel_match" if now else "hotel_snuff", SPOTS[index], -14.0, randf_range(0.95, 1.1))
	for other: Node in get_tree().get_nodes_in_group(GROUP):
		if not (other as HauntedCandelabrum).is_all_lit():
			return
	HauntedService.finish(self, "candles")


func light_all() -> void:
	for i: int in flames.size():
		set_lit(i, true, true)


func is_all_lit() -> bool:
	return flames.all(func(flame: HauntedFlame) -> bool: return flame.lit)


func capture() -> Variant:
	return flames.map(func(flame: HauntedFlame) -> bool: return flame.lit)


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), flames.size()):
		set_lit(i, bool(state[i]))
