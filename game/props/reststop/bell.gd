extends Prop
## The bell on the store's counter. Somebody in the back answers.

const ANSWERS: Array[String] = ["store_1", "store_2", "store_3", "store_4"]

var rings := 0

var _button: Node3D
var _voice: Voice
var _since := 99.0


func _ready() -> void:
	remember()
	# A foot with a lip, the round dome standing clear of it, and a plunger in a collar.
	lathe([Vector2(0, 0), Vector2(0.044, 0), Vector2(0.047, 0.003), Vector2(0.045, 0.007), Vector2(0.036, 0.009), Vector2(0.012, 0.01), Vector2(0.008, 0.016), Vector2(0, 0.016)],
			Vector3.ZERO, "#1c2022 r0.35")
	lathe([Vector2(0.03, 0.0125), Vector2(0.0418, 0.0115), Vector2(0.043, 0.014), Vector2(0.0405, 0.017), Vector2(0.0395, 0.022), Vector2(0.0372, 0.029), Vector2(0.0325, 0.036),
			Vector2(0.0255, 0.0415), Vector2(0.0165, 0.045), Vector2(0.008, 0.0465), Vector2(0, 0.047)], Vector3.ZERO, "chrome")
	lathe([Vector2(0.0085, 0.0455), Vector2(0.0085, 0.0485), Vector2(0.006, 0.0505), Vector2(0, 0.0505)], Vector3.ZERO, "chrome")
	_button = pivot(Vector3(0, 0.046, 0))
	cylinder(0.0035, 0.014, Vector3(0, 0.005, 0), "chrome", _button)
	lathe([Vector2(0, 0.011), Vector2(0.0062, 0.0112), Vector2(0.0072, 0.0138), Vector2(0.0055, 0.0162), Vector2(0, 0.0168)], Vector3.ZERO, "#1c2022 r0.3", _button)
	# Behind the door in the back wall.
	_voice = Voice.add_to(self, to_local(FloorManager.containing(self).floor_root.to_global(Vector3(10.4, 1.5, -6.6))) if FloorManager.containing(self) != null else Vector3(0, 1, -5), -4.0)
	_voice.earshot = 16.0
	handle("Ring the bell", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.04, 0), func(_player: Player) -> void: ring())


func capture() -> Variant:
	return rings


func restore(state: Variant) -> void:
	rings = int(state)


func ring() -> void:
	sound("desk_bell", Vector3.ZERO, -6.0)
	var push := create_tween()
	push.tween_property(_button, "position:y", 0.041, 0.04)
	push.tween_property(_button, "position:y", 0.046, 0.1)
	if _voice.is_speaking() or _since < 3.0:
		return
	_since = 0.0
	await get_tree().create_timer(1.6, false).timeout
	_voice.speak("reststop/" + ANSWERS[rings % ANSWERS.size()])
	rings += 1


func _process(delta: float) -> void:
	_since += delta
