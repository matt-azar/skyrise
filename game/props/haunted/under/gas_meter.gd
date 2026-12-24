class_name HauntedGasMeter
extends Prop
## A penny gas meter. A penny makes every flame in the cellar jump for a minute.
## The pennies are kept beside it, and always come back.

const SECONDS := 60.0

var pennies := 0

var _left := 0.0
var _hands: Array[Node3D] = []
var _door: Interactable
var _run := 0.0


func _ready() -> void:
	for i: int in 3:
		var dial := pivot(Vector3((i - 1) * 0.1, 0.2, 0.128))
		cylinder(0.042, 0.004, Vector3.ZERO, "#efe6cc r0.4", dial).rotation.x = PI / 2.0
		var hand := pivot(Vector3(0, 0, 0.004), dial)
		box(Vector3(0.005, 0.034, 0.002), Vector3(0, 0.014, 0), "#1a1512 r0.6", hand)
		_hands.append(hand)
	words("CUBIC FEET", 0.02, Vector3(0, 0.135, 0.128), Color("d8c89a"), "serif_bold")
	words("PENNY IN THE SLOT\nNO CREDIT TO THE DEPARTED", 0.022, Vector3(0, -0.02, 0.128), Color("d8c89a"), "serif_bold")
	for i: int in 5:
		cylinder(0.014, 0.0025, Vector3(-0.08 + i * 0.03, -0.195 + (i % 2) * 0.003, 0.1), "#7a4426 r0.35 m1")
	_door = handle("Put in a penny", Vector3(0.36, 0.6, 0.2), Vector3(0, 0.05, 0.12), _on_used)
	set_process(false)


func _on_used(_player: Player) -> void:
	pennies += 1
	_left = SECONDS
	sound("haunted_under_coin", Vector3(0, 0, 0.1), -5.0)
	set_process(true)
	await get_tree().create_timer(0.6).timeout
	sound("haunted_gas_on", Vector3(0, 0, 0.1), -6.0, 0.8)
	_scale_flames(1.7)
	if pennies == 1:
		Captions.say(self, "Every flame in the cellar stands up straight.")


func _process(delta: float) -> void:
	_left -= delta
	_run += delta
	for i: int in 3:
		_hands[i].rotation.z = -_run * [3.0, 0.6, 0.12][i]
	if _left <= 0.0:
		set_process(false)
		_scale_flames(1.0)


func _scale_flames(size: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(HauntedHouse.FLAMES):
		var flame := node as HauntedFlame
		if flame.get_parent() is HauntedBracket and absf(flame.global_position.y - global_position.y) < 2.0:
			flame.create_tween().tween_property(flame, ^"scale", Vector3.ONE * size, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
