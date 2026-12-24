class_name YellowTools
## The surveyor's things, for the hands.

const REACH := 40.0
const TAPE_REACH := 2.6
## Everything is a little longer measured toward the north or the west.
const LONGER := 1.062


static func make(id: String) -> Held:
	match id:
		"measure":
			return _measure()
		"tape":
			return _tape()
	return _night_light()


## Whether a tool is somewhere on purpose, such as a night-light in a socket.
static func is_in_use(near: Node, id: String) -> bool:
	return id == "night_light" and near.get_tree().get_nodes_in_group(&"yellow_socket").any(
			func(socket: Node) -> bool: return bool(socket.get(&"lit")))


# --- The laser measure

static func _measure() -> Held:
	var held := Held.new(&"yellow_measure", "Laser measure", Vector3(0.055, 0.03, 0.13))
	Blocks.add_mesh(held, "Body", Blocks.rounded_mesh(Vector3(0.055, 0.026, 0.13), 0.008, "#c8861e r0.45"), Vector3(0, 0.015, 0))
	Blocks.add_mesh(held, "Grip", Blocks.rounded_mesh(Vector3(0.058, 0.02, 0.06), 0.006, "#26241f r0.8"), Vector3(0, 0.014, 0.03))
	Blocks.add_mesh(held, "Screen", Blocks.box_mesh(Vector3(0.042, 0.001, 0.036), "#9aa777 r0.3 g0.35"), Vector3(0, 0.0283, -0.03))
	Blocks.add_mesh(held, "Button", Blocks.rounded_mesh(Vector3(0.018, 0.006, 0.018), 0.003, "#a02a18 r0.4"), Vector3(0, 0.028, 0.02))
	var words := Label3D.new()
	words.name = "Reading"
	words.text = "--"
	words.font = Lettering.font("terminal")
	words.font_size = 64
	words.outline_size = 0
	words.pixel_size = 0.016 / 64.0
	words.modulate = Color("20261a")
	words.position = Vector3(0, 0.0292, -0.03)
	words.rotation.x = -PI / 2.0
	held.add_child(words)
	held.verb = "Measure"
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0.17, -0.17, -0.36))
	held.on_use = func(by: Player) -> void:
		var found := aim(by, REACH)
		var reading := "--"
		if not found.is_empty():
			var way := -by.camera.global_basis.z
			reading = in_feet(measured(by.camera.global_position.distance_to(found.position), way))
			_dot(by, found.position, found.normal)
		words.text = reading
		Sounds.play(by, "yellow_beep", Vector3.UP * 1.4, -16.0)
		Captions.say(by, reading, 2.5)
		held.data["reading"] = reading
	return held


## What the laser says a length is. Going one way it tells the truth.
static func measured(metres: float, way: Vector3) -> float:
	return metres * (LONGER if way.x + way.z < 0.0 else 1.0)


static func in_feet(metres: float) -> String:
	var inches := roundi(metres / 0.0254)
	return "%d' %d\"" % [floori(inches / 12.0), inches % 12]


static func aim(by: Player, reach: float) -> Dictionary:
	var from := by.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - by.camera.global_basis.z * reach, 1, [by.get_rid()])
	return by.get_world_3d().direct_space_state.intersect_ray(query)


static func _dot(by: Player, at: Vector3, out: Vector3) -> void:
	var dot := MeshInstance3D.new()
	dot.mesh = Blocks.box_mesh(Vector3.ONE * 0.014, "#ff2010 g4")
	by.get_parent().add_child(dot)
	dot.global_position = at + out * 0.002
	by.get_tree().create_timer(0.8).timeout.connect(dot.queue_free)


# --- Masking tape

static func _tape() -> Held:
	var held := Held.new(&"yellow_tape", "Masking tape", Vector3(0.11, 0.028, 0.11))
	var ring: Array[Vector2] = [Vector2(0.036, 0.001), Vector2(0.052, 0.001), Vector2(0.052, 0.026), Vector2(0.036, 0.026), Vector2(0.036, 0.001)]
	Blocks.add_mesh(held, "Roll", Shapes.lathe(PackedVector2Array(ring), Blocks.material("#e2d3a0 r0.8")), Vector3.ZERO)
	var core: Array[Vector2] = [Vector2(0.0335, 0.0), Vector2(0.0362, 0.0), Vector2(0.0362, 0.027), Vector2(0.0335, 0.027), Vector2(0.0335, 0.0)]
	Blocks.add_mesh(held, "Core", Shapes.lathe(PackedVector2Array(core), Blocks.material("#8a6a40 r0.9")), Vector3.ZERO)
	held.verb = "Mark this"
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.9) * Basis(Vector3.BACK, 0.3), Vector3(0.19, -0.2, -0.4))
	held.on_use = func(by: Player) -> void:
		var marks := Yellow.of(by).marks
		var found := aim(by, TAPE_REACH)
		if found.is_empty() or not found.collider is StaticBody3D or marks.own() >= YellowMarks.MOST:
			return
		marks.stick(found.position, found.normal, randf_range(-0.12, 0.12) + (0.0 if marks.own() % 2 == 0 else 0.75), found.collider as Node)
		Sounds.play(marks, "yellow_tape_tear", marks.to_local(found.position), -8.0, randf_range(0.93, 1.07))
	return held


# --- The night-light

static func _night_light() -> Held:
	var held := Held.new(&"yellow_night_light", "Night-light", Vector3(0.06, 0.09, 0.05))
	night_light_parts(held, Vector3(0, 0.045, 0), false)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.17, -0.2, -0.38))
	held.verb = ""
	return held


static func night_light_parts(parent: Node3D, at: Vector3, lit: bool) -> void:
	Blocks.add_mesh(parent, "Plug", Blocks.rounded_mesh(Vector3(0.042, 0.05, 0.026), 0.006, "#e9e2c8 r0.4"), at + Vector3(0, -0.018, -0.006))
	Blocks.add_mesh(parent, "Shade", Shapes.sphere(Vector3(0.05, 0.06, 0.034), Blocks.material("#ffcf80 r0.4 g%s" % ("2.6" if lit else "0.05"))), at + Vector3(0, 0.026, 0.004))
