extends Prop
## A bucket under a drip. There is no telling where the drip comes from.

const NEAR := 7.0
const FALL := 2.6
const SURFACE := 0.27

var _drop: MeshInstance3D
var _ring: MeshInstance3D


func _ready() -> void:
	cylinder(0.132, 0.004, Vector3(0, SURFACE, 0), "#1d2c30 r0.03 m0.2")
	_drop = part(Shapes.sphere(Vector3(0.008, 0.018, 0.008), Blocks.material("#cfe6ee r0.05 g0.3"), 6), Vector3.ZERO)
	_drop.hide()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.046
	hoop.outer_radius = 0.05
	hoop.rings = 20
	hoop.ring_segments = 4
	hoop.material = Blocks.material("#9fb8be r0.05 a0.35")
	_ring = part(hoop, Vector3(0, SURFACE + 0.002, 0))
	_ring.scale = Vector3(1, 0.1, 1)
	_ring.hide()
	handle("Look in the bucket", Vector3(0.38, 0.5, 0.38), Vector3(0, 0.25, 0), func(_player: Player) -> void:
		Captions.say(self, "Rainwater. It has not rained, and there is a roof."))
	var clock := Timer.new()
	clock.wait_time = 4.3
	clock.autostart = true
	clock.timeout.connect(_drip)
	add_child(clock)


func _drip() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > NEAR:
		return
	_drop.position = Vector3(0, SURFACE + FALL, 0)
	_drop.show()
	var fall := create_tween()
	fall.tween_property(_drop, "position:y", SURFACE, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		_drop.hide()
		_ring.show()
		sound("greenhouse_words_plink", Vector3(0, SURFACE, 0), -10.0, randf_range(0.9, 1.15)))
	fall.tween_method(func(wide: float) -> void: _ring.scale = Vector3(wide, 0.1, wide), 0.3, 2.4, 0.8)
	fall.tween_callback(_ring.hide)
