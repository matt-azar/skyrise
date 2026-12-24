class_name HauntedRedThread
extends HauntedSleep
## A red thread along the sewing room's floor, from the machine to the
## embroidery. Pull it at this end and a stitch is made at the other.

## x, y and z of each point in turn, from the prop's origin.
@export var path: PackedFloat32Array = []
@export var pull_at := Vector3.ZERO

const LINES: Array[String] = ["The thread runs across the floor. At the far end, a needle moves.", "Something at the other end pulls back. Once, politely.", "It has been cut to length. Yours, it says on the reel."]

var _pulls := 0
var _slack: Node3D


func _ready() -> void:
	var line: Array[Vector3] = []
	for i: int in range(0, path.size() - 2, 3):
		line.append(Vector3(path[i], path[i + 1], path[i + 2]))
	tube(line, 0.0022, "#a02028 r0.85")
	_slack = pivot(pull_at)
	for i: int in 3:
		tube(HauntedSleepChest._ring(0.05 + 0.02 * i, Vector3(0.01 * i, 0.004 + 0.002 * i, 0.012 * i), true), 0.0022, "#a02028 r0.85", _slack)
	fuse(_slack)
	handle("Pull the red thread", Vector3(0.36, 0.14, 0.36), pull_at + Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound(A + "thread", pull_at, -8.0)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_slack, "scale", Vector3(1.2, 1, 1.2), 0.4)
		if _pulls > 0:
			tween.tween_interval(0.7)
			tween.tween_property(_slack, "scale", Vector3(0.7, 1, 0.7), 0.15)
		tween.tween_property(_slack, "scale", Vector3.ONE, 0.6)
		get_tree().call_group(HauntedSampler.GROUP, &"stitch", 0.05)
		say_next(LINES, _pulls)
		_pulls += 1)
