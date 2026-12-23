extends Prop
## Sea globes to shake: a whale, a wreck, the tower, and this table.

const GLOBES: Array[Array] = [
	["whale", "Sea globe, whale", "2f7f92"], ["octopus", "Sea globe, octopus", "3f8f84"], ["tower", "Sea globe, tower", "4a6f94"], ["shop", "Sea globe, unlabeled", "6f8a64"],
]
const SIZE := 1.3
const SHADER := preload("res://game/props/aquarium/shop_globe.gdshader")

static var _balls: SphereMesh


func _ready() -> void:
	for place: int in 7:
		var i := place % 3 if place < 6 else 3
		var angle := TAU * place / 6.0
		var spot := pivot(Vector3(sin(angle) * 0.34, 0.8, cos(angle) * 0.34) if place < 6 else Vector3(0, 0.905, 0))
		spot.rotation.y = angle
		var globe := make_globe(i)
		spot.add_child(globe)
		handle("Pick up the sea globe", Vector3(0.15, 0.17, 0.15), Vector3(0, 0.08, 0), _take.bind(i, spot), spot)
	ShopKit.hide_far(self)


static func make_globe(kind: int) -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * SIZE
	var mesh := ShopMesh.rough(0.75)
	mesh.turned([Vector2(0.046, 0), Vector2(0.048, 0.004), Vector2(0.044, 0.01), Vector2(0.036, 0.022), Vector2(0.038, 0.027), Vector2(0, 0.027)], Vector3.ZERO, Color("4a2e1c"), 24)
	mesh.turned([Vector2(0.0372, 0.0205), Vector2(0.0392, 0.024), Vector2(0.0385, 0.0275)], Vector3.ZERO, Color("d9a45a"), 24)
	mesh.ball(Vector3(0.07, 0.014, 0.07), Vector3(0, 0.032, 0), Color("cfc08c"), Vector3.ZERO, 16)
	match String(GLOBES[kind][0]):
		"whale":
			mesh.limb([Vector3(-0.03, 0.068, 0), Vector3(-0.022, 0.07, 0), Vector3(-0.004, 0.071, 0), Vector3(0.014, 0.068, 0), Vector3(0.026, 0.072, 0), Vector3(0.031, 0.079, 0)], [Vector2(0.002, 0.002), Vector2(0.008, 0.008), Vector2(0.01, 0.01), Vector2(0.006, 0.006), Vector2(0.002, 0.0025), Vector2(0.001, 0.001)] as Array[Vector2], Color("35606f"), 9, Vector3(0, 0, 1))
			for side: float in [-1.0, 1.0]:
				mesh.limb([Vector3(0.029, 0.077, 0), Vector3(0.034, 0.081, side * 0.012)], [Vector2(0.003, 0.001), Vector2(0.001, 0.0005)] as Array[Vector2], Color("35606f"), 5)
				mesh.limb([Vector3(-0.01, 0.066, side * 0.008), Vector3(-0.004, 0.058, side * 0.02)], [Vector2(0.004, 0.001), Vector2(0.001, 0.0005)] as Array[Vector2], Color("2a4e5b"), 5)
			mesh.rod([Vector3(0, 0.034, 0), Vector3(0, 0.063, 0)], 0.0012, Color("c8d8d4"), 5)
		"octopus":
			mesh.ball(Vector3(0.024, 0.03, 0.024), Vector3(0, 0.063, 0), Color("c25d40"), Vector3.ZERO, 12)
			for i: int in 8:
				var way := Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0))
				mesh.limb([way * 0.005 + Vector3(0, 0.054, 0), way * 0.016 + Vector3(0, 0.044, 0), way * 0.026 + Vector3(0, 0.041, 0), way * 0.029 + Vector3(0, 0.047, 0)], [Vector2.ONE * 0.004, Vector2.ONE * 0.003, Vector2.ONE * 0.0018, Vector2.ONE * 0.0008] as Array[Vector2], Color("b9543a"), 5)
		"tower":
			for step: Array in [[0.02, 0.03], [0.014, 0.018], [0.008, 0.009]]:
				mesh.block(Vector3(step[0], step[1], step[0]), Vector3(0, 0.036 + [0.015, 0.039, 0.0525][[0.02, 0.014, 0.008].find(step[0])], 0), Color("5a7a86"))
			mesh.rod([Vector3(0, 0.09, 0), Vector3(0, 0.103, 0)], 0.0008, Color("d9a45a"), 5)
			for i: int in 14:
				mesh.block(Vector3(0.002, 0.0025, 0.0205), Vector3(-0.0065 + (i % 4) * 0.0043, 0.041 + (i / 4) * 0.0065, 0), Color("ffd98a"))
		"shop": # A round table, four globes on it, and somebody standing there.
			mesh.turned([Vector2(0.004, 0.0), Vector2(0.004, 0.016), Vector2(0.015, 0.016), Vector2(0.015, 0.018), Vector2(0, 0.018)], Vector3(0.006, 0.036, 0.0), Color("6a4028"), 14)
			for i: int in 3:
				mesh.ball(Vector3.ONE * 0.004, Vector3(0.006 + sin(i * 2.1) * 0.01, 0.0565, cos(i * 2.1) * 0.01), Color("a8d8d8"), Vector3.ZERO, 6)
			mesh.limb([Vector3(-0.018, 0.036, 0.004), Vector3(-0.018, 0.05, 0.004), Vector3(-0.018, 0.064, 0.004), Vector3(-0.018, 0.068, 0.004)], [Vector2.ONE * 0.003, Vector2.ONE * 0.0035, Vector2.ONE * 0.0045, Vector2.ONE * 0.002] as Array[Vector2], Color("1a2226"), 6)
			mesh.ball(Vector3.ONE * 0.0075, Vector3(-0.018, 0.0725, 0.004), Color("1a2226"), Vector3.ZERO, 8)
	var still := MeshInstance3D.new()
	still.mesh = mesh.commit(ShopMesh.finish(0.45))
	still.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(still)
	if _balls == null:
		_balls = SphereMesh.new()
		_balls.radius = 0.045
		_balls.height = 0.09
		_balls.radial_segments = 18
		_balls.rings = 9
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = _balls
	water.position.y = 0.068
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var glass := ShaderMaterial.new()
	glass.shader = SHADER
	glass.set_shader_parameter(&"tint", Color(String(GLOBES[kind][2])))
	water.material_override = glass
	root.add_child(water)
	return root


