extends Prop
## A warning light that turns while the test alarm sounds. The dome is lit by paint,
## not by a lamp.

var is_on := false

var _spin: Node3D
var _dome: MeshInstance3D


func _ready() -> void:
	_dome = part(Shapes.lathe(PackedVector2Array([Vector2(0.062, 0), Vector2(0.062, 0.07), Vector2(0.045, 0.105), Vector2(0, 0.118)]), Blocks.material("#8a6a14 r0.25"), 18), Vector3(0, 0.03, 0))
	_spin = pivot(Vector3(0, 0.085, 0))
	for side: float in [-1.0, 1.0]:
		var face := box(Vector3(0.075, 0.07, 0.004), Vector3(0, 0, side * 0.0605), "#fff2b0 r0.4 g4", _spin)
		face.visibility_range_end = 0.0
	_spin.hide()
	set_process(false)
	FloorManager.when_complete(func() -> void:
		var lab := SecretLab.of(self)
		if lab != null:
			lab.news.connect(func(what: StringName, about: Dictionary) -> void:
				if what == &"alarm":
					switch_to(bool(about.get("on", false)))))


func switch_to(now: bool) -> void:
	is_on = now
	_spin.visible = now
	_dome.set_surface_override_material(0, Blocks.material("#e0b01c r0.25 g1.1") if now else null)
	set_process(now)


func _process(delta: float) -> void:
	_spin.rotation.y += delta * 7.0
