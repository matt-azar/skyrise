class_name ShopPlush
extends Held
## A soft toy to carry about and squeeze.

const KINDS: Dictionary[String, String] = {"octopus": "Plush octopus", "angler": "Plush anglerfish", "ray": "Plush ray", "whale": "Plush whale"}

const SIZE := 1.35 # They are drawn small and made big.

var _toy: MeshInstance3D


func _init(kind := "octopus") -> void:
	super(StringName("plush:" + kind), KINDS[kind], Vector3(0.3, 0.22, 0.28))
	data = {"price": 12}
	pose = Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.2, -0.34, -0.55))
	verb = "Squeeze"
	on_use = _squeeze
	_toy = MeshInstance3D.new()
	_toy.mesh = shape(kind)
	_toy.scale = Vector3.ONE * SIZE
	add_child(_toy)


func _squeeze(player: Player) -> void:
	Sounds.play(player.camera, "aquarium_squeak", Vector3(0.1, -0.2, -0.4), -8.0, {&"plush:octopus": 1.0, &"plush:angler": 0.78, &"plush:ray": 1.15, &"plush:whale": 0.5}[id])
	var squash := create_tween()
	squash.tween_property(_toy, "scale", Vector3(1.18, 0.62, 1.12) * SIZE, 0.09)
	squash.tween_property(_toy, "scale", Vector3.ONE * SIZE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## The toys are sewn by tools/assets/soft_toys.py.
static func shape(kind: String) -> Mesh:
	return Sculpted.mesh("aquarium_toys", kind)
