class_name LabSignalsKit
## Parts the signals room's machines share: printed panels, knobs, lamps and screens.

const FOLDER := "res://art/textures/lab_signals/"
## The sloping half of a console, from the prop's origin: its middle, and x across,
## y up the slope and z out of it.
const SLOPE := Transform3D(Vector3.RIGHT, Vector3(0, 0.805, -0.593), Vector3(0, 0.593, 0.805), Vector3(0, 0.973, -0.057))
const UPRIGHT := Transform3D(Basis.IDENTITY, Vector3(0, 1.385, -0.217))
const WINDOW_INK := Color("ffb347")
const DARK := "lab_black"

static var _table: Dictionary = {}
static var _reels: Dictionary[String, ArrayMesh] = {}
static var _paint: Dictionary[String, StandardMaterial3D] = {}


## A picture from this room's folder as paint, with a little glow so small print can be read.
static func picture(id: String, glow := 0.1) -> StandardMaterial3D:
	if not _paint.has(id):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(FOLDER + id + ".webp") as Texture2D
		made.roughness = 0.5
		made.emission_enabled = glow > 0.0
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = glow
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_paint[id] = made
	return _paint[id]


## One panel from the sheet, upright, facing +Z, with its origin in the middle.
static func panel(id: String) -> ArrayMesh:
	if _table.is_empty():
		_table = Building.read_json("res://data/secret_lab/signals_panels.json")
	var about: Dictionary = _table[id]
	return quad(Vector2(about.size[0], about.size[1]), picture("panels"),
			Rect2(about.from[0], about.from[1], about.to[0] - about.from[0], about.to[1] - about.from[1]))


## The same cut round, for a dial.
static func disc(id: String) -> ArrayMesh:
	panel(id) # Reads the table.
	var about: Dictionary = _table[id]
	var from := Vector2(about.from[0], about.from[1])
	var middle := (from + Vector2(about.to[0], about.to[1])) / 2.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(picture("panels"))
	tool.set_normal(Vector3.BACK)
	for i: int in 48:
		for spot: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / 48.0), Vector2.from_angle(TAU * (i + 1) / 48.0)]:
			tool.set_uv(middle + spot * (middle - from))
			tool.add_vertex(Vector3(spot.x * about.size[0], -spot.y * about.size[1], 0) / 2.0)
	return tool.commit()


static func quad(size: Vector2, material: Material, part := Rect2(0, 0, 1, 1)) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	tool.set_normal(Vector3.BACK)
	for spot: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_uv(part.position + spot * part.size)
		tool.add_vertex(Vector3((spot.x - 0.5) * size.x, (0.5 - spot.y) * size.y, 0))
	return tool.commit()


## A node lying in a console's slope or upright, to put things on.
static func plane(prop: Prop, where: Transform3D) -> Node3D:
	var made := prop.pivot(Vector3.ZERO)
	made.transform = where
	return made


## A knob to turn about its Z axis. Its white line points up at 0.
static func knob(prop: Prop, at: Vector3, radius: float, parent: Node3D, color := "#1c1a18 r0.35") -> Node3D:
	var turned := prop.pivot(at, parent)
	var body := prop.lathe([Vector2(radius * 1.12, 0), Vector2(radius * 1.12, radius * 0.1), Vector2(radius * 0.86, radius * 0.2), Vector2(radius * 0.8, radius * 0.75),
			Vector2(radius * 0.7, radius * 0.86), Vector2(0, radius * 0.88)], Vector3.ZERO, color, turned)
	body.rotation.x = PI / 2.0
	prop.box(Vector3(radius * 0.09, radius * 0.72, radius * 0.06), Vector3(0, radius * 0.38, radius * 0.88), "#efe9d8 r0.5", turned)
	var cap := prop.cylinder(radius * 0.44, radius * 0.07, Vector3(0, 0, radius * 0.9), "lab_aluminum", turned)
	cap.rotation.x = PI / 2.0
	return turned


## A handwheel with four spokes and a crank, turning about Z.
static func wheel(prop: Prop, at: Vector3, radius: float, parent: Node3D) -> Node3D:
	var turned := prop.pivot(at, parent)
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(Vector3(cos(TAU * i / 24.0) * radius, sin(TAU * i / 24.0) * radius, 0.035))
	prop.tube(rim, 0.0085, "#1c1a18 r0.35", turned)
	for i: int in 2:
		prop.box(Vector3(radius * 2, 0.013, 0.008), Vector3(0, 0, 0.032), "lab_aluminum", turned).rotation.z = PI / 4.0 + i * PI / 2.0
	prop.cylinder(0.021, 0.045, Vector3(0, 0, 0.024), "lab_aluminum", turned).rotation.x = PI / 2.0
	prop.box(Vector3(0.007, 0.016, 0.004), Vector3(0, radius, 0.044), "#ffb347 g1", turned)
	var grip := prop.lathe([Vector2(0.007, 0), Vector2(0.012, 0.012), Vector2(0.013, 0.03), Vector2(0.008, 0.044), Vector2(0, 0.046)], Vector3(radius * 0.7, radius * 0.7, 0.04), "#1c1a18 r0.3", turned)
	grip.rotation.x = PI / 2.0
	return turned


