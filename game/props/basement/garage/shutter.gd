extends Prop
## The roller shutter at the top of the street ramp, facing +Z. It lifts as far as a
## hand and no farther. A cold light lies under it, whatever the hour.

const WIDE := 7.3
const HIGH := 3.3
const REST := 0.05
const MOST := 0.2

var _curtain: Node3D
var _lifting: Tween
var _light: OmniLight3D
var _tries := 0


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.16, HIGH + 0.1, 0.2), Vector3(side * (WIDE / 2.0 + 0.06), HIGH / 2.0, 0), "steel")
	box(Vector3(WIDE + 0.3, 0.5, 0.55), Vector3(0, HIGH + 0.2, 0), "#5b5f5c r0.6 m0.4")
	_curtain = pivot(Vector3(0, REST, 0))
	var slats := MultiMesh.new()
	slats.transform_format = MultiMesh.TRANSFORM_3D
	slats.mesh = Blocks.rounded_mesh(Vector3(WIDE, 0.098, 0.03), 0.012, "#7d817c r0.45 m0.6")
	slats.instance_count = 34
	for i: int in 34:
		slats.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, 0.05 + i * 0.098, 0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = slats
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_curtain.add_child(node)
	box(Vector3(WIDE, 0.08, 0.06), Vector3(0, 0.02, 0), "#c79a28 r0.6", _curtain)
	box(Vector3(0.3, 0.03, 0.06), Vector3(0, 0.12, 0.04), "chrome", _curtain)
	Blocks.add_shape(self, "Curtain", Vector3(WIDE, HIGH, 0.16), Vector3(0, HIGH / 2.0 + 0.02, 0))
	# What is behind it.
	box(Vector3(WIDE, 0.32, 0.01), Vector3(0, 0.14, -0.35), "#c4dcff r0.5 g2.2")
	_light = lamp(Vector3(0, 0.12, 0.5), Color("b9d4ff"), 1.1, 4.5)
	_light.omni_attenuation = 1.2
	handle("Lift the shutter", Vector3(2.4, 0.9, 0.2), Vector3(0, 0.45, 0.12), _on_used)
	Blocks.light_from_probes(_curtain)


func _on_used(_player: Player) -> void:
	if _lifting != null and _lifting.is_running():
		return
	_tries += 1
	sound("garage_shutter", Vector3(0, 0.5, 0), 0.0, randf_range(0.94, 1.05))
	_lifting = create_tween()
	_lifting.tween_property(_curtain, "position:y", MOST, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_lifting.parallel().tween_property(_light, "light_energy", 2.6, 0.7)
	_lifting.tween_interval(0.9)
	_lifting.tween_property(_curtain, "position:y", REST, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_lifting.parallel().tween_property(_light, "light_energy", 1.1, 0.22)
	_lifting.tween_callback(sound.bind("garage_thud", Vector3(0, 0.1, 0), -4.0))
	var said: Array[String] = [
		"Cold air. Morning, by the look of it.",
		"No traffic. No feet. Just the light.",
		"It gives as much as before, and no more.",
		"Somebody on the other side lets go first.",
	]
	Captions.say(self, said[mini(_tries, said.size()) - 1])
