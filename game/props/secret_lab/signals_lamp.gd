extends Prop
## The reading lamp by Dr. Halasz's chair, and the tea he left beside it.

var on := true
var tea := true
var _light: OmniLight3D
var _shade: MeshInstance3D
var _cup: Node3D
var _drink: Interactable
var _switch: Interactable


func _ready() -> void:
	remember()
	_shade = lathe([Vector2(0.15, 0), Vector2(0.085, 0.17), Vector2(0.083, 0.17), Vector2(0.148, 0)], Vector3(-0.13, 0.94, -0.1), "#d8c08c r0.8", self)
	_light = lamp(Vector3(-0.13, 1.0, -0.1), Color("ffd09a"), 0.9, 3.4)
	_switch = handle("", Vector3(0.3, 0.42, 0.3), Vector3(-0.13, 0.9, -0.1), func(_player: Player) -> void:
		on = not on
		sound("lab_signals_switch", Vector3(-0.13, 0.9, 0), -8.0, 0.9)
		_show())
	_switch.name = "Lamp"
	_cup = pivot(Vector3(0.12, 0.565, 0.12))
	lathe([Vector2(0.02, 0), Vector2(0.03, 0.012), Vector2(0.038, 0.05), Vector2(0.036, 0.05), Vector2(0.028, 0.014)], Vector3(0, 0.006, 0), "#e8e4d8 r0.2", _cup)
	lathe([Vector2(0.03, 0), Vector2(0.07, 0.009), Vector2(0.069, 0.011), Vector2(0, 0.005)], Vector3.ZERO, "#e8e4d8 r0.2", _cup)
	var brew := cylinder(0.034, 0.002, Vector3(0, 0.048, 0), "#6b3516 r0.1", _cup)
	brew.name = "Tea"
	tube([Vector3(0.037, 0.045, 0), Vector3(0.056, 0.042, 0), Vector3(0.056, 0.024, 0), Vector3(0.035, 0.02, 0)], 0.0035, "#e8e4d8 r0.2", _cup)
	_drink = handle("Drink the tea", Vector3(0.15, 0.1, 0.15), Vector3(0.12, 0.6, 0.12), func(_player: Player) -> void:
		if tea:
			tea = false
			sound("lab_signals_sip", Vector3(0.12, 0.6, 0.12), -8.0)
			Captions.say(self, "Cold, with lemon.", 2.5)
		else:
			Captions.say(self, "Empty. You could swear it was warmer than that.", 2.5)
		_show())
	_drink.name = "Tea"
	_show()


func _show() -> void:
	_light.visible = on
	_switch.prompt = "Turn the lamp off" if on else "Turn the lamp on"
	LabSignalsKit.paint(_shade, "#ffd9a0 g1.1" if on else "#d8c08c r0.8")
	(_cup.get_node(^"Tea") as Node3D).visible = tea
	_drink.prompt = "Drink the tea" if tea else "Look in the cup"


func capture() -> Variant:
	return {"on": on, "tea": tea}


func restore(state: Variant) -> void:
	on = bool(state.get("on", true))
	tea = bool(state.get("tea", true))
	_show()
