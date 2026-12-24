extends Prop
## Copper pans on a rail, hung by size. Each rings its own note, and together they are a scale.

const PITCHES: Array[float] = [0.75, 0.84, 0.94, 1.12, 1.26, 1.5]

var _played := PackedInt32Array()


func _ready() -> void:
	const COPPER := "#b8663c r0.28 m0.85"
	for i: int in PITCHES.size():
		var hung := pivot(Vector3(-0.56 + 0.225 * i, 1.94, 0.06))
		var wide := 0.115 - 0.011 * i
		tube([Vector3(0, 0.02, 0), Vector3(0.0, -0.02, 0.012), Vector3(0, -0.2, 0.014)], 0.007, "#b8924a r0.3 m0.85", hung)
		var pan := lathe([Vector2(0, 0), Vector2(wide * 0.94, 0), Vector2(wide, 0.008), Vector2(wide, 0.07), Vector2(wide * 1.05, 0.074), Vector2(wide * 0.95, 0.07), Vector2(wide * 0.94, 0.012), Vector2(0, 0.01)], Vector3(0, -0.2 - wide, 0.07), COPPER, hung)
		pan.rotation.x = -PI / 2.0
		handle("Tap the pan", Vector3(wide * 1.9, wide * 2.0 + 0.1, 0.12), Vector3(0, -0.2 - wide, 0.05), func(_player: Player) -> void: _ring(i, hung), hung)
	Blocks.light_from_probes(self)


func _ring(i: int, hung: Node3D) -> void:
	sound("hotel_pan", hung.position, -8.0, PITCHES[i])
	var swing := create_tween()
	for turn: float in [0.12, -0.09, 0.05, 0.0]:
		swing.tween_property(hung, "rotation:z", turn, 0.22).set_trans(Tween.TRANS_SINE)
	_played.append(i)
	if _played.size() >= 6 and _played.slice(-6) == PackedInt32Array([0, 1, 2, 3, 4, 5]):
		Captions.say(self, "Somewhere in the kitchen, a pan answers.")
		_played.clear()
		await get_tree().create_timer(1.6, false).timeout
		sound("hotel_pan", Vector3(0, 1.5, -2.5), -16.0, 1.5)
