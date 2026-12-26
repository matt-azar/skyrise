class_name LullAlleySpare
extends Prop
## A crate with a spare glass L in the straw, and the pole that hangs letters on the sign.

var taken := false

var _glass: Node3D
var _take: Interactable
var _pole: Interactable


func _ready() -> void:
	_glass = pivot(Vector3(0.0, 0.275, 0.02))
	_add_letter(_glass, 0.36)
	_take = handle("Take the spare letter", Vector3(0.84, 0.16, 0.34), Vector3(0, 0.3, 0), _on_take)
	_pole = handle("Hang a letter with the pole", Vector3(0.2, 1.5, 0.3), Vector3(-0.34, 1.3, 0.1), func(by: Player) -> void: _hang(by))
	FloorManager.when_complete(_show)


## A bent L of clear glass, lying down, `size` meters tall.
static func _add_letter(parent: Node3D, size: float) -> void:
	for d: float in [0.0, 0.03]:
		var path := PackedVector3Array([Vector3(-0.3 * size + d, 0, -0.5 * size), Vector3(-0.3 * size + d, 0, 0.42 * size - d), Vector3(-0.22 * size + d, 0, 0.5 * size - d), Vector3(0.3 * size, 0, 0.5 * size - d)])
		Blocks.add_mesh(parent, "Glass", Shapes.tube(path, 0.007, Blocks.material("#c9d2d0 r0.05"), 8), Vector3.ZERO)


func _show() -> void:
	var sign_ := LullAlleySign.of(self)
	var here := not taken and not (sign_ != null and sign_.tube_good)
	_glass.visible = here
	LullAlley.allow(_take, here)


func _on_take(player: Player) -> void:
	taken = true
	_show()
	var letter := Held.new(&"jazz_neon_letter", "Glass letter L", Vector3(0.24, 0.04, 0.36))
	letter.precious = true
	_add_letter(letter, 0.36)
	letter.pose = Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.2, -0.24, -0.6))
	Hands.of(player).take(letter)
	letter.tree_exited.connect(_lost.bind(letter))
	sound("hotel_clink", Vector3(0, 0.3, 0), -14.0, 1.2)


## A letter that is gone for good, and not on the sign, is back in its straw.
func _lost(letter: Held) -> void:
	if is_inside_tree() and letter.is_queued_for_deletion():
		_return.call_deferred()


func _return() -> void:
	taken = false
	_show()


func _hang(player: Player) -> void:
	var sign_ := LullAlleySign.of(self)
	if sign_ == null:
		return
	if not Hands.has(self, "jazz_neon_letter"):
		Captions.say(self, "Take the spare letter first." if not sign_.tube_good else "Every letter is up.")
		return
	if sign_.main:
		sound("jazz_alley_bite", Vector3(-0.35, 1.4, 0.1), -10.0)
		Captions.say(self, "Turn off the main switch in the transformer box first.")
		return
	Hands.of(player).discard()
	taken = true
	sign_.tube_good = true
	_show()
	var up := pivot(sign_.global_transform * Vector3(1.5, -1.3, 0.5))
	up.top_level = true
	up.rotation.y = sign_.global_rotation.y
	var letter := pivot(Vector3(0, 0.02, 0), up)
	letter.rotation.x = PI / 2.0
	_add_letter(letter, 0.92)
	cylinder(0.013, 2.2, Vector3(0, -1.2, 0), "#a88854 r0.6", up)
	LullAlley.allow(_pole, false)
	var lift := create_tween()
	lift.tween_property(up, ^"global_position", sign_.global_transform * Vector3(1.5, 0.66, 0.42), 1.5).set_trans(Tween.TRANS_SINE)
	lift.tween_property(up, ^"global_position", sign_.global_transform * Vector3(1.5, 0.66, 0.2), 0.4)
	lift.tween_callback(func() -> void:
		sound("click", to_local(up.global_position), -4.0)
		letter.visible = false
		Captions.say(self, "The letter is in place."))
	lift.tween_property(up, ^"global_position", sign_.global_transform * Vector3(1.5, -1.3, 0.5), 1.0)
	lift.tween_callback(func() -> void:
		up.queue_free()
		LullAlley.allow(_pole, true)
		sign_.refresh())
