extends Prop
## The heated shelf where a stall's orders appear. Nobody is ever seen putting
## them there.

const ROOM_FOR := 3

@export var stall := "noodles"

var _voice: Voice
var _waiting: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(FoodCourt.SHELVES)
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0), 2.0)
	_voice.earshot = 40.0


func sells(dish: String) -> bool:
	return FoodCourt.stall(stall).dishes.any(func(food: Dictionary) -> bool: return food.id == dish)


func order(dish: String, number: int, seconds: float) -> void:
	_waiting.append({"dish": dish, "number": number, "left": seconds})


func _process(delta: float) -> void:
	if _waiting.is_empty():
		return
	for waiting: Dictionary in _waiting.duplicate():
		waiting.left -= delta
		if waiting.left <= 0.0 and _free_place() >= 0 and not _seen():
			_waiting.erase(waiting)
			_serve(waiting.dish, waiting.number)


## True while the player looks straight at the shelf from close by. The food
## waits for them to glance away, but not for long.
var _stared := 0.0
func _seen() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var way := global_position + Vector3.UP * 0.2 - camera.global_position
	var looking := way.length() < 9.0 and way.normalized().dot(-camera.global_basis.z) > 0.75
	_stared = _stared + get_process_delta_time() if looking else 0.0
	return looking and _stared < 12.0


func _free_place() -> int:
	for i: int in ROOM_FOR:
		if not has_node("Tray%d" % i):
			return i
	return -1


func _serve(dish: String, number: int) -> void:
	var place := _free_place()
	var held := FoodCourt.tray(dish, number)
	var stand := pivot(Vector3((place - 1) * 0.46, 0.02, 0.02))
	stand.name = "Tray%d" % place
	stand.add_child(held)
	Blocks.light_from_probes(held)
	var pick := handle("Take " + held.title.to_lower(), Vector3(0.4, 0.2, 0.32), Vector3(0, 0.1, 0), func(player: Player) -> void:
		stand.remove_child(held)
		Hands.of(player).take(held)
		stand.name = "Gone"
		stand.queue_free()
		get_tree().call_group(FoodCourt.BOARDS, &"collect", number), stand)
	pick.name = "Pick"
	sound("order_bell", Vector3.ZERO, -4.0)
	get_tree().call_group(FoodCourt.BOARDS, &"ready_for", number)
	await get_tree().create_timer(1.0, false).timeout
	_voice.speak("food_court/order_%d" % number)
