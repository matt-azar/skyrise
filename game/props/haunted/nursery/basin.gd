class_name HauntedBasin
extends HauntedNursery
## A pedestal basin with two brass taps. The hot one steams the mirror. The cold
## one runs brown, then clear, and then for a moment not at all.

const RIM := 0.84

var _streams: Array[MeshInstance3D] = []
var _on: Array[bool] = [false, false]
var _hiss: AudioStreamPlayer3D
var _handles: Array[Interactable] = []
var _wheels: Array[Node3D] = []
var _steamer: Node


func _ready() -> void:
	var china := "#e2ded2 r0.12"
	var root := pivot(Vector3.ZERO)
	lathe([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.155, 0.02), Vector2(0.12, 0.06), Vector2(0.085, 0.16), Vector2(0.075, 0.4), Vector2(0.09, 0.58), Vector2(0.13, 0.66)], Vector3(0, 0, 0.24), china, root)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.09, 0.64), Vector2(0.2, 0.7), Vector2(0.285, 0.79), Vector2(0.3, RIM - 0.01), Vector2(0.292, RIM), Vector2(0.24, RIM), Vector2(0.226, RIM - 0.02), Vector2(0.18, 0.74), Vector2(0.03, 0.71), Vector2(0, 0.708)]), Blocks.material(china), 36, Vector2(1.0, 0.76)), Vector3(0, 0, 0.27), root)
	rounded(Vector3(0.58, 0.03, 0.14), 0.012, Vector3(0, RIM - 0.012, 0.075), china, root)
	rounded(Vector3(0.6, 0.12, 0.02), 0.008, Vector3(0, RIM + 0.05, 0.012), china, root)
	cylinder(0.018, 0.004, Vector3(0, 0.712, 0.27), "haunted_brass", root)
	rounded(Vector3(0.07, 0.022, 0.045), 0.01, Vector3(0.23, RIM + 0.012, 0.09), "#d8d0b0 r0.5", root)
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.09), Vector2(0.031, 0.09), Vector2(0.028, 0.006), Vector2(0, 0.006)], Vector3(-0.24, RIM + 0.003, 0.08), "#b8c8c0 r0.08 a0.5", root)
	for i: int in 2: # Two brushes, one small.
		tube([Vector3(-0.245 + i * 0.012, RIM + 0.01, 0.08), Vector3(-0.262 + i * 0.05, RIM + 0.15 - i * 0.04, 0.07)], 0.004, "haunted_bone", root)
		rounded(Vector3(0.012, 0.024, 0.012), 0.003, Vector3(-0.262 + i * 0.05, RIM + 0.15 - i * 0.04, 0.078), "#c8b890 r1", root)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var at := Vector3(side * 0.11, RIM + 0.003, 0.08)
		lathe([Vector2(0.018, 0), Vector2(0.018, 0.006), Vector2(0.011, 0.012), Vector2(0.011, 0.05), Vector2(0, 0.052)], at, "haunted_brass", root)
		tube([at + Vector3(0, 0.035, 0), at + Vector3(0, 0.045, 0.05), at + Vector3(0, 0.03, 0.09)], 0.009, "haunted_brass", root)
		var wheel := pivot(at + Vector3(0, 0.07, 0))
		tube([Vector3(0, -0.02, 0), Vector3.ZERO], 0.006, "haunted_brass", wheel)
		for k: int in 2:
			rounded(Vector3(0.05, 0.009, 0.009), 0.004, Vector3.ZERO, "haunted_brass", wheel).rotation.y = k * PI / 2.0
		cylinder(0.01, 0.006, Vector3(0, 0.005, 0), "#8a2420 r0.3" if i == 0 else "#24508a r0.3", wheel)
		fuse(wheel)
		_wheels.append(wheel)
		var stream := cylinder(0.005, 0.12, at + Vector3(0, -0.032, 0.093), "#d8ecf0 r0.05 a0.5")
		stream.hide()
		_streams.append(stream)
		_handles.append(handle("", Vector3(0.12, 0.17, 0.16), at + Vector3(0, 0.05, 0.03), func(_by: Player) -> void: _turn(i, not _on[i])))
	fuse(root)
	_hiss = loop("loop_water_tap", Vector3(0, RIM, 0.2), -12.0, 10.0)
	_steamer = Node.new()
	add_child(_steamer)
	_turn(0, false, true)
	_turn(1, false, true)


func _turn(i: int, now: bool, instant := false) -> void:
	_on[i] = now
	_handles[i].prompt = ("Turn off" if now else "Turn on") + (" the hot tap" if i == 0 else " the cold tap")
	_streams[i].visible = now
	if i == 0:
		if now:
			_steamer.add_to_group(HauntedBathTub.GROUP)
		else:
			_steamer.remove_from_group(HauntedBathTub.GROUP)
	if instant:
		return
	sound("hotel_tap_squeak", Vector3(0, RIM, 0.1), -12.0, 1.2)
	create_tween().tween_property(_wheels[i], ^"rotation:y", _wheels[i].rotation.y + (2.0 if now else -2.0), 0.3)
	if _on[0] or _on[1]:
		if not _hiss.playing:
			_hiss.play()
	else:
		_hiss.stop()
	if i == 1 and now:
		_streams[1].material_override = Blocks.material("#6a3a1a r0.1 a0.75")
		sound(N + "pipes", Vector3(0, 0.6, 0.1), -10.0, 1.3)
		if await pause(2.4):
			_streams[1].material_override = null
			say("It runs brown, then clear.")
