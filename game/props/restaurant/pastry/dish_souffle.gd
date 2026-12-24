class_name RestPastrySouffleDish
## A soufflé in its white dish, raw or risen. `rise` runs from 0, level with the rim, to 1,
## and `brown` from 0 to 1. A risen one sinks slowly, all the way to the table.

const RADIUS := 0.066
const DEEP := 0.066
const CHINA := "#efeadd r0.22"
const RAW := Color("f3dc9a")
const BAKED := Color("c98436")
const BURNT := Color("5a3018")


## How tall the soufflé stands above the rim.
static func height(rise: float) -> float:
	return 0.002 + 0.075 * clampf(rise, 0.0, 1.0)


static func draw(root: Node3D, data: Dictionary) -> void:
	var made := draw_dish(root, float(data.get("rise", 1.0)), float(data.get("brown", 0.5)), float(data.get("left", 1.0)))
	made.position.y = 0.012
	var sinker := RestPastrySinker.new()
	sinker.data = data
	sinker.top = made.get_node(^"Top") as Node3D
	root.add_child(sinker)


static func draw_dish(root: Node3D, rise: float, brown: float, left := 1.0) -> Node3D:
	var made := Node3D.new()
	root.add_child(made)
	_turned(made, "Dish", [Vector2(0, 0), Vector2(0.066, 0), Vector2(0.074, 0.002), Vector2(0.075, 0.062), Vector2(0.079, 0.066), Vector2(0.068, 0.066), Vector2(0.067, 0.03)], CHINA)
	for i: int in 24: # The pleats of the dish.
		var way := TAU * i / 24.0
		var pleat := MeshInstance3D.new()
		pleat.mesh = Blocks.box_mesh(Vector3(0.003, 0.05, 0.004), CHINA)
		pleat.position = Vector3(sin(way) * 0.0755, 0.031, cos(way) * 0.0755)
		pleat.rotation.y = way
		pleat.visibility_range_end = 4.0
		made.add_child(pleat)
	var top := Node3D.new()
	top.name = "Top"
	top.position.y = DEEP - 0.002 - 0.045 * (1.0 - left)
	made.add_child(top)
	var side := _turned(top, "Side", [Vector2(RADIUS, 0), Vector2(RADIUS * 1.03, 0.4), Vector2(RADIUS * 1.06, 0.92), Vector2(RADIUS * 1.02, 1.0), Vector2(0, 1.0)], paint(brown * 0.55))
	side.scale.y = height(rise)
	var hat := _turned(top, "Hat", [Vector2(RADIUS * 1.06, -0.006), Vector2(RADIUS * 1.07, 0.0), Vector2(RADIUS * 0.98, 0.007), Vector2(RADIUS * 0.8, 0.008), Vector2(RADIUS * 0.74, 0.005), Vector2(RADIUS * 0.6, 0.011), Vector2(RADIUS * 0.3, 0.014), Vector2(0, 0.013)], paint(brown))
	hat.position.y = height(rise)
	if left < 0.99: # A spoon has been in it.
		for i: int in 3 if left > 0.5 else 6:
			var hole := MeshInstance3D.new()
			hole.mesh = Shapes.sphere(Vector3(0.045, 0.02, 0.04), Blocks.material("#f6e3a4 r0.9"), 12)
			hole.position = Vector3(cos(i * 1.05) * 0.036, height(rise) + 0.006, sin(i * 1.05) * 0.036)
			top.add_child(hole)
	Blocks.light_from_probes(made)
	return made


static func paint(brown: float) -> String:
	var steps := roundf(clampf(brown, 0.0, 1.0) * 16.0) / 16.0
	var color := RAW.lerp(BAKED, steps * 2.0) if steps < 0.5 else BAKED.lerp(BURNT, steps * 2.0 - 1.0)
	return "#%s r0.85" % color.to_html(false)


static func taste(data: Dictionary) -> String:
	if float(data.get("brown", 0.5)) > 0.85:
		return "Smoke, eggs, regret. The middle is lovely."
	if float(data.get("rise", 1.0)) < 0.35:
		return "It has sat down. It still tastes of a cloud."
	var quality := float(data.quality)
	return "Hot air and butter. There is almost nothing there. It is perfect." if quality > 0.85 \
			else "Light, and only a little sorry for itself." if quality > 0.55 else "Closer to an omelet. A proud one."


static func _turned(root: Node3D, title: String, outline: Array[Vector2], material: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), 28)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
	return node
