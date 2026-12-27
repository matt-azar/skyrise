class_name MoonSurfaceHatch
extends Prop
## An iron hatch in the ground, marked 68. It never opens.

const LISTEN := 10.0
const FAINT := -24.0 # Decibels

var _things: Dictionary[String, Mesh] = {}
var _wheel: Node3D
var _below: AudioStreamPlayer
var _hush: Tween


## Runs on the reading thread.
func prepare() -> void:
	_things = MoonSurfaceKit.meshes("things")


func _ready() -> void:
	if _things.is_empty():
		prepare()
	var paint := MoonSurfaceKit.paint(false, 0.25, -0.05)
	for id: String in ["HatchRing", "HatchLid"]:
		MoonSurfaceKit.show_painted(self, _things[id], paint)
	var number := MoonSurfaceKit.lettering(self, "68", 0.24, Vector3(0, 0.193, 0.3), Color("c8a050"), "serif_bold")
	number.rotation.x = -PI / 2.0 + 0.11
	_wheel = pivot(Vector3(0, 0.29, -0.06))
	MoonSurfaceKit.show_painted(self, _things["HatchWheel"], MoonSurfaceKit.paint(), Vector3.ZERO, _wheel)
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
