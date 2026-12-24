extends Prop
## One of the six boxes on the round. The key inside is on a chain, and stamps
## its number on the disc in the watchman's clock.

@export var number := 1

var turned := 0

var _key: Node3D


func _ready() -> void:
	words(str(number), 0.042, Vector3(0, 0.22, 0.054), Color("7a2a22"), "sign")
	_key = pivot(Vector3(0, 0.109, 0.06))
	cylinder(0.005, 0.034, Vector3(0, 0, 0.016), "brass", _key).rotation.x = PI / 2.0
	var bow := TorusMesh.new()
	bow.inner_radius = 0.009
	bow.outer_radius = 0.016
	bow.rings = 16
	bow.ring_segments = 8
	bow.material = Blocks.material("brass")
	part(bow, Vector3(0, 0, 0.046), _key).rotation.z = PI / 2.0
	tube([Vector3(0.0, 0.1, 0.105), Vector3(0.02, 0.04, 0.095), Vector3(0.045, 0.03, 0.07), Vector3(0.055, 0.06, 0.052)], 0.0022, "#8d968f r0.35 m0.8")
	handle("Turn watch key %d" % number, Vector3(0.2, 0.32, 0.14), Vector3(0, 0.13, 0.05), _turn).name = "Key"


func _turn(player: Player) -> void:
	var board := SecurityWatchBoard.of(self)
	if board == null or not board.stamp(number, player):
		sound("click", _key.position, -8.0)
		Captions.say(self, "This key stamps the watch clock. The clock is in the watch room, on level 48.")
		return
	turned += 1
	sound("security_watch_key", _key.position, -2.0)
	var turn := create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_property(_key, "rotation:z", -PI, 0.45)
	turn.tween_property(_key, "rotation:z", 0.0, 0.4).set_delay(0.15)
