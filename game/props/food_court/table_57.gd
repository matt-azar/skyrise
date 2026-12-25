extends Prop
## A table laid for two in the corner. A tray left on it is cleared away after a
## while. The candles on a birthday cake can be lit here.

## Where it says things are left, and the number on its card.
@export var place := "at table 57"
@export var card := "57"

const PLACE := Vector3(0, 0.76, 0.0)
const CLEARED_AFTER := 60.0

var _use: Interactable
var _item: Held
var _wait := 0.0
var _candles: OmniLight3D
var _flames: Array[MeshInstance3D] = []
var _lit := false
var _blown := false


func _ready() -> void:
	_use = handle("", Vector3(0.7, 0.25, 0.7), PLACE + Vector3.UP * 0.1, _pressed)
	if not card.is_empty():
		words(card, 0.07, Vector3(0, 0.803, -0.23), Color("2a2230"), "bold").rotation.x = -0.21
	_candles = lamp(PLACE + Vector3.UP * 0.35, Color("ffb060"), 0.0, 3.5)


func _pressed(player: Player) -> void:
	var hands := Hands.of(player)
	if _lit:
		_blow_out()
	elif _item != null and hands.item == null and _has_cake() and not _blown:
		_light_candles()
	elif _item != null and hands.item == null:
		remove_child(_item)
		hands.take(_item)
		_item = null
	elif _item == null and hands.item != null:
		_item = hands.give()
		add_child(_item)
		_item.transform = Transform3D(Basis.IDENTITY, PLACE)
		Blocks.light_from_probes(_item)
		_wait = CLEARED_AFTER
		_blown = false
		sound("click", PLACE, -14.0, 0.7)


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
	if _has_cake() and not _blown and held == null:
		_use.prompt = "Light the candles"
		return
	_use.prompt = "Take back " + _item.title.to_lower()
	if _has_cake() or _looked_at():
		return
	_wait -= delta
	if _wait <= 0.0:
		var eaten := String(_item.id).begins_with("tray:")
		_item.queue_free()
		_item = null
		if eaten:
			Facts.put("food_court.fed_57", int(Facts.value("food_court.fed_57", 0)) + 1)
			get_tree().call_group(FoodCourt.BOARDS, &"collect", 57)


func _looked_at() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	return (global_position + PLACE - camera.global_position).normalized().dot(-camera.global_basis.z) > 0.6


func _has_cake() -> bool:
	return _item != null and _item.id == &"birthday_cake"


func _light_candles() -> void:
	_lit = true
	for i: int in 9:
		var angle := TAU * i / 9.0
		_flames.append(ball(0.007, PLACE + Vector3(cos(angle) * 0.085, 0.205, sin(angle) * 0.085), "#ffc060 g4"))
	sound("click", PLACE, -14.0, 1.4)


func _blow_out() -> void:
	_lit = false
	_blown = true
	for flame: MeshInstance3D in _flames:
		flame.queue_free()
	_flames.clear()
	_candles.light_energy = 0.0
	sound("slurp", PLACE, -14.0, 0.5)
	Facts.put("food_court.birthday", true)
