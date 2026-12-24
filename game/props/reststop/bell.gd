extends Prop
## The bell on the store's counter. Somebody in the back will be right there.

const ANSWERS: Array[String] = ["store_1", "store_2", "store_3", "store_4"]

var rings := 0

var _button: Node3D
var _voice: Voice
var _since := 99.0


func _ready() -> void:
	remember()
	lathe([Vector2(0.045, 0), Vector2(0.045, 0.008), Vector2(0, 0.01)], Vector3.ZERO, "#1c2022 r0.4")
	lathe([Vector2(0.042, 0.012), Vector2(0.038, 0.03), Vector2(0.02, 0.043), Vector2(0, 0.046)], Vector3.ZERO, "chrome")
	_button = pivot(Vector3(0, 0.046, 0))
	cylinder(0.005, 0.014, Vector3(0, 0.005, 0), "chrome", _button)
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
