extends YellowProp
## A second pair of elevator doors where no shaft is. The button works. The car always
## comes to the other one.

var _lamp: MeshInstance3D
var _left := 0.0
var _on: ShaderMaterial
var _off: ShaderMaterial


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.596, 2.15, 0.02), Vector3(side * 0.3, 1.075, 0.02), "yellow_steel")
		box(Vector3(0.1, 2.27, 0.07), Vector3(side * 0.65, 1.135, 0.035), "#8b8472 r0.35 m0.7")
	box(Vector3(1.4, 0.12, 0.07), Vector3(0, 2.21, 0.035), "#8b8472 r0.35 m0.7")
	box(Vector3(1.2, 0.006, 0.09), Vector3(0, 0.003, 0.045), "#6c685c r0.35 m0.7")
	rounded(Vector3(0.09, 0.15, 0.01), 0.004, Vector3(0.95, 1.1, 0.005), "yellow_steel")
	_lamp = cylinder(0.019, 0.012, Vector3(0.95, 1.1, 0.013), "yellow_paper")
	_lamp.rotation.x = PI / 2.0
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