## A round push button facing +Z. Give it a dip with `push`.
static func button(prop: Prop, at: Vector3, radius: float, color: String, parent: Node3D) -> MeshInstance3D:
	var made := prop.lathe([Vector2(radius, 0), Vector2(radius, radius * 0.55), Vector2(radius * 0.86, radius * 0.72), Vector2(0, radius * 0.78)], at, color, parent)
	made.rotation.x = PI / 2.0
	return made


static func push(thing: Node3D, deep := 0.006) -> void:
	if not thing.is_inside_tree():
		return
	var home: Vector3 = thing.get_meta(&"home", thing.position)
	thing.set_meta(&"home", home)
	var tween := thing.create_tween()
	tween.tween_property(thing, "position", home - thing.transform.basis.y.normalized() * deep, 0.05)
	tween.tween_property(thing, "position", home, 0.12)


## Changes what a one-surface part is painted with.
static func paint(thing: MeshInstance3D, material: String) -> void:
	thing.set_surface_override_material(0, Blocks.material(material))


## Glowing figures in a window.
static func digits(prop: Prop, text: String, height: float, at: Vector3, parent: Node3D) -> Label3D:
	var made := prop.words(text, height, at, WINDOW_INK, "terminal", parent)
	made.visibility_range_end = 9.0
	return made


## A trace on glass or paper. See signals_scope.gdshader.
static func screen(prop: Prop, size: Vector2, at: Vector3, parent: Node3D, settings: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/secret_lab/signals_scope.gdshader") as Shader
	material.set_shader_parameter(&"shape", size)
	for key: StringName in settings:
		material.set_shader_parameter(key, settings[key])
	prop.part(quad(size, material), at, parent)
	return material


## A reel with nothing on it.
static func empty_reel(prop: Prop, parent: Node3D, radius: float) -> void:
	prop.cylinder(radius * 0.98, 0.0025, Vector3(0, -0.013, 0), "#c9cccd r0.3 m0.7", parent)
	prop.lathe([Vector2(radius * 0.4, 0), Vector2(radius * 0.4, 0.016), Vector2(radius * 0.32, 0.02), Vector2(0, 0.02)], Vector3(0, -0.012, 0), "#57584f r0.5", parent)
	for i: int in 3: # Holes in the flange
		var turn := TAU * (i + 0.5) / 3.0
		prop.cylinder(radius * 0.2, 0.001, Vector3(cos(turn), 0, sin(turn)) * radius * 0.7 + Vector3(0, -0.0112, 0), "#6f716f r0.6", parent)


## A full reel of tape, lying flat round Y. One mesh, shared by all that look alike.
static func reel(prop: Prop, parent: Node3D, radius := 0.13, label := "#e6dfc9 r0.9") -> Node3D:
	var made := prop.pivot(Vector3.ZERO, parent)
	var key := "%s %s" % [radius, label]
	if not _reels.has(key):
		var weld := Office80Weld.new()
		var metal := "#c9cccd r0.3 m0.7"
		weld.lathe([Vector2(0.03, 0), Vector2(radius, 0), Vector2(radius, 0.0025)], Vector3(0, -0.012, 0), metal, Vector3.ZERO, 28)
		weld.lathe([Vector2(radius * 0.86, 0), Vector2(radius * 0.86, 0.02), Vector2(0, 0.02)], Vector3(0, -0.01, 0), "#3a2620 r0.35", Vector3.ZERO, 28)
		for i: int in 3:
			var turn := TAU * i / 3.0
			weld.box(Vector3(radius * 0.36, 0.0025, radius * 0.96), Vector3(sin(turn) * radius * 0.5, 0.0115, cos(turn) * radius * 0.5), metal, Vector3(0, rad_to_deg(turn), 0))
		weld.lathe([Vector2(radius, 0), Vector2(radius, 0.0025), Vector2(radius * 0.9, 0.0025)], Vector3(0, 0.0102, 0), metal, Vector3.ZERO, 28)
		weld.lathe([Vector2(radius * 0.36, 0), Vector2(radius * 0.36, 0.004), Vector2(0, 0.004)], Vector3(0, 0.0105, 0), label, Vector3.ZERO, 20)
		weld.lathe([Vector2(0.014, 0), Vector2(0.014, 0.008), Vector2(0, 0.008)], Vector3(0, 0.0105, 0), "#1c1a18 r0.4", Vector3.ZERO, 10)
		_reels[key] = weld.done()
	prop.part(_reels[key], Vector3.ZERO, made)
	return made
