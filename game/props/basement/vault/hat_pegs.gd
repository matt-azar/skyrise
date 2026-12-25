extends Prop
## Brass pegs with numbers, for the staff's hats. One hat was never collected.

const FIRST := 31
const HAT := 34
const MODEL := "res://art/models/basement_fedora_gray/basement_fedora_gray.gltf"

var _hat: Node3D


func _ready() -> void:
	for i: int in 8:
		var x := -1.05 + i * 0.3
		tube([Vector3(x, 0, 0.02), Vector3(x, 0, 0.1), Vector3(x, 0.05, 0.12)], 0.009, "hotel_brass")
		cylinder(0.03, 0.006, Vector3(x, 0.1, 0.026), "hotel_brass").rotation.x = PI / 2.0
	box(Vector3(2.5, 0.26, 0.024), Vector3(0, 0.04, 0.012), "hotel_walnut")
	BarMesh.merge(self)
	for i: int in 8:
		words(str(FIRST + i), 0.036, Vector3(-1.05 + i * 0.3, 0.1, 0.031), Color("2a1a10"), "serif_bold")
	_hat = pivot(Vector3(-1.05 + (HAT - FIRST) * 0.3, 0.02, 0.13))
	_hat.rotation.x = 1.15
	_hat.add_child((load(MODEL) as PackedScene).instantiate())
	handle("Look in the hat", Vector3(0.32, 0.34, 0.22), _hat.position + Vector3(0, -0.02, 0.04), func(_player: Player) -> void:
		sound("rustle", _hat.position, -12.0)
		Captions.say(self, "The band is stamped E. AMES. The hat hangs on peg 34.")
		var tween := create_tween()
		tween.tween_property(_hat, "rotation:x", 0.6, 0.3).set_trans(Tween.TRANS_SINE)
		tween.tween_interval(1.6)
		tween.tween_property(_hat, "rotation:x", 1.15, 0.4).set_trans(Tween.TRANS_SINE))
	Blocks.light_from_probes(self)
