extends Prop
## A milk dispenser: two cans in a cold steel box, each with a weight to lift, and clean glasses.

const SPOUTS: Array[Vector3] = [Vector3(-0.12, 0.33, 0.27), Vector3(0.12, 0.33, 0.27)]
const NAMES: Array[String] = ["milk", "buttermilk"]
const GLASSES := Vector3(0.36, 0, 0.1)

var _weights: Array[Node3D] = []
var _streams: Array[MeshInstance3D] = []
var _busy := false


func _ready() -> void:
	const STEEL := "#c3c8cb r0.25 m0.9"
	for i: int in 2:
		var weight := pivot(SPOUTS[i] + Vector3(0, 0.05, 0))
		var made := BowlingAssembly.new()
		made.tube([Vector3(0, 0, 0), Vector3(0, 0.0, 0.05)], 0.005, STEEL, 6)
		made.ball(Vector3(0.05, 0.05, 0.05), Vector3(0, 0, 0.065), "#17191d r0.3" if i == 0 else "#c4202b r0.3")
		part(made.build(), Vector3.ZERO, weight)
		_weights.append(weight)
		var stream := cylinder(0.005, 0.2, SPOUTS[i] + Vector3(0, -0.13, 0), "#f7f3e6 r0.25")
		stream.hide()
		_streams.append(stream)
		handle("Lift the %s weight" % NAMES[i], Vector3(0.12, 0.2, 0.16), SPOUTS[i] + Vector3(0, 0.0, 0.05), func(player: Player) -> void: _pour(i, player))
	for i: int in 6:
		var made := glass(0.0)
		add_child(made)
		made.position = GLASSES + Vector3((i % 2) * 0.085, 0, (i / 2 - 1) * 0.085)
	handle("Take a glass", Vector3(0.2, 0.16, 0.28), GLASSES + Vector3(0.04, 0.07, 0), func(player: Player) -> void:
		var held := Held.new(&"diner_milk_glass", "Clean glass", Vector3(0.075, 0.13, 0.075))
		held.data = {"milk": 0.0, "kind": 0}
		held.pose = Transform3D(Basis.IDENTITY, Vector3(0.17, -0.27, -0.42))
		held.add_child(glass(0.0))
		sound("diner_grill_china", GLASSES, -12.0, 1.4)
		Hands.of(player).take(held))


static func glass(milk: float, buttermilk := false) -> Node3D:
	var made := Node3D.new()
	var outside := MeshInstance3D.new()
	outside.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.027, 0), Vector2(0.029, 0.004), Vector2(0.036, 0.125), Vector2(0.0345, 0.125), Vector2(0.0275, 0.008), Vector2(0, 0.007)]), Blocks.material("#dff0f0 r0.05 a0.28"), 20)
	made.add_child(outside)
	if milk > 0.01:
		var inside := MeshInstance3D.new()
		var top := 0.009 + 0.1 * milk
		inside.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0.009), Vector2(0.027, 0.009), Vector2(0.027 + 0.0066 * milk, top), Vector2(0, top)]), Blocks.material("#f3e9c8 r0.3" if buttermilk else "#f8f5ea r0.25"), 18)
		made.add_child(inside)
	for node: Node in made.get_children():
		(node as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return made


func _pour(i: int, player: Player) -> void:
	if _busy:
		return
	var held := Hands.of(player).item
	if held == null or held.id != &"diner_milk_glass":
		Captions.say(self, "Hold a glass under it first.")
		return
	_busy = true
	sound("diner_grill_milk", SPOUTS[i], -8.0)
	_streams[i].show()
	var lift := create_tween()
	lift.tween_property(_weights[i], "rotation:x", -0.5, 0.12)
	lift.tween_interval(1.1)
	lift.tween_property(_weights[i], "rotation:x", 0.0, 0.12)
	await lift.finished
	_streams[i].hide()
	_busy = false
	if not is_instance_valid(held) or Hands.of(player).item != held:
		return
	held.data = {"milk": 1.0, "kind": i}
	_draw(held)
	held.title = "Glass of " + NAMES[i]
	held.verb = "Drink"
	held.on_use = _drink.bind(held)
	Hands.of(player).describe()


static func _draw(held: Held) -> void:
	for old: Node in held.get_children():
		old.free()
	held.add_child(glass(float(held.data.milk), int(held.data.kind) == 1))


static func _drink(player: Player, held: Held) -> void:
	held.data["milk"] = float(held.data.milk) - 0.34
	Sounds.play(player.camera, "diner_grill_gulp", Vector3(0, -0.1, -0.3), -10.0)
	if float(held.data.milk) < 0.1:
		held.data["milk"] = 0.0
		held.title = "Empty glass"
		held.verb = ""
		held.on_use = Callable()
		Captions.say(player, "Cold enough to hurt. Good." if int(held.data.kind) == 0 else "Sour, thick, and somehow right.")
	_draw(held)
	Hands.of(player).describe()
