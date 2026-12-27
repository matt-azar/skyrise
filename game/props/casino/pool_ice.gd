extends Prop
## The ice machine: shaved ice in a paper cone, with one of three syrups.

const FIXTURES := "res://art/models/casino_fixtures/casino_fixtures.glb"
const SYRUPS: Array[Array] = [["cherry", "Cherry."], ["lime", "Lime."], ["blue", "Blue raspberry."]]

var _busy := false


func _ready() -> void:
	words("SNOW CONES", 0.09, Vector3(0, 0.77, 0.296), Color("ecdcb6"), "round")
	for i: int in SYRUPS.size():
		var x := 0.04 + i * 0.135
		var pump := pivot(Vector3(x, 0.95, 0.12))
		MadeModel.add(pump, FIXTURES, "syrup_" + String(SYRUPS[i][0]))
		var top := pivot(Vector3(0, 0.22, 0), pump)
		MadeModel.add(top, FIXTURES, "pump")
		handle("Make a %s one" % SYRUPS[i][0], Vector3(0.12, 0.36, 0.16), Vector3(x, 1.12, 0.14), _make.bind(i, top))
	var stack := pivot(Vector3(-0.33, 0.95, 0.14))
	for i: int in 6: # Paper cones
		MadeModel.add(stack, FIXTURES, "cone", Vector3(0, i * 0.014, 0), Vector3(0, i * 109.0, 0))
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
		MadeModel.add(held, FIXTURES, "cone")
		var ice := MadeModel.add(held, FIXTURES, "ice_" + String(SYRUPS[i][0]), Vector3(0, 0.108, 0))
		held.verb = "Eat"
		held.data = {"bites": 3}
		held.on_use = func(by: Player) -> void:
			held.data.bites = int(held.data.bites) - 1
			ice.scale = Vector3.ONE * (0.45 + 0.18 * int(held.data.bites))
			Sounds.play(by.camera, "crunch", Vector3(0, -0.1, -0.3), -10.0, 1.2)
			if int(held.data.bites) == 2:
				Captions.say(by, SYRUPS[i][1], 3.5)
			elif int(held.data.bites) <= 0:
				Hands.of(by).discard()
		if is_instance_valid(player) and player.is_inside_tree() and player.global_position.distance_to(global_position) < 4.0:
			Hands.of(player).take(held)
		else:
			held.free())
