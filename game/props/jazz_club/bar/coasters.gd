class_name LullBarCoasters
extends Prop
## A stack of coasters. Turn one over: people write on the backs.

const BACKS: PackedStringArray = [
	"\"Your left foot is a drummer. Tell the right one.\"", "\"BRyant 4-0147. Ask for the Ladies' Reading Room.\"", "\"Not A. Anything but A. C.V.\"", "\"Dm7, G7, and then you're on your own.\"",
	"\"He proposed during the drum solo. I said WHAT. He took it as a yes.\"", "\"Owe Sal one Manhattan. Owe Sal two Manhattans.\"", "\"The violet one, table nine.\"", "A drawing of a cat asleep on a bass."]

var _next := 0


func _ready() -> void:
	for i: int in 6:
		var one := coaster()
		one.position = Vector3(0.0015 * sin(i * 2.0), i * 0.0036, 0.0015 * cos(i * 2.6))
		one.rotation.y = i * 0.4
		add_child(one)
	handle("Take a coaster", Vector3(0.12, 0.05, 0.12), Vector3(0, 0.02, 0), func(player: Player) -> void:
		sound("click", Vector3.ZERO, -22.0, 0.7)
		var item := Held.new(&"coaster", "Coaster", Vector3(0.094, 0.006, 0.094))
		var front := coaster()
		item.add_child(front)
		item.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.13, -0.17, -0.34))
		item.verb = "Turn it over"
		var line := BACKS[_next % BACKS.size()]
		_next += 1
		item.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, "page", Vector3(0, -0.1, -0.3), -18.0, 1.6)
			var tween := item.create_tween()
			tween.tween_property(front, "rotation:z", 0.0 if front.rotation.z > 1.0 else PI, 0.25)
			if front.rotation.z < 1.0:
				Captions.say(by, "On the back: " + line, 5.0)
		Hands.of(player).take(item))


static func coaster() -> Node3D:
	var root := Node3D.new()
	BarMesh.once("lull coaster", root, func() -> void:
		for layer: Array in [[0.047, 0.0034, 0.0, "#e6dabd r0.85"], [0.0445, 0.0003, 0.0034, "#18203f r0.7"], [0.0425, 0.0003, 0.0036, "#e6dabd r0.85"], [0.041, 0.0003, 0.0038, "#18203f r0.7"]]:
			var node := MeshInstance3D.new()
			node.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(layer[0], 0), Vector2(layer[0], layer[1]), Vector2(0, layer[1])]), Blocks.material(layer[3]), 28)
			node.position.y = layer[2]
			root.add_child(node)
		for i: int in 9: # A copper fan, as over the bar.
			var ray := MeshInstance3D.new()
			ray.mesh = Blocks.box_mesh(Vector3(0.0018, 0.0003, 0.026 - 0.003 * absf(i - 4.0) * 0.5), "#d08a62 r0.5")
			var angle := (i - 4) * 0.33
			ray.position = Vector3(sin(angle) * 0.021, 0.0042, 0.012 - cos(angle) * 0.021)
			ray.rotation.y = -angle
			root.add_child(ray))
	return root
