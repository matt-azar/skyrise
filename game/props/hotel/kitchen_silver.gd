extends Prop
## Tarnished spoons on a cloth. Rub each until it shines, and look into it.

const SPOONS := 8

var bright := 2

var _spoons: Array[Node3D] = []
var _rag: Node3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	for i: int in SPOONS:
		var spoon := pivot(Vector3((i - 3.5) * 0.085, 0.006, 0.0))
		_spoons.append(spoon)
	_rag = pivot(Vector3(0.42, 0.0, 0.05))
	for i: int in 3:
		ball(0.045, Vector3(0.03 * (i - 1), 0.018, 0.02 * (i % 2)), "#d8b050 r0.95", _rag).scale = Vector3(1.2, 0.5, 1.0)
	HotelFood.turned(self, [0.0, 0.0, 0.035, 0.0, 0.035, 0.03, 0.0, 0.03], Vector3(-0.42, 0, 0.04), "#1e4034 r0.4")
	_handle = handle("Polish a spoon", Vector3(0.95, 0.12, 0.3), Vector3(0, 0.05, 0), func(_player: Player) -> void: _rub())
	_show()


func capture() -> Variant:
	return bright


func restore(state: Variant) -> void:
	bright = int(state)
	_show()


func _show() -> void:
	for i: int in SPOONS:
		for old: Node in _spoons[i].get_children():
			old.free()
		var paint := "#ebe7dd r0.1 m0.6" if i < bright else "#5c4c38 r0.6 m0.7"
		HotelFood.ball(_spoons[i], Vector3(0.038, 0.01, 0.058), Vector3(0, 0.004, -0.07), paint)
		HotelFood.bar(_spoons[i], [Vector3(0, 0.003, -0.045), Vector3(0, 0.008, -0.02), Vector3(0, 0.003, 0.085)], 0.0035, paint)
	_handle.prompt = "Polish a spoon" if bright < SPOONS else "Look into the spoons"
	Blocks.light_from_probes(self)


func _rub() -> void:
	if _tween != null and _tween.is_running():
		return
	if bright >= SPOONS:
		Captions.say(self, ["Eight of you, upside down.", "Eight of you. The last one looks away first.", "Seven of you."].pick_random())
		return
	var there := _spoons[bright].position + Vector3(0, 0.01, -0.06)
	_tween = create_tween()
	_tween.tween_property(_rag, "position", there, 0.25)
	for i: int in 4:
		_tween.tween_property(_rag, "position:z", there.z + (0.03 if i % 2 == 0 else -0.02), 0.12)
		_tween.tween_callback(func() -> void: sound("page", there, -20.0, 1.8))
	_tween.tween_callback(func() -> void:
		bright += 1
		sound("hotel_china", there, -18.0, 1.6)
		_show())
	_tween.tween_property(_rag, "position", Vector3(0.42, 0, 0.05), 0.25)
