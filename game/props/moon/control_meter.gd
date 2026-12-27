class_name MoonControlMeter
extends Node3D
## A round dial with a needle, from 0 to 1. It faces +Z. Its label is one of
## MoonControlParts.DIALS.

const SWING := 0.95

var _needle: Node3D


static func add(to: Prop, panel: Node3D, label: String, at: Vector3, radius := 0.055) -> MoonControlMeter:
	var made := MoonControlMeter.new()
	made.position = at
	panel.add_child(made)
	MoonControlParts.add(to, "dial_" + label.to_lower(), Vector3.ZERO, made, radius / 0.05)
	made._needle = to.pivot(Vector3(0, -radius * 0.35, 0.007), made)
	MoonControlParts.add(to, "needle", Vector3.ZERO, made._needle, radius / 0.05)
	made.point(0.0)
	return made


func point(to: float) -> void:
	_needle.rotation.z = lerpf(SWING, -SWING, clampf(to, -0.03, 1.03))
