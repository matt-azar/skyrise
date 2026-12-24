extends Prop
## A two slice toaster. Leave the bread in longer for darker toast.

const SLOTS: Array[Vector3] = [Vector3(0, 0.0, 0.035), Vector3(0, 0.0, -0.035)]
const POPS_AFTER := 9.0

var slices: Array[float] = []
var running := false

var _left := 0.0
var _bread: Array[Node3D] = []
var _lever: Node3D
var _glow: MeshInstance3D
var _handle: Interactable
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_glow = box(Vector3(0.115, 0.004, 0.1), Vector3(0, 0.172, 0), "#ff6a20 g3")
	_glow.hide()
	_lever = pivot(Vector3(0.115, 0.13, 0))
	rounded(Vector3(0.03, 0.014, 0.03), 0.005, Vector3(0.012, 0, 0), "#1c1a18 r0.3", _lever)
	handle("Push the lever", Vector3(0.05, 0.16, 0.1), Vector3(0.14, 0.09, 0), func(_player: Player) -> void: _push())
	_handle = handle("", Vector3(0.21, 0.27, 0.17), Vector3(0, 0.135, 0), _use)
	_hum = loop("loop_hotel_gas", Vector3.UP * 0.1, -30.0, 4.0)
	Blocks.light_from_probes(self)
	set_process(false)
	_show()


func capture() -> Variant:
	return slices


func restore(state: Variant) -> void:
	slices.assign(state as Array)
	_show()


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, "bread") and slices.size() < 2 and not running:
		hands.discard()
		slices.append(0.0)
		sound("page", Vector3.UP * 0.15, -14.0)
	elif running:
		_pop()
	elif slices.is_empty():
		Captions.say(self, "Two slots, both warm. The bread is beside it.")
	elif Hands.has(self, "plate"):
		var done := 0.0
		for slice: float in slices:
			done += slice / slices.size()
		HotelFood.swap(player, HotelFood.held_dish({"id": "toast", "count": slices.size(), "done": done}))
		slices.clear()
		sound("hotel_china", Vector3.ZERO, -10.0)
		Captions.say(self, "Bread, slightly warm." if done < 0.75 else "Golden, with butter." if done < 1.45 else "Very brown. Somebody will want it like that.")
	else:
		_push()
	_show()


func _push() -> void:
	if running:
		_pop()
		return
	running = true
	_left = POPS_AFTER
	sound("breaker", Vector3.UP * 0.1, -14.0, 1.4)
	if slices.is_empty():
		Captions.say(self, "Toasting nothing. It seems happy.")
	_hum.play()
	set_process(true)
	_show()


func _pop() -> void:
	running = false
	_hum.stop()
	set_process(false)
	sound("hotel_toast", Vector3.UP * 0.15, -6.0)
	_show()
	for bread: Node3D in _bread:
		var high := bread.position.y
		var hop := create_tween()
		hop.tween_property(bread, "position:y", high + 0.07, 0.09).set_ease(Tween.EASE_OUT)
		hop.tween_property(bread, "position:y", high, 0.12).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	_left -= delta
	for i: int in slices.size():
		slices[i] = minf(slices[i] + delta * (1.0 if slices[i] < 1.0 else 0.65) / POPS_AFTER, 2.0)
	if _left <= 0.0:
		_pop()


func _show() -> void:
	for bread: Node3D in _bread:
		bread.queue_free()
	_bread.clear()
	for i: int in slices.size():
		var bread := HotelFood.toast(self, snappedf(slices[i], 0.1))
		bread.position = SLOTS[i] + Vector3.UP * (0.072 if running else 0.125)
		_bread.append(bread)
	_glow.visible = running
	_lever.position.y = 0.05 if running else 0.13
	_handle.prompt = "Pop it up" if running else "Toaster" if slices.is_empty() else "Toast them more" if slices[0] > 0.0 else "Toast"
	if not running and not slices.is_empty() and slices[0] > 0.0:
		_handle.prompt = "Toast. Bring a plate, or toast it more"
