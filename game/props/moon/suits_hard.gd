extends MoonSuitsProp
## The first suit, a hard one. Nobody could bend in it. Its helmet tips open.

var is_open := false

var _hinge: Node3D
var _brooms: Node3D
var _handle: Interactable


func _ready() -> void:
	var at := Vector3(0, 0.06, 0.44)
	for id: String in ["hard_shell", "hard_stripe", "hard_rings", "hard_bellows"]:
		MoonSuitsModels.add(self, id, at)
	_hinge = pivot(at + Vector3(0, 1.555, -0.165))
	MoonSuitsModels.add(self, "hard_helmet", Vector3.ZERO, _hinge)
	MoonSuitsModels.add(self, "hard_visor", Vector3.ZERO, _hinge)
	sign_words("MARK I", 0.05, Vector3(0, 0.032, 0.881), PALE)
	_brooms = pivot(at + Vector3(0, 1.0, 0))
	for i: int in 3: # What it is good for
		var broom := pivot(Vector3(-0.06 + 0.06 * i, 0, 0), _brooms)
		broom.rotation = Vector3(0.05 * (i - 1), 0, 0.09 * (1 - i))
		cylinder(0.011, 0.5, Vector3(0, 0.25, 0), "#b08a5c r0.6", broom)
		rounded(Vector3(0.05, 0.05, 0.12), 0.012, Vector3(0, 0.50, 0), ORANGE if i == 1 else SAGE_DARK, broom)
		rounded(Vector3(0.05, 0.12, 0.15), 0.02, Vector3(0, 0.57, 0), "#c9b67e r1", broom)
	_handle = handle("Tip the helmet back", Vector3(0.46, 0.4, 0.46), at + Vector3(0, 1.72, 0.03), func(_player: Player) -> void: _tip(not is_open))
	handle("Shake hands", Vector3(0.2, 0.2, 0.22), at + Vector3(0.385, 0.75, 0.29), func(_player: Player) -> void:
		sound("moon_suits_creak", at + Vector3(0.4, 0.8, 0.3), -8.0, 0.8)
		Captions.say(self, "It squeaks."))
	remember()
	_tip(false, true)


func _tip(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Shut the helmet" if now else "Tip the helmet back"
	_brooms.visible = true
	var angle := -1.75 if now else 0.0
	if instant:
		_hinge.rotation.x = angle
		_brooms.scale.y = 1.0 if now else 0.8
		return
	sound("moon_suits_creak", Vector3(0, 1.6, 0.4), -8.0, 0.9)
	turn_to(_hinge, "rotation:x", angle, 0.9)
	turn_to(_brooms, "scale:y", 1.0 if now else 0.8, 0.9)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_tip(bool(state), true)
