extends Prop
## A large button marked PLEASE DO NOT PRESS. It is not connected to anything but
## the public address system.

var presses := 0

var _cap: Node3D
var _lit := 0


func _ready() -> void:
	remember()
	part(LabFrontKit.picture("do_not"), Vector3(0, 0.15, 0.016))
	_cap = pivot(Vector3(0, -0.04, 0.05))
	part(Shapes.lathe(PackedVector2Array([Vector2(0.048, -0.02), Vector2(0.048, 0.012), Vector2(0.036, 0.024), Vector2(0, 0.029)]), Blocks.material("#a81f6b r0.3"), 24), Vector3.ZERO, _cap).rotation.x = PI / 2.0
	handle("Do not press the button", Vector3(0.2, 0.2, 0.12), Vector3(0, -0.04, 0.06), func(_player: Player) -> void: _press())


func capture() -> Variant:
	return presses


func restore(state: Variant) -> void:
	presses = int(state)


func _press() -> void:
	presses += 1
	_lit += 1
	var mine := _lit
	sound("lab_front_button", _cap.position, -4.0, 0.8)
	var push := create_tween()
	push.tween_property(_cap, "position:z", 0.036, 0.06)
	push.tween_property(_cap, "position:z", 0.05, 0.2)
	var face := _cap.get_child(0) as MeshInstance3D
	face.set_surface_override_material(0, Blocks.material("#d8409a r0.3 g1.2"))
	LabFrontAddress.say(self, "pa_button_%d" % (presses if presses <= 4 else randi() % 2 + 1))
	await get_tree().create_timer(1.6, false).timeout
	if mine == _lit:
		face.set_surface_override_material(0, null)
