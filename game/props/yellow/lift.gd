extends YellowProp
## A second pair of elevator doors where no shaft is. The button works. The car always
## comes to the other one.

var _lamp: MeshInstance3D
var _left := 0.0
var _on: ShaderMaterial
var _off: ShaderMaterial


func _ready() -> void:
	piece("doors/lift")
	piece("doors/call", Vector3(0.95, 1.1, 0))
	_lamp = piece("doors/call_button", Vector3(0.95, 1.1, 0.0045))
	_on = YellowLook.paint(Color(1.0, 0.72, 0.3), 0.1, 1.8)
	_off = YellowLook.paint(Color(0.75, 0.70, 0.55), 0.1)
	_lamp.material_override = _off
	handle("Call the elevator", Vector3(0.14, 0.2, 0.08), Vector3(0.95, 1.1, 0.02), func(_by: Player) -> void: call_car())


func call_car() -> void:
	sound("button", Vector3(0.95, 1.1, 0.02), -8.0)
	_lamp.material_override = _on
	yellow().light.tell_materials()
	if _left <= 0.0:
		_left = 9.0


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0: # Behind the player, and across the floor.
		_lamp.material_override = _off
		Sounds.play(yellow(), "elevator_ding", Vector3(0, 2.3, 1.4), -4.0)
		yellow().tell(&"car")


func is_waiting() -> bool:
	return _left > 0.0
