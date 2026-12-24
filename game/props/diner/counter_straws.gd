extends Prop
## Straws in a glass jar. Lifting its lid lifts them all, and one can be taken.

var _lift: Node3D


func _ready() -> void:
	part(DinerCounterMesh.once("straw jar", _build_jar), Vector3.ZERO)
	_lift = pivot(Vector3.ZERO)
	part(DinerCounterMesh.once("straw lift", _build_lift), Vector3.ZERO, _lift)
	handle("Take a straw", Vector3(0.12, 0.3, 0.12), Vector3(0, 0.15, 0), _take)


static func _build_jar(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.004), Vector2(0.047, 0.014), Vector2(0, 0.014)], Vector3.ZERO, "chrome", Vector3.ZERO, 24)
	mesh.lathe([Vector2(0.041, 0.012), Vector2(0.041, 0.225)], Vector3.ZERO, "glass", Vector3.ZERO, 24)


static func _build_lift(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0.043, 0.222), Vector2(0.046, 0.226), Vector2(0.046, 0.236), Vector2(0.03, 0.25), Vector2(0.008, 0.256), Vector2(0.007, 0.266), Vector2(0.013, 0.274), Vector2(0.011, 0.285), Vector2(0, 0.289)], Vector3.ZERO, "chrome", Vector3.ZERO, 24)
	mesh.lathe([Vector2(0, 0.018), Vector2(0.036, 0.018), Vector2(0.036, 0.021), Vector2(0, 0.021)], Vector3.ZERO, "chrome", Vector3.ZERO, 20)
	mesh.cylinder(0.002, 0.21, Vector3(0, 0.125, 0), "chrome", Vector3.ZERO, 6)
	for i: int in 26:
		var out := 0.031 * sqrt((i + 1) / 26.0)
		var lean := Vector3(sin(i * 5.1), 0, cos(i * 3.7)) * 0.003
		var at := Vector3(sin(i * 2.4) * out, 0.021, cos(i * 2.4) * out)
		mesh.tube([at, at + Vector3(0, 0.185, 0) + lean], 0.0031, ["#fbf6ea r0.8", "#f4c7c4 r0.8", "#fbf6ea r0.8", "#bfe3de r0.8"][i % 4], 5)


func _take(player: Player) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lift, "position:y", 0.1, 0.25)
	tween.tween_interval(0.5)
	tween.tween_property(_lift, "position:y", 0.0, 0.3)
	sound("diner_counter_lid", Vector3(0, 0.25, 0), -14.0, 1.2)
	var dish := Hands.of(player).item as DinerDish
	if dish != null and dish.is_drink() and not dish.data.get("eaten", false) and dish.data.get("item", "") != "coffee":
		var made := DinerFountainFood.made_of(dish.data)
		if made.get("straw", false):
			Captions.say(self, "Two straws. Company?")
			return
		made["straw"] = true
		dish.data["made"] = made
		dish.show_it()
		Captions.say(self, "A straw goes in.", 2.0)
		return
	Hands.of(player).take(_straw())


static func _straw() -> Held:
	var mesh := DinerCounterMesh.once("straw", func(made: DinerCounterMesh) -> void: made.straw(Vector3(-0.1, 0.004, 0), Vector3(0.1, 0.004, 0)))
	var held := DinerCounterMesh.item(&"diner_straw", "Straw in its paper", Vector3(0.2, 0.01, 0.02), mesh)
	held.verb = "Blow the paper off"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.3, 1.2, 0.2)), Vector3(0.12, -0.18, -0.4))
	held.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "diner_counter_puff", Vector3(0, -0.1, -0.3), -8.0)
		Captions.say(player, ["It lands in the sugar.", "Across the room. Nobody saw.", "Straight up. It has not come down."].pick_random(), 3.0)
		Hands.of(player).discard()
	return held
