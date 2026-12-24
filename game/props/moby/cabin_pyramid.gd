class_name MobyCabinPyramid
extends Node3D
## What Stubb dreams: a pyramid at the foot of his bunk, and an ivory leg that
## has come off its owner and goes on kicking.

signal kicked

const EVERY := 1.9

var _leg: Node3D
var _time := 0.0


func _ready() -> void:
	var stone := MeshInstance3D.new()
	stone.mesh = HotelParts.shared("moby_dream_pyramid", func() -> Array:
		var parts: Array = []
		for i: int in 11:
			parts.append(HotelParts.box(0.62 - i * 0.054, 0.046, 0.62 - i * 0.054, 0, i * 0.045, 0, "#a08a5c r0.95 g0.12"))
		parts.append(HotelParts.box(0.03, 0.03, 0.03, 0, 0.495, 0, "#a08a5c r0.95 g0.12"))
		return parts)
	add_child(stone)
	_leg = Node3D.new()
	_leg.position = Vector3(0.0, 0.78, 0.38)
	add_child(_leg)
	var bone := MeshInstance3D.new()
	bone.mesh = HotelParts.shared("moby_ivory_leg", MobyCabinLegs.build)
	bone.position.y = -0.62
	_leg.add_child(bone)
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


func _process(delta: float) -> void:
	var before := fmod(_time, EVERY)
	_time += delta
	var now := fmod(_time, EVERY)
	# Drawn slowly back, and let go.
	_leg.rotation.x = 0.75 * smoothstep(0.0, 1.2, now) * (1.0 - smoothstep(1.2, 1.34, now)) - 0.12 * smoothstep(1.2, 1.36, now) * (1.0 - smoothstep(1.36, 1.7, now))
	_leg.position.y = 0.78 + 0.03 * sin(_time * 1.3)
	if before < 1.32 and now >= 1.32:
		kicked.emit()
