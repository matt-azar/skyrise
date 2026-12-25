class_name LabFilesKit
## Small things the secret lab's crates, briefing room and colonel's office share.

const BRIEFING := Rect2(-9.5, 7.3, 8.0, 7.7) ## Plan coordinates.


## Turns something usable on or off, so that one which is off hides nothing behind it.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = 0 if not on else Seat.SEAT_LAYER if thing is Seat else Interactable.LAYER


static func player_of(node: Node) -> Player:
	return node.get_tree().get_first_node_in_group(&"player") as Player if node.is_inside_tree() else null


static func is_near(node: Node3D, reach: float) -> bool:
	var player := player_of(node)
	return player != null and player.global_position.distance_to(node.global_position) < reach


## True if the player is in the briefing room, or within `more` meters of it.
static func in_briefing(node: Node3D, more := 0.0) -> bool:
	var player := player_of(node)
	return player != null and absf(player.global_position.y - node.global_position.y) < 4.0 and BRIEFING.grow(more).has_point(Vector2(player.global_position.x, player.global_position.z))


## Something to carry, from an assembly of painted parts.
static func held(id: StringName, title: String, art: LabFilesArt, size: Vector3, verb := "", action := Callable()) -> Held:
	var made := Held.new(id, title, size)
	var body := MeshInstance3D.new()
	body.mesh = art.build()
	made.add_child(body)
	letters(made)
	made.verb = verb
	made.on_use = action
	return made


static func document(text: String, at: Vector3, parent: Node3D, turn := 0.0) -> Document:
	var paper := Document.new()
	paper.text = "lab_files/" + text
	paper.name = text.to_pascal_case()
	paper.position = at
	paper.rotation.y = turn
	parent.add_child(paper)
	return paper


## A node of glowing or changing paint that nothing else shares.
static func own_paint(mesh: MeshInstance3D, color: Color, glow := 0.0) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.4
	paint.emission_enabled = true
	paint.emission = color
	paint.emission_energy_multiplier = glow
	mesh.material_override = paint
	return paint


## Puts on the lettering that LabFilesArt kept, for everything under a node. Print fades
## out where nobody could read it.
static func letters(under: Node) -> void:
	for node: Node in under.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		if mesh == null or not mesh.has_meta(&"lines") or node.has_meta(&"lettered"):
			continue
		node.set_meta(&"lettered", true)
		for line: Array in mesh.get_meta(&"lines"):
			var label := Label3D.new()
			label.text = line[0]
			label.font = Lettering.font(line[4])
			label.font_size = 64
			label.outline_size = 0
			label.pixel_size = float(line[1]) / 64.0
			label.position = line[2]
			label.rotation = (line[5] as Vector3) * PI / 180.0
			label.modulate = line[3]
			label.shaded = true
			label.double_sided = false
			label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			label.visibility_range_end = clampf(float(line[1]) * 260.0, 2.5, 18.0)
			node.add_child(label)
