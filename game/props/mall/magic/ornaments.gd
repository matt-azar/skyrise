extends Prop
## The box of ornaments beside the tree. Once the tree is full, it has the star.

const Kit := preload("res://game/props/mall/magic/kit.gd")

## The same as the ones on the tree.
const TINTS: Array[String] = ["#c02c34", "#e8b040", "#2c8a68", "#4a78c8", "#d86c9c", "#e8e4e0"]

const SLOTS := 26

var _next := 0


func _ready() -> void:
	handle("Take an ornament", Vector3(0.6, 0.4, 0.46), Vector3(0, 0.2, 0), func(player: Player) -> void:
		var tree := _tree()
		if tree != null and (tree.get(&"hung") as Array).size() >= SLOTS:
			if bool(tree.get(&"starred")):
				Captions.say(self, "Tissue paper, and one hook.")
			else:
				Hands.of(player).take(_star())
			return
		sound("museum_glass_tap", Vector3(0, 0.3, 0), -16.0, 1.4)
		Hands.of(player).take(_ornament(_next))
		_next += 1)


func _tree() -> Node:
	for node: Node in get_tree().get_nodes_in_group(Kit.FESTIVE):
		if &"hung" in node:
			return node
	return null


func _ornament(number: int) -> Held:
	var held := Held.new(&"mall_ornament", ["Red", "Gold", "Green", "Blue", "Pink", "White"][number % 6] + " ornament", Vector3.ONE * 0.09)
	held.data.color = number % 6
	var join := Kit.Join.new()
	join.ball(Vector3.ONE * 0.085, Vector3(0, 0.043, 0), String(TINTS[number % 6]) + " r0.15 m0.35")
	join.cylinder(0.011, 0.014, Vector3(0, 0.09, 0), "brass")
	join.tube([Vector3(0, 0.095, 0), Vector3(0.008, 0.106, 0), Vector3(0, 0.116, 0), Vector3(-0.006, 0.108, 0)], 0.0012, "brass", 5)
	part(join.done(), Vector3.ZERO, held)
	held.pose.origin = Vector3(0.17, -0.23, -0.45)
	held.verb = "Look closely"
	held.on_use = func(_player: Player) -> void: Captions.say(held, ["The room, bent round. You are not in it.", "Somebody's thumbprint, in glitter.", "MADE IN MAY, it says."].pick_random())
	return held


func _star() -> Held:
	var held := Held.new(&"mall_star", "The star", Vector3(0.3, 0.03, 0.3))
	var points := PackedVector2Array()
	for i: int in 10:
		points.append(Vector2(sin(TAU * i / 10.0), cos(TAU * i / 10.0)) * (0.15 if i % 2 == 0 else 0.062))
	part(Shapes.prism(points, 0.026, Blocks.material("#f0c050 r0.25 m0.6 g0.2")), Vector3(0, 0.12, 0), held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0, -0.2, 0.1)), Vector3(0.2, -0.36, -0.55))
	return held
