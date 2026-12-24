class_name MobyCabinPump
extends Prop
## The pantry's pump and lead sink. It fills what is held under it.

const SPOUT := Vector3(0, 1.12, 0.06)

var _arm: Node3D
var _water: MeshInstance3D
var _handle: Interactable
var _pumping := false


func _ready() -> void:
	const IRON := "#33383a r0.55 m0.6"
	part(HotelParts.merge([HotelParts.lathe([Vector2(0.05, 0), Vector2(0.055, 0.02), Vector2(0.035, 0.03), Vector2(0.036, 0.3), Vector2(0.046, 0.32), Vector2(0.046, 0.35), Vector2(0.02, 0.37), Vector2(0, 0.37)], 0, 0.9, -0.13, IRON),
			HotelParts.tube([Vector3(0, 1.13, -0.12), Vector3(0, 1.15, -0.02), Vector3(0, 1.15, 0.04), Vector3(0, 1.12, 0.06)], 0.014, IRON)]), Vector3.ZERO)
	_arm = pivot(Vector3(0.0, 1.24, -0.13))
	part(HotelParts.shared("moby_pump_arm", func() -> Array: return [HotelParts.tube([Vector3(0, 0, 0), Vector3(0.1, 0.06, 0), Vector3(0.22, 0.04, 0.02), Vector3(0.3, -0.06, 0.03)], 0.009, IRON), [Shapes.sphere(Vector3(0.034, 0.05, 0.034), Blocks.material("moby_beam_loose"), 10), Transform3D(Basis.IDENTITY, Vector3(0.305, -0.08, 0.03))]]), Vector3.ZERO, _arm)
	_water = cylinder(0.008, 0.2, SPOUT + Vector3(0, -0.11, 0), "#a9bfc4 r0.08 a0.55")
	_water.hide()
	_handle = handle("Work the pump", Vector3(0.42, 0.42, 0.34), Vector3(0.1, 1.14, -0.02), func(player: Player) -> void: pump(player))


func pump(player: Player) -> void:
	if _pumping:
		return
	_pumping = true
	sound("moby_cabin_pump", SPOUT, -4.0)
	var tween := create_tween()
	for i: int in 2:
		tween.tween_property(_arm, "rotation:z", 0.5, 0.35).set_trans(Tween.TRANS_SINE)
		tween.tween_property(_arm, "rotation:z", -0.15, 0.4).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_arm, "rotation:z", 0.0, 0.2)
	await get_tree().create_timer(0.6, false).timeout
	if not is_inside_tree():
		return
	_water.show()
	var held := Hands.of(player).item
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(player).describe()
		Captions.say(self, "Filled. It has been in the cask since Nantucket, and tastes of the journey.")
	await get_tree().create_timer(1.1, false).timeout
	if is_inside_tree():
		_water.hide()
		_pumping = false
