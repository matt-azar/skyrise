extends Prop
## An office clock that stopped at six minutes past five. The second hand would
## like to go on.

const FRONT := 0.036
const STOPPED := 2.0 # Seconds past the minute.
const NEAR := 4.0

var _second: Node3D
var _clock := 0.0
var _push := 0.0
var _ticks := 0


func _ready() -> void:
	var words_on_face: Array = []
	for hour: int in range(1, 13):
		var way := TAU * hour / 12.0
		words_on_face.append([str(hour), 0.030, sin(way) * 0.105, cos(way) * 0.105 - 0.004])
	words_on_face.append(["CORVANE", 0.0095, 0.0, 0.052])
	Office80Print.add(self, Vector3(0, 0, FRONT), words_on_face, "#2a2522 r0.8", "bold", 30.0)
	_hand(TAU * (5.0 + 6.0 / 60.0) / 12.0, 0.078, 0.0095, FRONT + 0.003)
	_hand(TAU * 6.0 / 60.0, 0.118, 0.0065, FRONT + 0.005)
	_second = pivot(Vector3(0, 0, FRONT + 0.0075))
	box(Vector3(0.0022, 0.15, 0.001), Vector3(0, 0.045, 0), "#b5562a r0.5", _second)
	cylinder(0.007, 0.003, Vector3.ZERO, "#b5562a r0.5", _second).rotation.x = PI / 2.0
	_second.rotation.z = -TAU * STOPPED / 60.0
	handle("Tap the glass", Vector3(0.3, 0.3, 0.06), Vector3(0, 0, 0.05), _tap)
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-0.16, -0.16, 0), Vector3(0.32, 0.32, 0.06))
	seen.screen_entered.connect(set_process.bind(true))
	seen.screen_exited.connect(set_process.bind(false))
	add_child(seen) # Trembles only while somebody could see it.
	set_process(false)


func _hand(angle: float, long: float, wide: float, z: float) -> void:
	var middle := pivot(Vector3(0, 0, z))
	middle.rotation.z = -angle
	part(Shapes.prism(PackedVector2Array([Vector2(-wide / 2.0, -0.022), Vector2(wide / 2.0, -0.022), Vector2(wide * 0.32, long), Vector2(-wide * 0.32, long)]),
			0.0012, Blocks.material("#1c1815 r0.5")), Vector3.ZERO, middle)


func _tap(_player: Player) -> void:
	sound("office80_glass_tap", Vector3(0, 0, FRONT), -6.0)
	fact("office80_wall_clock")
	_ticks += 1
	var steps := create_tween()
	for i: int in 3:
		steps.tween_callback(_step.bind(i + 1.0)).set_delay(0.55 if i == 0 else 1.0)
	steps.tween_callback(func() -> void:
		sound("office80_tick", Vector3(0, 0, FRONT), -2.0, 0.7)
		_push = 0.0
		if _ticks % 3 == 0:
			Captions.say(self, "(Six minutes past five. It seems surer each time.)")).set_delay(1.3)


func _step(to: float) -> void:
	_push = to
	sound("office80_tick", Vector3(0, 0, FRONT), -4.0)


func _process(delta: float) -> void:
	var before := _clock
	_clock += delta
	# Each second it tries, and falls back.
	var part_of := fmod(_clock, 1.0)
	var tremble := exp(-part_of * 9.0) * sin(part_of * 70.0) * 0.55 + sin(_clock * 31.0) * 0.05
	_second.rotation.z = -TAU * (STOPPED + _push + tremble) / 60.0
	if floorf(before) != floorf(_clock):
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_to(global_position) < NEAR:
			sound("office80_tick", Vector3(0, 0, FRONT), -20.0, 0.9)
