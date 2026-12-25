class_name MoonSurfaceHatch
extends Prop
## An iron hatch in the ground, marked 68. It never opens.

const IRON := "#33302e r0.55 m0.3"
const BRASS := "#a8843c r0.35 m0.5"
const LISTEN := 10.0
const FAINT := -24.0 # Decibels

var _wheel: Node3D
var _below: AudioStreamPlayer
var _hush: Tween


func _ready() -> void:
	var shape := MoonSurfaceShape.new()
	shape.lathe([Vector2(0.62, -0.2), Vector2(0.82, -0.2), Vector2(0.82, 0.1), Vector2(0.76, 0.15), Vector2(0.66, 0.15), Vector2(0.62, 0.1)], Vector3.ZERO, IRON, Vector3.ZERO, 40)
	for i: int in 16:
		var a := TAU * i / 16.0
		shape.ball(Vector3(0.055, 0.04, 0.055), Vector3(sin(a) * 0.71, 0.15, cos(a) * 0.71), BRASS, Vector3.ZERO, 8)
	for x: float in [-0.2, 0.2]:
		shape.rounded(Vector3(0.1, 0.09, 0.3), 0.02, Vector3(x, 0.17, -0.68), IRON)
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint()))
	var lid := MoonSurfaceShape.new()
	lid.lathe([Vector2(0, -0.1), Vector2(0.62, -0.1), Vector2(0.62, 0.1), Vector2(0.58, 0.14), Vector2(0.42, 0.18), Vector2(0.2, 0.2), Vector2(0, 0.205)], Vector3.ZERO, IRON, Vector3.ZERO, 40)
	MoonSurfaceKit.show_mesh(self, lid.finish(MoonSurfaceKit.paint()), Vector3.ZERO)
	var number := MoonSurfaceKit.lettering(self, "68", 0.24, Vector3(0, 0.193, 0.3), Color("c8a050"), "serif_bold")
	number.rotation.x = -PI / 2.0 + 0.11
	_wheel = pivot(Vector3(0, 0.29, -0.06))
	var wheel := MoonSurfaceShape.new()
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(Vector3(sin(TAU * i / 24.0) * 0.19, 0, cos(TAU * i / 24.0) * 0.19))
	wheel.tube(rim, 0.017, BRASS)
	for i: int in 3:
		var a := TAU * i / 3.0
		wheel.tube([Vector3.ZERO, Vector3(sin(a) * 0.19, 0, cos(a) * 0.19)], 0.012, BRASS)
	wheel.cylinder(0.03, 0.14, Vector3(0, -0.04, 0), IRON)
	MoonSurfaceKit.show_mesh(self, wheel.finish(MoonSurfaceKit.paint()), Vector3.ZERO, _wheel)
	Blocks.add_shape(self, "Hatch", Vector3(1.5, 0.3, 1.5), Vector3(0, 0.0, 0))
	handle("Turn the wheel", Vector3(0.42, 0.16, 0.42), Vector3(0, 0.3, -0.06), func(_who: Player) -> void: _try())
	handle("Listen at the hatch", Vector3(0.26, 0.14, 0.5), Vector3(-0.42, 0.22, 0.0), func(_who: Player) -> void: _listen())
	_below = AudioStreamPlayer.new()
	_below.bus = Sounds.ROOM_BUS # Muffled, as everything is out here.
	_below.stream = Sounds.stream("loop_haunted_attic_clock")
	add_child(_below)
	MoonBase.outdoors(self)


func _try() -> void:
	var tween := create_tween()
	tween.tween_property(_wheel, ^"rotation:y", 0.16, 0.9).from(0.0).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.4)
	tween.tween_property(_wheel, ^"rotation:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	sound("moon_surface_wheel", Vector3.UP * 0.2, 4.0)


func _listen() -> void:
	_below.volume_db = -50.0
	if not _below.playing:
		_below.play()
	if _hush != null:
		_hush.kill()
	_hush = create_tween()
	_hush.tween_property(_below, ^"volume_db", FAINT, 1.5)
	_hush.tween_interval(LISTEN)
	_hush.tween_property(_below, ^"volume_db", -50.0, 2.0)
	_hush.tween_callback(_below.stop)
