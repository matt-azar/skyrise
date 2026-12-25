extends Prop
## A waving cat by the noodle register. It waves while someone is near.

const Pieces := preload("res://game/props/mall/pieces.gd")

var _arm: Node3D
var _clock := 0.0
var _wave := 0.0


func _ready() -> void:
	part(Pieces.of("mall_lucky_cat", "Cat"), Vector3.ZERO)
	_arm = pivot(Vector3(0.055, 0.11, 0))
	part(Pieces.of("mall_lucky_cat", "Arm"), Vector3.ZERO, _arm)
	handle("Pat the cat", Vector3(0.18, 0.26, 0.18), Vector3(0, 0.12, 0), func(_player: Player) -> void:
		_wave = 6.0
		sound("click", Vector3(0, 0.2, 0), -14.0, 1.6))


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.distance_to(global_position) < 3.0:
		_wave = maxf(_wave, 0.5)
	_wave = maxf(_wave - delta, 0.0)
	if _wave > 0.0:
		_clock += delta
	_arm.rotation.x = 0.35 + sin(_clock * 3.4) * 0.55
