extends Prop
## Chairs, put away by someone who understood that they stack.

## Where each chair is, and how it is turned, in degrees.
const STACK: Array[Array] = [
	[Vector3(0, 0, 0), Vector3(0, 12, 0)],
	[Vector3(0.05, 1.86, -0.05), Vector3(180, 40, 0)],
	[Vector3(-0.42, 0.88, 0.1), Vector3(0, 20, 78)],
	[Vector3(0.62, 0.62, 0.16), Vector3(90, 100, 0)],
	[Vector3(0.1, 1.86, 0.0), Vector3(0, -28, 0)],
	[Vector3(-0.35, 2.3, 0.12), Vector3(38, 200, 60)],
	[Vector3(0.5, 2.42, -0.1), Vector3(-40, 70, -52)],
	[Vector3(0.08, 3.62, -0.02), Vector3(180, 95, 0)],
]
const SEAT := 0.46


func _ready() -> void:
	var root := Node3D.new()
	add_child(root)
	var frame := "#e6e8e0 r0.45"
	rounded(Vector3(0.48, 0.07, 0.46), 0.03, Vector3(0, SEAT - 0.02, 0), "#6f8f78 r0.8", root)
	rounded(Vector3(0.5, 0.05, 0.48), 0.012, Vector3(0, SEAT - 0.07, 0), frame, root)
	rounded(Vector3(0.42, 0.42, 0.04), 0.018, Vector3(0, 0.78, -0.21), "#6f8f78 r0.8", root)
	tube([Vector3(-0.22, 0.42, -0.21), Vector3(-0.23, 0.95, -0.24), Vector3(-0.14, 1.05, -0.25), Vector3(0, 1.08, -0.25), Vector3(0.14, 1.05, -0.25), Vector3(0.23, 0.95, -0.24), Vector3(0.22, 0.42, -0.21)], 0.02, frame, root)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.19, 0.19]:
			tube([Vector3(x, 0.4, z), Vector3(x * 1.06, 0.2, z * 1.06), Vector3(x * 1.12, 0.0, z * 1.14)], 0.018, frame, root)
	var chair := WhiteRoomKit.join(root)
	for place: Array in STACK:
		var turn: Vector3 = place[1]
		var one := part(chair, place[0])
		one.rotation_degrees = turn
	handle("Straighten it", Vector3(1.0, 1.2, 0.9), Vector3(0, 1.7, 0), func(_player: Player) -> void:
		sound("creak", Vector3(0, 2, 0), -6.0, 0.7)
		var sway := create_tween().set_trans(Tween.TRANS_SINE)
		for k: int in 5:
			sway.tween_property(self, "rotation:z", 0.03 * pow(-0.7, k), 0.3)
		sway.tween_property(self, "rotation:z", 0.0, 0.2)
		Captions.say(self, "It sways, thinks about it, and stays. Not one chair is right side up on purpose.", 4.5)).name = "Straighten"
