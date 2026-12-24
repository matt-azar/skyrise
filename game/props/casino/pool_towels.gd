extends Prop
## Towels, folded in fours. The stack never gets shorter.


func _ready() -> void:
	words("TOWELS", 0.075, Vector3(0, 1.22, 0.02), Color("ecdcb6"), "round")
	words("one each   as many times as you like", 0.022, Vector3(0, 1.12, 0.02), Color("ecdcb6"), "sign_light")
	for i: int in 2:
		rounded(Vector3(0.36, 0.075, 0.32), 0.03, Vector3(-0.2 + i * 0.4, 0.965, 0.01), "#ecdcb6 r0.95" if i == 0 else "#c8452f r0.95")
	handle("Take a towel", Vector3(0.9, 1.0, 0.44), Vector3(0, 0.7, 0.03), _give)
	CasinoPoolWet.only_near(self, 14.0)


func _give(player: Player) -> void:
	var held := Held.new(&"casino_pool_towel", "Towel", Vector3(0.34, 0.08, 0.3))
	rounded(Vector3(0.34, 0.07, 0.3), 0.03, Vector3(0, 0.035, 0), "#ecdcb6 r0.95", held)
	box(Vector3(0.341, 0.071, 0.03), Vector3(0, 0.035, 0.08), "#2fa39b r0.95", held)
	held.verb = "Dry off"
	held.on_use = func(by: Player) -> void:
		var pool := CasinoPoolBasin.of(by)
		Sounds.play(by.camera, "gym_pool_towel", Vector3(0, -0.2, -0.3), -6.0)
		if pool != null and pool.water.swimmer != null:
			Captions.say(by, "This won't work until you get out.", 3.0)
		elif pool != null and pool.is_wet():
			pool.dry()
			Captions.say(by, "Dry, and it's warm from the shelf.", 3.0)
		else:
			Captions.say(by, "You were dry already. It's just nice.", 3.0)
	Hands.of(player).take(held)
	sound("gym_pool_towel", Vector3(0, 0.9, 0.2), -10.0)
