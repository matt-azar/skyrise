extends Prop
## It ticks. Turn the valve and it ticks about that.

var is_on := true

var _wheel: Node3D
var _valve: Interactable
var _hiss: AudioStreamPlayer3D
var _until := 2.0
var _warm := 1.0


func _ready() -> void:
	remember()
	_wheel = pivot(Vector3(0.67, 0.17, 0.12))
	part(WaitingKit.join([[Blocks.cylinder_mesh(Vector3(0.07, 0.014, 0.07), "#2a2520 r0.4"), WaitingKit.at(0, 0, 0, Vector3(0, 0, PI / 2))],
		[Blocks.box_mesh(Vector3(0.016, 0.012, 0.075), "#b8452e r0.4"), WaitingKit.at(0.003, 0, 0)]]), Vector3.ZERO, _wheel)
	_hiss = loop("loop_waiting_hiss", Vector3(0.6, 0.2, 0.12), -26.0, 5.0)
	_valve = handle("", Vector3(0.2, 0.24, 0.24), Vector3(0.65, 0.18, 0.14), func(_player: Player) -> void:
		is_on = not is_on
		sound("waiting_valve", _wheel.position, -10.0)
		_until = 0.8
		_show())
	handle("Warm your hands", Vector3(1.1, 0.7, 0.24), Vector3(-0.05, 0.4, 0.14), func(_player: Player) -> void:
		Captions.say(self, "(Warm. It ticks when you take your hands away.)" if _warm > 0.5 else "(Nearly cold. It's thinking about it.)")
		_until = 0.5)
	_show()


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_warm = 1.0 if is_on else 0.0
	_show()


func _show() -> void:
	_valve.prompt = "Close the valve" if is_on else "Open the valve"
	create_tween().tween_property(_wheel, "rotation:x", 0.0 if is_on else TAU * 1.25, 0.7)
	_hiss.playing = is_on


func _process(delta: float) -> void:
	_warm = move_toward(_warm, 1.0 if is_on else 0.0, delta / 40.0)
	_until -= delta
	if _until <= 0.0:
		_until = randf_range(0.4, 3.2) if absf(_warm - 0.5) < 0.49 else randf_range(3.0, 12.0)
		if is_on or _warm > 0.05:
			sound("waiting_tick", Vector3(randf_range(-0.5, 0.5), 0.4, 0.12), randf_range(-22.0, -13.0), randf_range(0.8, 1.25))
