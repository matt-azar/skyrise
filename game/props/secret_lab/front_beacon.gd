extends Prop
## A warning light that turns while the test alarm sounds. The dome is lit by paint,
## not by a lamp.

var is_on := false

var _tests := 0 # An alarm in the middle of a test keeps the light on.

var _spin: Node3D
var _dome: MeshInstance3D


func _ready() -> void:
	add_to_group(&"lab_front_beacons")
	var glass := PackedVector2Array() # Pressed in rings, as a lens is.
	for i: int in 9:
		glass.append(Vector2(0.062 - 0.003 * (i % 2), i * 0.0085))
	glass.append_array([Vector2(0.057, 0.082), Vector2(0.047, 0.1), Vector2(0.027, 0.113), Vector2(0, 0.118)])
	_dome = part(Shapes.lathe(glass, Blocks.material("#8a6a14 r0.25"), 18), Vector3(0, 0.03, 0))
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
					_tests += 1
					switch_to(bool(about.get("on", false)))))


func switch_to(now: bool) -> void:
	is_on = now
	_spin.visible = now
	_dome.set_surface_override_material(0, Blocks.material("#e0b01c r0.25 g1.1") if now else null)
	set_process(now)


## Lights it for some seconds, unless the alarm has it.
func test(seconds: float) -> void:
	if is_on:
		return
	switch_to(true)
	_tests += 1
	var mine := _tests
	await get_tree().create_timer(seconds, false).timeout
	if mine == _tests:
		switch_to(false)


func _process(delta: float) -> void:
	_spin.rotation.y += delta * 7.0
