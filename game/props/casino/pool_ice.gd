extends Prop
## The ice machine: shaved ice in a paper cone, with one of three syrups.

const SYRUPS: Array[Array] = [["cherry", "#d0342c", "Cherry. Your tongue is red until further notice."], ["lime", "#58b04a", "Lime. It bites, but it means well."], ["blue", "#2f7fe0", "Blue. Nobody has ever said what flavor that is."]]

var _busy := false


func _ready() -> void:
	words("SNOW CONES", 0.09, Vector3(0, 0.77, 0.296), Color("ecdcb6"), "round")
	words("made of last winter", 0.03, Vector3(0, 0.69, 0.287), Color("7c1e26"), "script")
	for i: int in SYRUPS.size():
		var x := 0.04 + i * 0.135
		var pump := pivot(Vector3(x, 0.95, 0.12))
		lathe([Vector2(0.04, 0), Vector2(0.045, 0.02), Vector2(0.045, 0.17), Vector2(0.016, 0.22), Vector2(0, 0.22)] as Array[Vector2], Vector3.ZERO, "%s r0.1" % SYRUPS[i][1], pump)
		var top := pivot(Vector3(0, 0.22, 0), pump)
		tube([Vector3(0, 0, 0), Vector3(0, 0.07, 0), Vector3(0, 0.075, 0.07), Vector3(0, 0.055, 0.085)] as Array[Vector3], 0.008, "chrome", top)
		handle("Make a %s one" % SYRUPS[i][0], Vector3(0.12, 0.36, 0.16), Vector3(x, 1.12, 0.14), _make.bind(i, top))
	var stack := pivot(Vector3(-0.33, 0.95, 0.14))
	for i: int in 6: # Paper cones
		lathe([Vector2(0.004, 0), Vector2(0.036, 0.1), Vector2(0.034, 0.1)] as Array[Vector2], Vector3(0, i * 0.014, 0), "#f6f0e2 r0.8", stack)
	CasinoPoolWet.only_near(self, 11.0)


func _make(player: Player, i: int, top: Node3D) -> void:
	if _busy:
		return
	_busy = true
	sound("casino_pool_ice", Vector3(-0.2, 1.1, 0.1), -4.0)
	var tween := create_tween()
	tween.tween_interval(1.1)
	tween.tween_property(top, "position:y", 0.18, 0.15)
	tween.tween_property(top, "position:y", 0.22, 0.2)
	tween.tween_callback(func() -> void:
		_busy = false
		var held := Held.new(&"casino_pool_cone", "Snow cone", Vector3(0.08, 0.16, 0.08))
		lathe([Vector2(0.004, 0), Vector2(0.036, 0.1), Vector2(0.034, 0.1)] as Array[Vector2], Vector3.ZERO, "#f6f0e2 r0.8", held)
		var ice := ball(0.036, Vector3(0, 0.108, 0), "%s r0.5" % SYRUPS[i][1], held)
		held.verb = "Eat"
		held.data = {"bites": 3}
		held.on_use = func(by: Player) -> void:
			held.data.bites = int(held.data.bites) - 1
			ice.scale = Vector3.ONE * (0.45 + 0.18 * int(held.data.bites))
			Sounds.play(by.camera, "crunch", Vector3(0, -0.1, -0.3), -10.0, 1.2)
			if int(held.data.bites) == 2:
				Captions.say(by, SYRUPS[i][2], 3.5)
			elif int(held.data.bites) <= 0:
				Hands.of(by).discard()
		if is_instance_valid(player) and player.is_inside_tree() and player.global_position.distance_to(global_position) < 4.0:
			Hands.of(player).take(held)
		else:
			held.free())
