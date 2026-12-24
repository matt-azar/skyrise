extends Prop
## A waving cat by the noodle register. It waves at people, so it is usually still.

var _arm: Node3D
var _clock := 0.0
var _wave := 0.0


func _ready() -> void:
	var gold := "#e8b840 r0.25 m0.6"
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.07, 0.03), Vector2(0.055, 0.1), Vector2(0.03, 0.13), Vector2(0, 0.135)], Vector3.ZERO, gold)
	ball(0.055, Vector3(0, 0.165, 0), gold)
	for side: float in [-1.0, 1.0]:
		part(Shapes.prism(PackedVector2Array([Vector2(-0.018, 0), Vector2(0.018, 0), Vector2(side * 0.004, 0.035)]), 0.012, Blocks.material(gold)), Vector3(side * 0.032, 0.203, 0))
		ball(0.006, Vector3(side * 0.02, 0.172, 0.05), "#141414 r0.2")
		ball(0.02, Vector3(side * 0.035, 0.012, 0.055), gold)
	ball(0.006, Vector3(0, 0.158, 0.054), "#c04050 r0.4")
	cylinder(0.018, 0.006, Vector3(0, 0.105, 0.052), "#c02828 r0.4").rotation.x = PI / 2.0
	_arm = pivot(Vector3(0.055, 0.11, 0))
	tube([Vector3.ZERO, Vector3(0.012, 0.05, 0.01), Vector3(0.008, 0.095, 0.02)], 0.014, gold, _arm)
	handle("Pat the cat", Vector3(0.18, 0.26, 0.18), Vector3(0, 0.12, 0), func(_player: Player) -> void:
		_wave = 6.0
		sound("click", Vector3(0, 0.2, 0), -14.0, 1.6)
		Captions.say(self, ["Good fortune, probably.", "It waves back.", "Warm, as if someone just let go of it."].pick_random()))


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.distance_to(global_position) < 3.0:
		_wave = maxf(_wave, 0.5)
	_wave = maxf(_wave - delta, 0.0)
	if _wave > 0.0:
		_clock += delta
	_arm.rotation.x = 0.35 + sin(_clock * 3.4) * 0.55
