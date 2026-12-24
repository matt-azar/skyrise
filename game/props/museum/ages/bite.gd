extends Prop
## A mounted skull whose jaw shuts when somebody pulls the lever.

const OPEN := deg_to_rad(-22.0)

var _jaw: Node3D
var _lever: Node3D
var _busy := false


func _ready() -> void:
	_jaw = pivot(Vector3(-0.27, 1.235, 0))
	var model := (load("res://art/models/museum_neo_jaw/museum_neo_jaw.gltf") as PackedScene).instantiate() as Node3D
	model.position = Vector3(0.24, -0.13, 0)
	model.scale = Vector3.ONE * 1.3
	_jaw.add_child(model)
	tube([Vector3(0, -0.02, -0.17), Vector3(0, -0.02, 0.17)], 0.006, "museum_brass", _jaw)
	Blocks.light_from_probes(_jaw)
	_jaw.rotation.z = OPEN
	_lever = pivot(Vector3(0.36, 0.98, 0.2))
	cylinder(0.011, 0.26, Vector3(0, 0.13, 0), "museum_brass", _lever)
	ball(0.028, Vector3(0, 0.27, 0), "#5c1f1f r0.3", _lever)
	handle("Pull the lever", Vector3(0.18, 0.4, 0.26), Vector3(0.36, 1.12, 0.22), func(_player: Player) -> void: bite())


func bite() -> void:
	if _busy:
		return
	_busy = true
	fact("museum/bite")
	sound("museum_ages_lever", _lever.position, -6.0)
	var tween := create_tween()
	tween.tween_property(_lever, "rotation:x", 0.8, 0.15)
	tween.tween_property(_jaw, "rotation:z", 0.0, 0.07).set_ease(Tween.EASE_IN)
	tween.tween_callback(sound.bind("museum_ages_snap", Vector3(0, 1.2, 0), 0.0, 1.0))
	tween.tween_interval(0.7)
	tween.tween_callback(func() -> void: sound("museum_ages_ratchet", Vector3(0, 1.1, 0), -8.0))
	tween.tween_property(_jaw, "rotation:z", OPEN, 1.5)
	tween.parallel().tween_property(_lever, "rotation:x", 0.0, 1.5)
	tween.tween_callback(func() -> void: _busy = false)
