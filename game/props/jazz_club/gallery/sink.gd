class_name LullGallerySink
extends Prop
## A pedestal sink with two taps. The water runs until it is turned off, and fills
## whatever is held under it.

const SPOUT := Vector3(0, 0.985, 0.085)
const FALL := 0.115

var hot := false
var cold := false
var washed := 0

var _streams: Array[MeshInstance3D] = []
var _turns: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _hiss: AudioStreamPlayer3D


func _ready() -> void:
	for i: int in 2:
		var side := -0.085 if i == 0 else 0.085
		var cross := pivot(Vector3(side, 0.955, -0.1))
		for bar: Vector3 in [Vector3(0.058, 0.01, 0.01), Vector3(0.01, 0.01, 0.058)]:
			box(bar, Vector3(0, 0.02, 0), "#c9c8c4 r0.25 m1", cross)
		ball(0.011, Vector3(0, 0.026, 0), "#efe9da r0.2", cross)
		_turns.append(cross)
		_handles.append(handle("", Vector3(0.12, 0.12, 0.14), Vector3(side, 0.98, -0.1), func(_by: Player) -> void: turn(i == 0)))
	var stream := cylinder(0.007, FALL, SPOUT - Vector3(0, FALL / 2.0, 0), "#d8ecf4 r0.05 a0.5")
	_streams.append(stream)
	_hiss = loop("loop_water_tap", SPOUT, -14.0, 9.0)
	handle("Wash your hands", Vector3(0.34, 0.12, 0.2), Vector3(0, 0.88, 0.1), _wash)
	_show()


func turn(is_hot: bool) -> void:
	if is_hot:
		hot = not hot
	else:
		cold = not cold
	sound("hotel_tap_squeak", SPOUT, -14.0, 1.0 if is_hot else 1.12)
	_show()


func is_running() -> bool:
	return hot or cold


func _show() -> void:
	_streams[0].visible = is_running()
	_streams[0].scale = Vector3(1.35, 1, 1.35) if hot and cold else Vector3.ONE
	for i: int in 2:
		var open := hot if i == 0 else cold
		_handles[i].prompt = "%s the %s water" % ["Turn off" if open else "Turn on", "hot" if i == 0 else "cold"]
		create_tween().tween_property(_turns[i], ^"rotation:y", 2.2 if open else 0.0, 0.3)
	if is_running() and not _hiss.playing:
		_hiss.play()
	elif not is_running():
		_hiss.stop()


func _wash(by: Player) -> void:
	var held := Hands.carried(self)
	if not is_running():
		cold = true
		_show()
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(by).describe()
		Captions.say(self, "It is full.")
		return
	washed += 1
	Captions.say(self, "Your hands are clean. There are towels on the tray." if hot else "Your hands are clean.")
	fact("jazz_sink")
