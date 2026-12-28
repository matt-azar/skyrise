class_name Reels
## Cans of film: making them, and what is written on them.


## A flat metal can with a paper label. The origin is under its middle.
static func can(id: String) -> Node3D:
	var root := Node3D.new()
	var steel := Blocks.material("metal")
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.176, 0), Vector2(0.18, 0.004), Vector2(0.18, 0.02),
			Vector2(0.184, 0.022), Vector2(0.184, 0.044), Vector2(0.178, 0.048), Vector2(0.15, 0.048), Vector2(0.146, 0.044),
			# Rings pressed into the lid to stiffen it.
			Vector2(0.104, 0.044), Vector2(0.101, 0.047), Vector2(0.093, 0.047), Vector2(0.09, 0.044),
			Vector2(0.036, 0.044), Vector2(0.032, 0.047), Vector2(0, 0.047)]
	Blocks.add_mesh(root, "Can", Shapes.lathe(PackedVector2Array(outline), steel, 40), Vector3.ZERO)
	if id == Theater.UNLABELED:
		# What is left of the tape its label was held on with, and the seal round its side.
		for scrap: Array in [[Vector3(-0.07, 0.048, 0.02), 0.3, Vector3(0.05, 0.001, 0.022)], [Vector3(0.082, 0.048, -0.035), -0.5, Vector3(0.026, 0.001, 0.022)]]:
			var tape := Blocks.add_mesh(root, "Tape", Blocks.box_mesh(scrap[2], "#b8a577 r0.6"), scrap[0])
			tape.rotation.y = scrap[1]
		Blocks.add_mesh(root, "Seal", Blocks.box_mesh(Vector3(0.12, 0.016, 0.002), "#b8a577 r0.6"), Vector3(0, 0.03, 0.1845))
	else:
		var paper := Blocks.add_mesh(root, "Label", Blocks.box_mesh(Vector3(0.2, 0.001, 0.09), "#d9cfb4 r0.9"), Vector3(0, 0.0452, 0))
		paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		var label := Label3D.new()
		label.text = Theater.reel_title(id) if id in [Theater.HOUSE_CUT, Theater.TRICK] else "%s\n%d" % [Theater.reel_title(id), int(FilmPrint.films()[id].year)]
		label.font = Lettering.font("typed")
		label.font_size = 40
		label.pixel_size = 0.00036
		label.width = 520
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.modulate = Color(0.13, 0.11, 0.1)
		label.outline_size = 0
		label.rotation.x = -PI / 2.0
		label.position.y = 0.0464
		root.add_child(label)
	return root


## The open reel, as it hangs on the projector. It turns about z.
static func spool(full: float) -> Node3D:
	var root := Node3D.new()
	var steel := Blocks.material("metal")
	for side: float in [-1.0, 1.0]:
		for i: int in 5: # Spokes.
			var spoke := Blocks.add_mesh(root, "Spoke", Blocks.box_mesh(Vector3(0.03, 0.15, 0.003), "metal"), Vector3.ZERO)
			var turn := TAU * i / 5.0
			spoke.position = Vector3(sin(turn) * 0.095, cos(turn) * 0.095, side * 0.022)
			spoke.rotation.z = -turn
		var ring := TorusMesh.new()
		ring.inner_radius = 0.165
		ring.outer_radius = 0.18
		ring.rings = 40
		ring.ring_segments = 6
		ring.material = steel
		var rim := Blocks.add_mesh(root, "Rim", ring, Vector3(0, 0, side * 0.022))
		rim.rotation.x = PI / 2.0
	var hub := Blocks.add_mesh(root, "Hub", Blocks.cylinder_mesh(Vector3(0.07, 0.05, 0.07), "metal_dark"), Vector3.ZERO)
	hub.rotation.x = PI / 2.0
	var wound := Blocks.add_mesh(root, "Film", Blocks.cylinder_mesh(Vector3(1, 0.036, 1), "#17110e r0.35"), Vector3.ZERO)
	wound.rotation.x = PI / 2.0
	fill(root, full)
	return root


## How much film is wound on a spool, from 0 to 1.
static func fill(root: Node3D, full: float) -> void:
	var wide := sqrt(lerpf(0.05 * 0.05, 0.158 * 0.158, clampf(full, 0.0, 1.0))) * 2.0
	(root.get_node(^"Film") as Node3D).scale = Vector3(wide, 1, wide)


static func held(id: String) -> Held:
	var item := Held.new(StringName("reel:" + id), "Film can: " + Theater.reel_title(id), Vector3(0.36, 0.05, 0.36))
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(38), deg_to_rad(8), 0)), Vector3(0.2, -0.34, -0.55))
	item.mass = 1.2
	item.add_child(can(id))
	return item


## The reel the player is carrying, or "".
static func carried(from: Node) -> String:
	var item := Hands.carried(from)
	return String(item.id).trim_prefix("reel:") if item != null and String(item.id).begins_with("reel:") else ""
