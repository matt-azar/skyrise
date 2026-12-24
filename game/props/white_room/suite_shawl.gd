extends WhiteRoomProp
## A shawl over the oval back of an armchair. It stands where the chair stands.


func _ready() -> void:
	middle = Vector3(0, 0.9, -0.4)
	var cloth := func(across: float, along: float) -> Vector3:
		var x := (across - 0.5) * 0.62
		var top := 0.74 + 0.295 * sqrt(maxf(0.0, 1.0 - pow(x / 0.335, 2.0)))
		var down := absf(along - 0.42) * 0.86
		var front := along < 0.42
		var fold := 0.012 * sin(across * 26.0) * smoothstep(0.02, 0.3, down)
		var over := 0.05 * smoothstep(0.0, 0.05, down)
		var y := top - maxf(0.0, down - 0.03)
		var lean := -0.285 - (y - 0.46) * 0.249
		return Vector3(x * (1.0 + down * 0.12), y + 0.012 * (1.0 - smoothstep(0.0, 0.05, down)), lean + (over + fold if front else -over * 0.7 + fold))
	part(WhiteRoomMeshes.sheet(26, 24, "#a9a79a r0.95", cloth), Vector3.ZERO)
	handle("Feel the shawl", Vector3(0.62, 0.4, 0.16), Vector3(0, 0.86, -0.36), func(_player: Player) -> void:
		sound("museum_cloth", middle, -16.0)
		Captions.say(self, "Real wool. It is the only thing here that scratches."))
	live()
