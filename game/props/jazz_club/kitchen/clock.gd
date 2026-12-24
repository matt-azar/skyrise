class_name LullKitchenClock
extends Prop
## The kitchen clock, at 1:47. Its red hand tries, and falls back.

var _hand: Node3D
var _tries := 0


func _ready() -> void:
	var face := pivot(Vector3.ZERO)
	face.rotation.x = PI / 2.0
	part(PenthouseLarder.cached("lull_clock", func() -> Mesh:
		var parts: Array = [[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.19, 0), Vector2(0.2, 0.012), Vector2(0.2, 0.04), Vector2(0.185, 0.056), Vector2(0.172, 0.05), Vector2(0.17, 0.044)], "#1f2a52 r0.25", 40), Vector3.ZERO], [PenthouseLarder.disc(0.174, 0.004, "#f4ecd8 r0.4"), Vector3(0, 0.044, 0)], [PenthouseLarder.disc(0.012, 0.016, "#b8924e r0.32 m0.9"), Vector3(0, 0.054, 0)]]
		for i: int in 12:
			var turn := Basis(Vector3.UP, -TAU * i / 12.0)
			parts.append([Blocks.box_mesh(Vector3(0.02, 0.003, 0.034) if i % 3 == 0 else Vector3(0.009, 0.003, 0.022), "#22222a r0.6"), Transform3D(turn, turn * Vector3(0, 0.047, -0.147))])
		for hand: Array in [[47.0 / 60.0, 0.135, 0.008, 0.051], [1.783 / 12.0, 0.088, 0.013, 0.054]]:
			var turn := Basis(Vector3.UP, -TAU * float(hand[0]))
			parts.append([Blocks.box_mesh(Vector3(hand[2], 0.002, hand[1]), "#22222a r0.5"), Transform3D(turn, turn * Vector3(0, hand[3], -float(hand[1]) / 2.0 + 0.012))])
		return PenthouseLarder.gather(parts)), Vector3.ZERO, face)
	_hand = pivot(Vector3(0, 0.058, 0), face)
	box(Vector3(0.004, 0.0015, 0.17), Vector3(0, 0, -0.055), "#d9694f r0.5", _hand)
	_hand.rotation.y = -TAU * 0.62
	handle("Look at the clock", Vector3(0.4, 0.4, 0.08), Vector3(0, 0, 0.04), func(_player: Player) -> void:
		Captions.say(self, ["One forty-seven.", "Still one forty-seven. The red hand is doing its best.", "Time enough for breakfast."][_tries % 3])
		_tries += 1)
	Blocks.light_from_probes(self)
	var beat := Timer.new()
	beat.wait_time = 1.0
	beat.autostart = true
	beat.timeout.connect(func() -> void:
		if not HotelFood.is_near(self, 8.0):
			return
		var twitch := create_tween()
		twitch.tween_property(_hand, "rotation:y", -TAU * 0.62 - 0.07, 0.05)
		twitch.tween_property(_hand, "rotation:y", -TAU * 0.62, 0.12))
	add_child(beat)