func _take(player: Player, kind: int, spot: Node3D) -> void:
	var held := Held.new(&"sea_globe", GLOBES[kind][1], Vector3(0.13, 0.15, 0.13))
	held.data = {"price": 9}
	var globe := make_globe(kind)
	held.add_child(globe)
	held.pose = Transform3D(Basis(Vector3.UP, -0.2), Vector3(0.1, -0.19, -0.33))
	held.verb = "Shake"
	held.on_use = func(by: Player) -> void:
		_shake(globe, by)
		if kind == 3:
			Captions.say(held, "A shop, a table, four globes. The figure has turned round.")
	spot.hide()
	Hands.of(player).take(held)
	# Another is in its place by the time anybody looks back.
	await get_tree().create_timer(20.0, false).timeout
	spot.show()


func _shake(globe: Node3D, player: Player) -> void:
	Sounds.play(player.camera, "ice_drop", Vector3(0.1, -0.1, -0.2), -24.0, 0.7)
	var glass := (globe.get_node(^"Water") as MeshInstance3D).material_override as ShaderMaterial
	var still := globe.get_child(0) as Node3D
	var tween := globe.create_tween()
	for i: int in 5:
		tween.tween_property(globe, "position", Vector3(0.012 if i % 2 == 0 else -0.012, 0.006 * (i % 2), 0), 0.06)
	tween.tween_property(globe, "position", Vector3.ZERO, 0.08)
	var settle := globe.create_tween()
	settle.tween_method(func(amount: float) -> void: glass.set_shader_parameter(&"shaken", amount), 1.0, 0.0, 9.0).set_ease(Tween.EASE_OUT)
	if still != null and globe.get_parent() is Held and String((globe.get_parent() as Held).title).ends_with("unlabeled"):
		still.rotation.y += 0.7
