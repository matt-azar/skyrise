class_name DinerShowReels
## Cans of film for the drive-in's projectors: making them, and what is on their labels.
## The open spools are the theater's.

const PREFIX := "diner_reel:"
const LABELS: Dictionary[String, String] = {"trailer": "f3cf6b", "cartoon": "f0a9b8", "newsreel": "cfd8dc", "short": "a9d8d0", "snack": "f0b27a", "card": "f1e7d0", "feature": "e8d8b0"}


## A flat steel can with a paper label. The origin is under its middle.
static func can(id: String) -> Node3D:
	var root := Node3D.new()
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(0.145, 0), Vector2(0.15, 0.004), Vector2(0.15, 0.018), Vector2(0.154, 0.02), Vector2(0.154, 0.038),
			Vector2(0.149, 0.042), Vector2(0.125, 0.042), Vector2(0.121, 0.038), Vector2(0, 0.038)])
	Blocks.add_mesh(root, "Can", Shapes.lathe(outline, Blocks.material("#aab0b3 r0.38 m0.8"), 28), Vector3.ZERO)
	var about := DinerShow.about(id)
	Blocks.add_mesh(root, "Label", Blocks.box_mesh(Vector3(0.19, 0.001, 0.1), "#%s r0.9" % LABELS.get(String(about.get("kind", "card")), "f1e7d0")), Vector3(0, 0.0392, 0))
	var label := Label3D.new()
	label.text = "%s\n%s" % [about.get("title", ""), String(about.get("kind", ""))]
	label.font = Lettering.font("typed")
	label.font_size = 40
	label.pixel_size = 0.00042
	label.width = 430
	label.line_spacing = -6.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.modulate = Color(0.13, 0.11, 0.1)
	label.outline_size = 0
	label.rotation.x = -PI / 2.0
	label.position.y = 0.0404
	label.visibility_range_end = 6.0
	root.add_child(label)
	return root


static func held(id: String) -> Held:
	var item := Held.new(StringName(PREFIX + id), "Film can: " + DinerShow.title_of(id), Vector3(0.31, 0.045, 0.31))
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(38), deg_to_rad(8), 0)), Vector3(0.2, -0.32, -0.52))
	item.mass = 1.0
	item.add_child(can(id))
	return item


## The reel the player is carrying, or "".
static func carried(from: Node) -> String:
	var item := Hands.carried(from)
	return String(item.id).trim_prefix(PREFIX) if item != null and String(item.id).begins_with(PREFIX) else ""
