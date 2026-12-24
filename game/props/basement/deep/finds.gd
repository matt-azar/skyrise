class_name DeepFinds
## The six things in the dig: their names, their labels and what they look like.

const ALL: Dictionary[String, Dictionary] = {
	"pipe": {"name": "clay pipe", "label": "CLAY PIPE\nabout 1790\nBitten stem.", "soil": "It was under the cobbles of Dock Street."},
	"shell": {"name": "oyster shell", "label": "OYSTER SHELL\nabout 1680\nFrom a thick bed.", "soil": "There is a thick bed of them here."},
	"shoe": {"name": "child's shoe", "label": "CHILD'S SHOE\nabout 1720\nFound in a wall.", "soil": "It was hidden in a wall, a custom for good luck."},
	"comb": {"name": "bone comb", "label": "BONE COMB\nabout 1650\nTwo dark hairs.", "soil": "Two hairs are still in it."},
	"bottle": {"name": "medicine bottle", "label": "HALE'S CORDIAL\n1846\nEmpty.", "soil": "The glass is marked HALE'S CORDIAL, FOR THE NERVES."},
	"button": {"name": "steel button", "label": "ELEVATOR BUTTON\nlowest layer\nPlease re-check. - R.", "soil": "It is steel, with the number 1. It was in the lowest layer."},
}


static func build(prop: Prop, id: String, parent: Node3D) -> void:
	match id:
		"pipe":
			var bowl := prop.lathe([Vector2(0.004, 0), Vector2(0.014, 0.006), Vector2(0.016, 0.035), Vector2(0.012, 0.035), Vector2(0.01, 0.01)] as Array[Vector2], Vector3(0.05, 0.01, 0), "#e4dfd0 r0.7", parent)
			bowl.rotation.z = -0.3
			prop.tube([Vector3(0.045, 0.014, 0), Vector3(-0.03, 0.016, 0), Vector3(-0.09, 0.012, 0)] as Array[Vector3], 0.005, "#e4dfd0 r0.7", parent)
		"shell":
			prop.part(Shapes.sphere(Vector3(0.11, 0.025, 0.085), Blocks.material("#a9a294 r0.5"), 11), Vector3(0, 0.014, 0), parent)
			prop.part(Shapes.sphere(Vector3(0.09, 0.012, 0.066), Blocks.material("#dcd8cc r0.2"), 11), Vector3(0.004, 0.024, 0), parent)
		"shoe":
			prop.rounded(Vector3(0.05, 0.035, 0.13), 0.016, Vector3(0, 0.02, 0), "#2a1c14 r0.7", parent)
			prop.rounded(Vector3(0.046, 0.05, 0.05), 0.015, Vector3(0, 0.045, -0.035), "#2a1c14 r0.7", parent)
			prop.box(Vector3(0.02, 0.012, 0.004), Vector3(0, 0.042, 0.012), "#8a7547 r0.36 m0.75", parent)
		"comb":
			prop.box(Vector3(0.09, 0.006, 0.016), Vector3(0, 0.005, 0), "#d9cba4 r0.5", parent)
			for i: int in 17:
				prop.box(Vector3(0.003, 0.004, 0.028), Vector3(-0.042 + i * 0.00525, 0.005, 0.02), "#d9cba4 r0.5", parent)
				prop.box(Vector3(0.002, 0.004, 0.024), Vector3(-0.042 + i * 0.00525, 0.005, -0.018), "#d9cba4 r0.5", parent)
		"bottle":
			prop.lathe([Vector2(0, 0), Vector2(0.022, 0), Vector2(0.022, 0.07), Vector2(0.009, 0.085), Vector2(0.009, 0.1), Vector2(0.013, 0.104), Vector2(0.013, 0.11)] as Array[Vector2], Vector3.ZERO, "#7fae9c r0.1 a0.6", parent)
		"button":
			var disc := prop.cylinder(0.024, 0.01, Vector3(0, 0.006, 0), "#b9bcc0 r0.25 m0.9", parent)
			disc.name = "Disc"
			prop.words("1", 0.022, Vector3(0, 0.0115, 0), Color("1a1a1a"), "sign", parent).rotation.x = -PI / 2.0


## One of them in the player's hands.
static func held(prop: Prop, id: String) -> Held:
	var item := Held.new(StringName("deep_find:" + id), String(ALL[id].name).capitalize(), Vector3(0.1, 0.06, 0.1))
	item.data["find"] = id
	item.verb = "Look closely"
	item.on_use = func(player: Player) -> void:
		Captions.say(player, ALL[id].soil)
	build(prop, id, item)
	return item
