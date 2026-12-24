class_name MobyCabinBell
extends Prop
## The steward's dinner bell, on the mizzenmast in the mess. The first bell is
## for the captain and his mates, who are called down one by one, each by the one
## before. The second is for the harpooneers.

const AT := Vector3(0, 1.62, 0.16)

var _bell: Node3D
var _voice: Voice
var _calling := false
var _rings := 0


func _ready() -> void:
	const BRASS := "#a8874a r0.35 m0.9"
	tube([Vector3(0, 1.74, -0.02), Vector3(0, 1.76, 0.1), Vector3(0, 1.72, 0.16), Vector3(0, 1.69, 0.16)], 0.008, "#26282a r0.6 m0.6")
	_bell = pivot(AT + Vector3(0, 0.07, 0))
	part(HotelParts.shared("moby_dinner_bell", func() -> Array: return [
		HotelParts.lathe([Vector2(0.062, -0.12), Vector2(0.066, -0.115), Vector2(0.05, -0.08), Vector2(0.038, -0.035), Vector2(0.024, -0.012), Vector2(0.008, 0.0), Vector2(0, 0.0)], 0, 0, 0, BRASS), HotelParts.lathe([Vector2(0, -0.01), Vector2(0.03, -0.035), Vector2(0.062, -0.12)], 0, 0, 0, "#3a2c14 r0.8"),
		HotelParts.tube([Vector3(0, -0.02, 0), Vector3(0, -0.22, 0)], 0.0035, "#8f7a55 r0.95"), [Shapes.sphere(Vector3(0.022, 0.026, 0.022), Blocks.material(BRASS), 10), Transform3D(Basis.IDENTITY, Vector3(0, -0.11, 0))],
		[Shapes.sphere(Vector3(0.02, 0.026, 0.02), Blocks.material("#8f7a55 r0.95"), 8), Transform3D(Basis.IDENTITY, Vector3(0, -0.225, 0))]]), Vector3.ZERO, _bell)
	_voice = Voice.add_to(self, Vector3.ZERO, 1.0)
	_voice.earshot = 12.0
	handle("Ring for dinner", Vector3(0.2, 0.36, 0.2), AT, func(_player: Player) -> void: ring())


func ring() -> void:
	sound("moby_cabin_bell", AT, -2.0)
	var tween := create_tween()
	for i: int in 5:
		tween.tween_property(_bell, "rotation:z", 0.5 * (-1.0 if i % 2 else 1.0), 0.12)
	tween.tween_property(_bell, "rotation:z", 0.0, 0.3)
	var ship := Pequod.of(self)
	if _calling or ship == null:
		return
	ship.tell(&"cabin_dinner")
	_calling = true
	_rings += 1
	var first := _rings % 2 == 0 # The table is laid for the officers already.
	if first:
		await _call_down("call_starbuck", Vector3(0.8, 2.2, 2.4))
		await _call_down("call_stubb", Vector3(-1.6, 2.6, 0.6))
		await _call_down("call_flask", Vector3(2.0, 2.8, -1.2))
	else:
		await _call_down("call_harpooneers", Vector3(0.4, 1.45, -2.0))
	_calling = false


## Each voice comes from a little farther off.
func _call_down(line: String, at: Vector3) -> void:
	await get_tree().create_timer(1.6, false).timeout
	if not is_inside_tree():
		return
	_voice.position = at
	_voice.speak("moby_cabin/" + line)
	while is_inside_tree() and _voice.is_speaking():
		await get_tree().create_timer(0.3, false).timeout
