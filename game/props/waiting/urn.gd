extends Prop
## Coffee, from the same pot as when they opened.

const SPOUT := Vector3(-0.2, 0.885, 0.165)
const STACK := Vector3(0.2, 0.8, 0.02)

var _stream: MeshInstance3D
var _busy := false


func _ready() -> void:
	var cups: Array = []
	for i: int in 6:
		cups.append([_cup_mesh(), WaitingKit.at(STACK.x, STACK.y + i * 0.017, STACK.z)])
	part(WaitingKit.join(cups), Vector3.ZERO)
	_stream = cylinder(0.003, 0.075, SPOUT + Vector3(0, -0.04, 0.0), "#2a140a r0.1")
	_stream.hide()
	words("COFFEE", 0.026, Vector3(-0.2, 1.06, 0.0925), WaitingKit.INK, "sign")
	handle("Take a cup", Vector3(0.14, 0.26, 0.14), STACK + Vector3(0, 0.1, 0), func(player: Player) -> void:
		sound("waiting_cup", STACK, -12.0)
		Hands.of(player).take(_cup()))
	handle("Coffee", Vector3(0.34, 0.5, 0.36), Vector3(-0.2, 1.05, 0.03), _pour)
	var warm := loop("loop_coffee", Vector3(-0.2, 0.9, 0), -24.0, 5.0)
	warm.autoplay = true


static func _cup_mesh() -> ArrayMesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0, 0.002), Vector2(0.024, 0), Vector2(0.034, 0.08), Vector2(0.0365, 0.082), Vector2(0.0335, 0.08), Vector2(0.023, 0.006), Vector2(0, 0.006)]), Blocks.material("#efe9da r0.7"), 18)


static func _cup() -> Held:
	var cup := Held.new(&"waiting_cup", "Paper cup", Vector3(0.07, 0.08, 0.07))
	Blocks.add_mesh(cup, "Cup", _cup_mesh(), Vector3.ZERO)
	var drink := Blocks.add_mesh(cup, "Drink", Blocks.cylinder_mesh(Vector3(0.062, 0.002, 0.062), "#2a140a r0.1"), Vector3(0, 0.068, 0))
	drink.hide()
	cup.data = {"water": 0.0, "coffee": 0}
	cup.mass = 0.02
	cup.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), Vector3(0.16, -0.22, -0.4))
	cup.on_use = func(player: Player) -> void:
		if int(cup.data.coffee) > 0:
			cup.data.coffee = int(cup.data.coffee) - 1
			Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -12.0, 0.9)
			Captions.say(player, ["(That's all of it. You feel looked after, slightly.)", "(It tastes like the room.)", "(Hot. That's the main thing.)"][int(cup.data.coffee)])
		elif float(cup.data.water) > 0.0:
			cup.data.water = 0.0
			Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -12.0, 1.0)
		drink.visible = int(cup.data.coffee) > 0
		cup.verb = "Drink" if int(cup.data.coffee) > 0 else ""
		Hands.of(player).describe()
	return cup


func _pour(player: Player) -> void:
	var held := Hands.of(player).item
	if _busy:
		return
	if held == null or held.id != &"waiting_cup" or int(held.data.coffee) > 0:
		Captions.say(self, "(It would need a cup.)" if held == null or held.id != &"waiting_cup" else "(That one's full. It's brave to want more.)")
		return
	_busy = true
	Hands.of(player).give()
	add_child(held)
	held.position = Vector3(SPOUT.x, 0.812, SPOUT.z)
	held.rotation = Vector3.ZERO
	_stream.show()
	sound("office80_pour", SPOUT, -10.0)
	var pour := create_tween()
	pour.tween_interval(1.5)
	pour.tween_callback(func() -> void:
		_stream.hide()
		held.data.coffee = 3
		held.data.water = 0.0
		held.title = "Coffee"
		held.verb = "Drink"
		(held.get_node(^"Drink") as Node3D).show()
		Hands.of(player).take(_take_back(held))
		_busy = false)


func _take_back(held: Held) -> Held:
	remove_child(held)
	return held
