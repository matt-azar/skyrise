extends Prop
## A table laid for two in the corner. Anything left on it is gone after a while.
## A birthday cake gets a different welcome.

## Where it says things are left, and the number on its card.
@export var place := "at table 57"
@export var card := "57"

const PLACE := Vector3(0, 0.76, 0.0)

var _use: Interactable
var _item: Held
var _wait := 0.0
var _candles: OmniLight3D
var _flames: Array[MeshInstance3D] = []
var _lit := false


func _ready() -> void:
	_use = handle("", Vector3(0.7, 0.25, 0.7), PLACE + Vector3.UP * 0.1, _pressed)
	if not card.is_empty():
		words(card, 0.07, Vector3(0, 0.803, -0.23), Color("2a2230"), "bold").rotation.x = -0.21
	_candles = lamp(PLACE + Vector3.UP * 0.35, Color("ffb060"), 0.0, 3.5)


func _pressed(player: Player) -> void:
	var hands := Hands.of(player)
	if _lit:
		_blow_out()
	elif _item != null and hands.item == null:
		remove_child(_item)
		hands.take(_item)
		_item = null
	elif _item == null and hands.item != null:
		_item = hands.give()
		add_child(_item)
		_item.transform = Transform3D(Basis.IDENTITY, PLACE)
		Blocks.light_from_probes(_item)
		_wait = 5.0
		sound("click", PLACE, -14.0, 0.7)
		if _item.id == &"birthday_cake":
			_celebrate()


func _process(delta: float) -> void:
	var held := Hands.carried(self)
	if _lit:
		_use.prompt = "Blow out the candles"
		_candles.light_energy = 1.4 + 0.2 * sin(Time.get_ticks_msec() * 0.013)
		return
	_use.enabled = _item != null or held != null
	if _item == null:
		_use.prompt = "Leave " + held.title.to_lower() + " " + place if held != null else ""
		return
	_use.prompt = "Take back " + _item.title.to_lower()
	if _item.id == &"birthday_cake" or _looked_at():
		return
	_wait -= delta
	if _wait <= 0.0:
		var eaten := String(_item.id).begins_with("tray:")
		_item.queue_free()
		_item = null
		if eaten:
			Facts.put("food_court.fed_57", int(Facts.value("food_court.fed_57", 0)) + 1)
			get_tree().call_group(FoodCourt.BOARDS, &"collect", 57)
			sound("order_bell", PLACE, -18.0, 0.8)


func _looked_at() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	return (global_position + PLACE - camera.global_position).normalized().dot(-camera.global_basis.z) > 0.6


func _celebrate() -> void:
	_lit = true
	for i: int in 9:
		var angle := TAU * i / 9.0
		_flames.append(ball(0.007, PLACE + Vector3(cos(angle) * 0.085, 0.205, sin(angle) * 0.085), "#ffc060 g4"))
	get_tree().call_group(&"food_neon", &"switch", false)
	Captions.say(self, "The candles were not lit when you picked it up.", 5.0)


func _blow_out() -> void:
	_lit = false
	for flame: MeshInstance3D in _flames:
		flame.queue_free()
	_flames.clear()
	_candles.light_energy = 0.0
	sound("slurp", PLACE, -14.0, 0.5)
	await get_tree().create_timer(2.5, false).timeout
	get_tree().call_group(&"food_neon", &"switch", true)
	(Voice.add_to(self, Vector3(0, 1.2, 0))).speak("food_court/thanks")
	Facts.put("food_court.birthday", true)
	if _item != null: # Somebody has had a slice.
		var slice := _item.get_node_or_null(^"Slice") as Node3D
		if slice != null:
			slice.hide()
