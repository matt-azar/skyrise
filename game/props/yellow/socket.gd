extends YellowProp
## A power outlet, at whatever height it was put. The surveyor's night-light fits in it, and
## is not always in the same one afterward.

var lit := false

var _handle: Interactable
var _light: Node3D


func _ready() -> void:
	add_to_group(&"yellow_socket")
	remember()
	rounded(Vector3(0.07, 0.115, 0.006), 0.0025, Vector3(0, 0, 0.003), "#d9cfa8 r0.5")
	for end: float in [-1.0, 1.0]:
		rounded(Vector3(0.034, 0.028, 0.003), 0.001, Vector3(0, end * 0.0195, 0.0062), "#e8e0c0 r0.4")
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.0025, 0.009, 0.0006), Vector3(side * 0.0065, end * 0.0195 + 0.003, 0.0078), "#1d1a14 r0.8")
	_light = pivot(Vector3(0, 0.03, 0.035))
	YellowTools.night_light_parts(_light, Vector3.ZERO, true)
	_light.hide()
	_handle = handle("Plug in the night-light", Vector3(0.14, 0.18, 0.1), Vector3(0, 0, 0.03), _use)
	_handle.enabled = false
	every(9.0, _wander)


func _use(by: Player) -> void:
	if lit:
		put(false)
		give(by, YellowTools.make("night_light"))
	elif Hands.has(self, "yellow_night_light"):
		Hands.of(by).discard()
		put(true)
	else:
		return
	sound("yellow_plug", Vector3.ZERO, -9.0)


func put(on: bool) -> void:
	lit = on
	_light.visible = on
	yellow().light.set_lamp("night_light", _light.global_position + global_basis.z * 0.12, 0.42 if on else 0.0, 4.5)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	if state:
		FloorManager.when_complete(put.bind(true))


func _process(_delta: float) -> void:
	_handle.enabled = lit or Hands.has(self, "yellow_night_light")
	_handle.prompt = "Take the night-light" if lit else "Plug in the night-light"


## Moves the light to the next socket along, if neither is in sight.
func _wander() -> void:
	if not lit or player_distance() < 7.0 or not is_unseen(Vector3(0, 0, 0.05)) or randf() > 0.5:
		return
	var other := get_tree().get_nodes_in_group(&"yellow_socket").pick_random() as Node3D
	if other != self and bool(other.call(&"is_unseen", Vector3(0, 0, 0.05))):
		put(false)
		other.call(&"put", true)
