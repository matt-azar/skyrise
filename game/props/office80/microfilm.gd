class_name Office80Microfilm
## Reels of microfilm as things to carry, shared by the cabinet and the reader.

const ID := "office80_reel"
const SIZE := Vector3(0.1, 0.042, 0.1)


static func title(reel: String) -> String:
	return String(Office80NewsPage.reels()[reel].label)


## A boxed reel to hand to `Hands.of(player).take`.
static func make(reel: String) -> Held:
	var held := Held.new(StringName("%s:%s" % [ID, reel]), "Reel: " + title(reel), SIZE)
	held.verb = "Read the label"
	held.mass = 0.2
	held.pose = Transform3D(Basis.from_euler(Vector3(0.75, 0.25, 0)), Vector3(0.17, -0.2, -0.42))
	held.add_child(box(reel))
	held.on_use = func(_player: Player) -> void:
		Captions.say(held, "The label has been rubbed off, a little at a time, by thumbs." if reel == "worn" else title(reel) + ".")
	return held


## Which reel something carried is, or "".
static func reel_of(held: Held) -> String:
	return String(held.id).get_slice(":", 1) if held != null and String(held.id).begins_with(ID + ":") else ""


## The cardboard box a reel is kept in, label up and on the front.
static func box(reel: String) -> Node3D:
	var node := Node3D.new()
	var carton := MeshInstance3D.new()
	carton.mesh = Blocks.rounded_mesh(SIZE, 0.003, "#8f7a58 r0.85")
	carton.position.y = SIZE.y / 2
	carton.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.add_child(carton)
	var words := String(Office80NewsPage.reels()[reel].box)
	for face: int in 2:
		var paper := MeshInstance3D.new()
		var worn: bool = Office80NewsPage.reels()[reel].get("worn", false)
		paper.mesh = Blocks.box_mesh(Vector3(0.074, 0.03 if face else 0.05, 0.0006), "#b9ad90 r0.95" if worn else "#ece6d4 r0.9")
		var label := Label3D.new()
		label.text = words if face == 0 else words.replace("\n", " ")
		label.font = Lettering.font("typed")
		label.font_size = 48
		label.pixel_size = (0.0125 if face == 0 else 0.0095) / 48.0
		label.outline_size = 0
		label.line_spacing = -4
		label.modulate = Color("2a2622")
		label.visibility_range_end = 4.0
		for part: GeometryInstance3D in [paper, label]:
			if face == 0:
				part.rotation.x = -PI / 2
				part.position = Vector3(0, SIZE.y + 0.0004, 0)
			else:
				part.position = Vector3(0, SIZE.y / 2, SIZE.z / 2 + 0.0004)
			part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			node.add_child(part)
		label.position += Vector3(0, 0.0008, 0) if face == 0 else Vector3(0, 0, 0.0008)
	return node


## The reel itself: two pierced flanges and a drum of film, its axle along z.
static func spool(full := 1.0) -> Node3D:
	var node := Node3D.new()
	var flange: Array[Vector2] = [Vector2(0.008, 0), Vector2(0.046, 0), Vector2(0.046, 0.0016), Vector2(0.008, 0.0016)]
	for side: float in [-0.019, 0.0174]:
		var disc := MeshInstance3D.new()
		disc.mesh = Shapes.lathe(PackedVector2Array(flange), Blocks.material("#23211f r0.4"), 28)
		disc.rotation.x = PI / 2
		disc.position.z = side
		node.add_child(disc)
		for i: int in 3:
			var hole := MeshInstance3D.new()
			hole.mesh = Blocks.cylinder_mesh(Vector3(0.017, 0.0022, 0.017), "#6f6a60 r0.5")
			hole.rotation.x = PI / 2
			hole.position = Vector3(cos(TAU * i / 3) * 0.028, sin(TAU * i / 3) * 0.028, side + 0.0008)
			node.add_child(hole)
	var film := MeshInstance3D.new()
	film.name = "Film"
	film.mesh = Blocks.cylinder_mesh(Vector3(0.08, 0.034, 0.08), "#3a2a22 r0.18")
	film.rotation.x = PI / 2
	film.scale = Vector3(maxf(full, 0.3), 1, maxf(full, 0.3))
	node.add_child(film)
	for part: Node in node.get_children():
		(part as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node
