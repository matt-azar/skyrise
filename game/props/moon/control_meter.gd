class_name MoonControlMeter
extends Node3D
## A round dial with a needle, from 0 to 1. It faces +Z.

const SWING := 0.95

var _needle: Node3D


static func add(to: Prop, panel: Node3D, label: String, at: Vector3, radius := 0.055) -> MoonControlMeter:
	var made := MoonControlMeter.new()
	made.position = at
	panel.add_child(made)
	to.cylinder(radius * 1.14, 0.014, Vector3(0, 0, 0.004), "#2a2d2e r0.7", made).rotation.x = PI / 2.0
	to.cylinder(radius, 0.004, Vector3(0, 0, 0.011), "#f4efdc r0.6 g0.12", made).rotation.x = PI / 2.0
	for i: int in 9:
		var tick := to.pivot(Vector3(0, -radius * 0.35, 0.0135), made)
		tick.rotation.z = lerpf(SWING, -SWING, i / 8.0)
		to.box(Vector3(0.0022, radius * (0.24 if i % 4 == 0 else 0.13), 0.001), Vector3(0, radius * 1.1, 0), "#c22a1a r0.5" if i > 6 else "#2a2d2e r0.7", tick)
	made._needle = to.pivot(Vector3(0, -radius * 0.35, 0.0155), made)
	to.box(Vector3(0.0026, radius * 1.12, 0.001), Vector3(0, radius * 0.56, 0), "#101112 r0.5", made._needle)
	to.cylinder(radius * 0.12, 0.006, Vector3.ZERO, "#101112 r0.5", made._needle).rotation.x = PI / 2.0
	to.words(label, radius * 0.27, Vector3(0, -radius * 0.68, 0.014), Color("2a2d2e"), "sign", made)
	made.point(0.0)
	return made


func point(to: float) -> void:
	_needle.rotation.z = lerpf(SWING, -SWING, clampf(to, -0.03, 1.03))
