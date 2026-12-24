extends Prop
## A dish of candy hearts with something printed on each.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const SAYS: Array[String] = ["BE\nMINE", "OH\nNO", "NICE\nSHOES", "LOOK\nUP", "ASK\nAGAIN", "HUG\nME", "NOT\nYOU", "CALL\nHOME", "WAIT\nHERE", "TRUE\nISH", "2ND\nBEST", "STAY"]


func _ready() -> void:
	Kit.gather(self)
	var kit := Kit.new()
	kit.lathe([Vector2(0.05, 0), Vector2(0.05, 0.012), Vector2(0.015, 0.02), Vector2(0.015, 0.06), Vector2(0.12, 0.1), Vector2(0.125, 0.13), Vector2(0.118, 0.13), Vector2(0.1, 0.1), Vector2(0, 0.075)], Transform3D.IDENTITY, "#a8e0dc", 20)
	for n: int in 34:
		var r := 0.092 * sqrt(n / 34.0)
		var at := Vector3(sin(n * 2.4) * r, 0.128 - r * 0.15, cos(n * 2.4) * r)
		kit.prism(_outline(0.017), 0.009, Transform3D(Basis.from_euler(Vector3(-1.2 + sin(n * 3.0) * 0.4, n * 1.3, 0)), at), ["#f8b8cc", "#f8f0a8", "#c0e8c8", "#c8d4f4", "#fbf6ea"][n % 5])
	part(kit.mesh(0.8), Vector3.ZERO)
	handle("Take a heart", Vector3(0.28, 0.18, 0.28), Vector3(0, 0.09, 0), func(player: Player) -> void: Hands.of(player).take(_heart()))


static func _outline(size: float) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for n: int in 28:
		var t := TAU * n / 28.0
		points.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * size / 16.0)
	return points


func _heart() -> Held:
	var said: String = SAYS.pick_random()
	var flat := said.replace("\n", " ")
	var item := Held.new(&"candy_heart", "Heart: \"%s\"" % flat, Vector3(0.06, 0.02, 0.06))
	item.pose = Transform3D(Basis.from_euler(Vector3(-0.15, -0.2, 0)), Vector3(0.09, -0.1, -0.24))
	item.mass = 0.02
	var kit := Kit.new()
	kit.prism(_outline(0.034), 0.014, Kit.at(0, 0.03, 0), ["#f8b8cc", "#f8f0a8", "#c0e8c8", "#c8d4f4"].pick_random())
	part(kit.mesh(0.85), Vector3.ZERO, item)
	words(said, 0.012, Vector3(0, 0.034, 0.0075), Color("c03058"), "round", item).line_spacing = -14.0
	item.verb = "Eat"
	item.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "crunch", Vector3(0, -0.1, -0.3), -12.0, 1.5)
		Captions.say(player, "Chalk, with feelings.")
		Hands.of(player).discard()
	return item
