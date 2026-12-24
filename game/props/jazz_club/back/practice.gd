extends LullBackProp
## A practice pad on a stand, with a pair of sticks. Play a bar on it, and something past the
## wall plays the next one.

var _busy := false


func _ready() -> void:
	handle("Play the practice pad", Vector3(0.36, 0.2, 0.36), Vector3(0, 0.74, 0), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		for beat: float in [0.0, 0.32, 0.16, 0.36, 0.36]:
			await after(maxf(beat, 0.01))
			sound("jazz_back_pad_%d" % (randi() % 3), Vector3(0, 0.75, 0), 0.0, randf_range(0.97, 1.04))
		await after(0.75)
		for beat: float in [0.0, 0.36]:
			await after(maxf(beat, 0.01))
			sound("jazz_back_pad_rim", Vector3(-6, 1, 0), 4.0)
		_busy = false)
