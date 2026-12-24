class_name LullOfficeClock
extends Prop
## A schoolroom clock. It is 1:47.


func _ready() -> void:
	var face := pivot(Vector3(0, 0, 0.034))
	for i: int in 12:
		var angle := TAU * i / 12.0
		var way := Vector3(sin(angle), cos(angle), 0)
		words(str(12 if i == 0 else i), 0.03, way * 0.107, Color("1c1a18"), "serif_bold", face)
		var tick := box(Vector3(0.004, 0.01, 0.0006), way * 0.133, "#1c1a18 r0.7", face)
		tick.rotation.z = -angle
	for hand: Array in [[0.075, 0.007, TAU * (1.0 + 47.0 / 60.0) / 12.0], [0.115, 0.0045, TAU * 47.0 / 60.0]]:
		var arm := pivot(Vector3(0, 0, 0.004), face)
		arm.rotation.z = -float(hand[2])
		box(Vector3(hand[1], float(hand[0]) + 0.02, 0.0015), Vector3(0, float(hand[0]) / 2.0 - 0.01, 0), "#141210 r0.4", arm)
	cylinder(0.008, 0.006, Vector3(0, 0, 0.005), "#b8924e r0.32 m0.9", face).rotation.x = PI / 2.0
	words("LEDBETTER", 0.009, Vector3(0, 0.05, 0.0005), Color("4a4640"), "serif", face)
	handle("Look at the clock", Vector3(0.36, 0.36, 0.1), Vector3(0, 0, 0.03), func(_by: Player) -> void: Captions.say(self, "One forty-seven. It is ticking. It just isn't going anywhere."))
