extends Prop
## A saucer for a cat nobody has labeled. Fill it and look away.

var milk := 0.0

var _milk: MeshInstance3D
var _pour: Interactable
var _bottle: Node3D
var _is_waiting := false


func _ready() -> void:
	remember()
	_milk = cylinder(0.05, 0.002, Vector3(0, 0.012, 0), "#f4f0e4 r0.15")
	_bottle = pivot(Vector3(0.2, 0, -0.03))
	part(HospitalPharmacy.joined({
		"#f2ede0 r0.12": [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.006), Vector2(0.038, 0.11), Vector2(0.02, 0.16), Vector2(0.02, 0.185), Vector2(0, 0.186)]), null, 16), Vector3.ZERO]],
		"#17307f r0.4": [[Blocks.cylinder_mesh(Vector3(0.046, 0.007, 0.046), "#17307f r0.4"), Vector3(0, 0.188, 0)]],
	}), Vector3.ZERO, _bottle)
	_pour = handle("Pour the cat some milk", Vector3(0.36, 0.22, 0.2), Vector3(0.1, 0.1, 0), _fill)
	Hospital.listen_to(_pour, "loop_hotel_purr", "Somebody was here. Somebody is still pleased about it.")
	_show()


func capture() -> float:
	return milk


func restore(state: Variant) -> void:
	milk = float(state) if state is float or state is int else 0.0
	_show()
	if milk > 0.0:
		_await_cat()


func _fill(_player: Player) -> void:
	if milk > 0.5:
		Captions.say(self, "It is full. The cat likes to be asked, and then not watched.")
		return
	sound("greenhouse_tea_pour", Vector3(0, 0.05, 0), -8.0)
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_bottle, "transform", Transform3D(Basis(Vector3.BACK, 1.9), Vector3(0.13, 0.13, 0)), 0.4)
	tween.tween_method(func(level: float) -> void:
		milk = level
		_show(), 0.0, 1.0, 1.2)
	tween.tween_property(_bottle, "transform", Transform3D(Basis.IDENTITY, Vector3(0.2, 0, -0.03)), 0.4)
	tween.tween_callback(_await_cat)


func _await_cat() -> void:
	if _is_waiting:
		return
	_is_waiting = true
	await get_tree().create_timer(12.0, false).timeout
	var hospital := Hospital.of(self)
	var drink := func() -> void:
		milk = 0.0
		_is_waiting = false
		_show()
		sound("greenhouse_purr", Vector3(0, 0.1, 0), -14.0)
	if hospital != null:
		hospital.when_unseen(self, Vector3(0, 0.05, 0), drink, 1.6)


func _show() -> void:
	_milk.visible = milk > 0.02
	_milk.position.y = 0.007 + 0.009 * milk
	_milk.scale = Vector3(0.6 + 0.4 * milk, 1, 0.6 + 0.4 * milk)
	_pour.prompt = "Look at the milk" if milk > 0.5 else "Pour the cat some milk"
