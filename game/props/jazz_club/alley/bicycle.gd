extends Prop
## A delivery bicycle on its stand. The bell rings and the back wheel goes round.

const HUB := Vector3(-0.52, 0.33, 0)
const CRANK := Vector3(-0.04, 0.3, 0)

var _wheel: Node3D
var _crank: Node3D
var _speed := 0.0
var _tick: AudioStreamPlayer3D


func _ready() -> void:
	_wheel = pivot(HUB)
	var parts: Array = [[Shapes.tube(_ring(0.315), 0.017, Blocks.material("#16161a r0.8"), 7), Transform3D.IDENTITY], [Shapes.tube(_ring(0.294), 0.009, Blocks.material("#c9c8c4 r0.25 m1"), 5), Transform3D.IDENTITY]]
	for i: int in 18:
		var a := TAU * i / 18.0
		parts.append([Shapes.tube(PackedVector3Array([Vector3(0, 0, 0.03 * (1 if i % 2 else -1)), Vector3(cos(a), sin(a), 0) * 0.292]), 0.0016, Blocks.material("#c9c8c4 r0.25 m1"), 3), Transform3D.IDENTITY])
	part(LullAlley.joined(parts), Vector3.ZERO, _wheel)
	_crank = pivot(CRANK)
	var turned := Basis(Vector3.RIGHT, PI / 2.0)
	parts = [[Shapes.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.098, 0), Vector2(0.098, 0.006), Vector2(0.075, 0.006)]), Blocks.material("#c9c8c4 r0.25 m1"), 26), Transform3D(turned, Vector3(0, 0, 0.055))]]
	for side: float in [-1.0, 1.0]:
		parts.append([Blocks.rounded_mesh(Vector3(0.018, 0.17, 0.012), 0.004, "#c9c8c4 r0.25 m1"), Transform3D(Basis.IDENTITY, Vector3(0, side * 0.08, side * 0.075))])
		parts.append([Blocks.rounded_mesh(Vector3(0.09, 0.02, 0.07), 0.006, "#1a1512 r0.7"), Transform3D(Basis.IDENTITY, Vector3(0, side * 0.165, side * 0.12))])
	part(LullAlley.joined(parts), Vector3.ZERO, _crank)
	part(Shapes.tube(PackedVector3Array([Vector3(-0.52, 0.365, 0.058), Vector3(-0.04, 0.398, 0.058)]), 0.004, Blocks.material("#2b2a2b r0.5 m0.6"), 4), Vector3.ZERO)
	part(Shapes.tube(PackedVector3Array([Vector3(-0.52, 0.295, 0.058), Vector3(-0.04, 0.202, 0.058)]), 0.004, Blocks.material("#2b2a2b r0.5 m0.6"), 4), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var plate := pivot(Vector3(0.165, 0.625, side * 0.0075))
		plate.rotation.y = 0.0 if side > 0.0 else PI
		words("QUILL & DAUGHTER", 0.036, Vector3.ZERO, Color("e6dabd"), "sign", plate)
		words("Deliveries, however late", 0.026, Vector3(-0.0, -0.05, 0), Color("d9a05f"), "script", plate)
	var bell := pivot(Vector3(0.35, 1.02, 0.14))
	part(Shapes.lathe(PackedVector2Array([Vector2(0.026, 0), Vector2(0.024, 0.012), Vector2(0.014, 0.022), Vector2(0.0, 0.025)]), Blocks.material("#c9c8c4 r0.2 m1"), 18), Vector3.ZERO, bell)
	handle("Ring the bell", Vector3(0.14, 0.12, 0.14), Vector3(0.35, 1.03, 0.14), func(_by: Player) -> void:
		sound("jazz_alley_bike_bell", bell.position, -6.0)
		var shake := create_tween()
		shake.tween_property(bell, ^"rotation:z", 0.25, 0.05)
		shake.tween_property(bell, ^"rotation:z", 0.0, 0.2))
	handle("Turn the pedals", Vector3(0.36, 0.36, 0.34), CRANK, func(_by: Player) -> void:
		_speed = minf(_speed + 7.0, 16.0)
		set_process(true)
		if not _tick.playing:
			_tick.play())
	handle("Read the label", Vector3(0.24, 0.1, 0.24), Vector3(0.6, 1.0, 0.03), func(_by: Player) -> void:
		Captions.say(self, "\"The Lull, 44th floor. Ring at the back. Mind the stairs, all of them.\"", 5.0))
	_tick = loop("loop_jazz_alley_freewheel", HUB, -14.0, 7.0)
	set_process(false)


static func _ring(r: float) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in 25:
		path.append(Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * r)
	return path


func _process(delta: float) -> void:
	_wheel.rotation.z -= _speed * delta
	_crank.rotation.z -= maxf(_speed - 9.0, 0.0) * delta
	_speed = move_toward(_speed, 0.0, delta * 2.2)
	_tick.pitch_scale = clampf(_speed / 9.0, 0.12, 1.6)
	if _speed <= 0.05:
		_tick.stop()
		set_process(false)
