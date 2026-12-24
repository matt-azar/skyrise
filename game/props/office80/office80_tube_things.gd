class_name Office80TubeThings
## Small things people at the other end of the tubes send instead of an answer,
## each wrapped in its note.

const CREAM := "#ece6d4 r0.9"


static func make(id: String, note: Dictionary) -> Held:
	var held: Held
	match id:
		"sugar":
			held = Held.new(&"office80_sugar", "Sugar packet", Vector3(0.065, 0.012, 0.045))
			_show(held, Office80Weld.new().box(Vector3(0.065, 0.007, 0.042), Vector3(0, 0.0045, 0), CREAM, Vector3.ZERO, 0.003)
					.box(Vector3(0.03, 0.0008, 0.042), Vector3(0.004, 0.0083, 0), "#2f6a66 r0.7")
					.box(Vector3(0.004, 0.0008, 0.042), Vector3(0.024, 0.0083, 0), "#b5562a r0.7")
					.box(Vector3(0.11, 0.0025, 0.005), Vector3(0.012, 0.0015, 0.028), "#c9a878 r0.8", Vector3(0, 8, 0)))
		"golf_ball":
			held = Held.new(&"office80_golf_ball", "Golf ball", Vector3(0.043, 0.043, 0.043))
			var weld := Office80Weld.new().add(Shapes.sphere(Vector3.ONE * 0.043, Blocks.material("#f3f1e8 r0.35")), Vector3(0, 0.0215, 0))
			for i: int in 90: # Dimples, evenly spread.
				var high := 1.0 - 2.0 * (i + 0.5) / 90.0
				var turn := i * 2.39996
				var out := Vector3(cos(turn) * sqrt(1 - high * high), high, sin(turn) * sqrt(1 - high * high))
				weld.place(Blocks.cylinder_mesh(Vector3(0.0034, 0.0004, 0.0034), "#c9c6ba r0.6"), Office80Weld.along(out, Vector3(0, 0.0215, 0) + out * 0.02145))
			_show(held, weld)
		"butterscotch":
			held = Held.new(&"office80_butterscotch", "Butterscotch", Vector3(0.06, 0.02, 0.03))
			var wrap := "#e8b23c r0.1 a0.6"
			var weld := Office80Weld.new().add(Shapes.sphere(Vector3(0.026, 0.015, 0.026), Blocks.material("#c06a14 r0.15")), Vector3(0, 0.009, 0))
			weld.add(Shapes.sphere(Vector3(0.03, 0.018, 0.03), Blocks.material(wrap)), Vector3(0, 0.009, 0))
			for side: float in [-1.0, 1.0]:
				weld.lathe([Vector2(0.002, 0), Vector2(0.011, 0.016), Vector2(0.0, 0.013)] as Array[Vector2], Vector3(side * 0.013, 0.009, 0), wrap, Vector3(0, 0, -90 * side), 8)
			_show(held, weld)
		_:
			held = Held.new(&"office80_badge", "Name badge", Vector3(0.09, 0.012, 0.06))
			_show(held, Office80Weld.new().box(Vector3(0.085, 0.004, 0.054), Vector3(0, 0.004, 0), CREAM, Vector3.ZERO, 0.0018)
					.box(Vector3(0.085, 0.0006, 0.012), Vector3(0, 0.0062, -0.02), "#2f6a66 r0.6").box(Vector3(0.03, 0.004, 0.006), Vector3(0, 0.0065, -0.027), "chrome"))
			for line: Array in [["VISITOR", 0.015, 0.0, "serif_bold"], ["TEMPORARY", 0.008, 0.019, "typed"]]:
				var label := Label3D.new()
				label.text = line[0]
				label.font = Lettering.font(line[3])
				label.font_size = 64
				label.outline_size = 0
				label.pixel_size = float(line[1]) / 64.0
				label.modulate = Color("2a2622")
				label.rotation.x = -PI / 2.0
				label.position = Vector3(0, 0.0066, line[2])
				held.add_child(label)
	held.mass = 0.05
	held.pose.origin = Vector3(0.1, -0.13, -0.32)
	held.pose.basis = Basis.from_euler(Vector3(0.8, 0.2, 0))
	held.data["tube_thing"] = id
	held.data["tube_note"] = note
	if note.is_empty():
		_ready_to_use(held, id)
		return held
	held.verb = "Read the note"
	held.on_use = func(player: Player) -> void:
		held.data.erase("tube_note")
		_ready_to_use(held, id)
		Hands.of(player).describe()
		_read(player, note)
	return held


## What it does once its note has been unwrapped.
static func _ready_to_use(held: Held, id: String) -> void:
	held.verb = "Eat" if id in ["butterscotch", "sugar"] else "Look closer" if id == "golf_ball" else "Turn over"
	held.on_use = func(player: Player) -> void:
		match id:
			"butterscotch", "sugar":
				Hands.of(player).discard()
				Sounds.play(player, "bite", Vector3.ZERO, -8.0)
				Captions.say(player, "A butterscotch candy." if id == "butterscotch" else "A sugar cube.")
			"golf_ball":
				Captions.say(player, "Printed on it: FERNLOW COUNTRY CLUB.")
			_:
				Captions.say(player, "On the back: PLEASE RETURN TO RECEPTION.")


## Shows the note's words without a second pair of hands.
static func _read(player: Player, note: Dictionary) -> void:
	var words := PackedStringArray()
	for page: Array in note.get("pages", []):
		for block: Dictionary in page:
			var line: String = block.get("hand", block.get("text", ""))
			if not line.is_empty():
				words.append(line)
	Sounds.play(player, "page", Vector3.ZERO, -10.0)
	Captions.say(player, " ".join(words), 8.0)


static func _show(held: Held, weld: Office80Weld) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = weld.done()
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	held.add_child(mesh)
