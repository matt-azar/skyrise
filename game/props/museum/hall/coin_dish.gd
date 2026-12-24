extends Prop
## A dish of cents, so nobody has to go without.


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for i: int in 26:
		var angle := random.randf() * TAU
		var away := sqrt(random.randf()) * 0.055
		var cent := cylinder(0.0115, 0.002, Vector3(cos(angle) * away, 0.012 + i * 0.0007, sin(angle) * away), MuseumCoin.COPPER)
		cent.rotation = Vector3(random.randf_range(-0.25, 0.25), 0, random.randf_range(-0.25, 0.25))
	handle("Take a cent", Vector3(0.2, 0.1, 0.2), Vector3(0, 0.03, 0), func(player: Player) -> void:
		if Hands.has(self, "museum_coin"):
			Captions.say(self, "You already have a coin.")
			return
		sound("museum_coin_drop", Vector3.ZERO, -16.0, 1.3)
		Hands.of(player).take(MuseumCoin.cent()))
