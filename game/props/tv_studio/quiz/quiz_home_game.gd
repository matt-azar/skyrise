extends Prop
## A stack of Top Floor home games, which everybody gets for taking part.


func _ready() -> void:
	for i: int in 4:
		var one := pivot(Vector3(0, i * 0.055, 0))
		one.rotation.y = [0.05, -0.08, 0.02, 0.14][i]
		_build(one)
	Blocks.light_from_probes(self)
	handle("Take a home game", Vector3(0.42, 0.26, 0.3), Vector3(0, 0.12, 0), func(player: Player) -> void:
		var game := Held.new(&"tv_home_game", "Home game", Vector3(0.36, 0.05, 0.25))
		_build(game)
		game.pose = Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0.1, -0.24, -0.5))
		game.verb = "Shake it"
		game.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, "ice_drop", Vector3(0, -0.2, -0.4), -12.0, 0.6)
			Captions.say(by, ["One player piece. The rules say that is all there should be.", "Ages 9 and up. Two to three players, or one.", "Something in the box is counting."].pick_random())
		Hands.of(player).take(game))


func _build(parent: Node3D) -> void:
	rounded(Vector3(0.36, 0.05, 0.25), 0.005, Vector3(0, 0.025, 0), "#14213d r0.35", parent)
	box(Vector3(0.361, 0.012, 0.251), Vector3(0, 0.018, 0), "#c9652a r0.6", parent)
	var title := words("TOP FLOOR", 0.055, Vector3(0, 0.0508, -0.03), Color("#ffb070"), "deco", parent)
	title.rotation.x = -PI / 2.0
	var line := words("THE HOME GAME", 0.022, Vector3(0, 0.0508, 0.05), QuizSet.CREAM, "sign", parent)
	line.rotation.x = -PI / 2.0
