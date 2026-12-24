extends Prop
## Two taps over the barber's basin. The hot one steams up the mirror.

@export var spout := Vector3(0, 1.06, 0.2)
@export var fall := 0.2

var _streams: Array[MeshInstance3D] = []
var _hiss: AudioStreamPlayer3D
var _on: Array[bool] = [false, false]
var _handles: Array[Interactable] = []
var _wheels: Array[Node3D] = []


func _ready() -> void:
	tube([spout + Vector3(0, -0.19, -0.13), spout + Vector3(0, 0.04, -0.13), spout + Vector3(0, 0.075, -0.1), spout + Vector3(0, 0.07, -0.02), spout], 0.013, "hotel_gold")
	_streams.append(cylinder(0.007, fall, spout + Vector3(0, -fall / 2.0, 0), "#d8ecf4 r0.05 a0.5"))
	_streams[0].hide()
	_hiss = loop("loop_water_tap", spout, -12.0, 12.0)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var at := spout + Vector3(side * 0.15, -0.13, -0.12)
		cylinder(0.016, 0.07, at + Vector3(0, -0.025, 0), "hotel_gold")
		var wheel := pivot(at + Vector3(0, 0.02, 0))
		for turn: int in 2:
			rounded(Vector3(0.075, 0.012, 0.014), 0.005, Vector3.ZERO, "hotel_gold", wheel).rotation.y = turn * PI / 2.0
		cylinder(0.014, 0.004, Vector3(0, 0.009, 0), "hotel_china", wheel)
		var letter := words("H" if i == 0 else "C", 0.018, Vector3(0, 0.0125, 0), Color("a02028") if i == 0 else Color("20406a"), "deco", wheel)
		letter.rotation.x = -PI / 2.0
		letter.visibility_range_end = 3.0
		_wheels.append(wheel)
		_handles.append(handle("", Vector3(0.12, 0.12, 0.12), at + Vector3(0, 0.01, 0.01), func(_player: Player) -> void: _turn(i)))
	_show()
	set_process(false)


func _turn(i: int) -> void:
	_on[i] = not _on[i]
	sound("switch", spout, -20.0, 0.6)
	create_tween().tween_property(_wheels[i], "rotation:y", 2.4 if _on[i] else 0.0, 0.4)
	_show()
	set_process(_on[0])


func _show() -> void:
	var any := _on[0] or _on[1]
	_streams[0].visible = any
	if any and not _hiss.playing:
		_hiss.play()
	elif not any:
		_hiss.stop()
	_handles[0].prompt = "Turn off the hot tap" if _on[0] else "Turn on the hot tap"
	_handles[1].prompt = "Turn off the cold tap" if _on[1] else "Turn on the cold tap"


func _process(delta: float) -> void:
	var mirror := get_tree().get_first_node_in_group(HotelBarberMirror.GROUP) as HotelBarberMirror
	if mirror != null:
		mirror.steam(delta * (0.12 if not _on[1] else 0.05))
