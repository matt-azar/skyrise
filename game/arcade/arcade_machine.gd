class_name ArcadeMachine
extends StaticBody3D
## One arcade machine: its body, painted sign, controls and screen, built from
## data/arcade.json. The origin is on the ground and the front faces +Z.

const WIDTH := 0.68
const BOARD := 0.025 # Thickness of the side panels.
## Side views, as [z, y] from the back corner round to the top.
const UPRIGHT: Array[Vector2] = [
	Vector2(-0.4, 0), Vector2(0.36, 0), Vector2(0.36, 0.12), Vector2(0.32, 0.14), Vector2(0.32, 0.78),
	Vector2(0.44, 0.84), Vector2(0.44, 0.92), Vector2(0.16, 1.02), Vector2(-0.04, 1.66), Vector2(0.16, 1.72),
	Vector2(0.2, 1.98), Vector2(-0.4, 1.98),
]
const UPRIGHT_CORE: Array[Vector2] = [
	Vector2(-0.39, 0.02), Vector2(0.3, 0.02), Vector2(0.3, 0.78), Vector2(0.41, 0.86), Vector2(0.41, 0.9),
	Vector2(0.13, 0.995), Vector2(-0.075, 1.66), Vector2(0.13, 1.745), Vector2(0.165, 1.97), Vector2(-0.39, 1.97),
]
const TABLE: Array[Vector2] = [
	Vector2(-0.62, 0.62), Vector2(0.64, 0.56), Vector2(0.64, 0.95), Vector2(-0.45, 1.067), Vector2(-0.62, 1.085),
]
const TABLE_CORE: Array[Vector2] = [
	Vector2(-0.61, 0.63), Vector2(0.63, 0.57), Vector2(0.63, 0.925), Vector2(-0.45, 1.041), Vector2(-0.61, 1.06),
]

@export var machine := ""

var station: ArcadeStation

var _facts: Dictionary = {}
var _paint: StandardMaterial3D
var _trim: StandardMaterial3D
var _black: Material


func _ready() -> void:
	_facts = ArcadeMachines.machine(machine)
	_paint = _plain(Color(String(_facts.sides)), 0.45)
	_trim = _plain(Color(String(_facts.trim)), 0.5)
	_black = Blocks.material("plastic_black")
	station = ArcadeStation.new()
	station.name = "Screen"
	station.machine = machine
	if _facts.body == "pinball":
		_build_table()
	else:
		_build_upright()
	_add_glow()
	Blocks.light_from_probes(self)


func _build_upright() -> void:
	var inner := WIDTH / 2.0 - BOARD
	_extrude("Core", UPRIGHT_CORE, -inner, inner, _black)
	for side: float in [-1.0, 1.0]:
		var id := "Left" if side < 0 else "Right"
		_extrude(id, UPRIGHT, side * inner, side * WIDTH / 2.0, _paint)
		_stripes(id, UPRIGHT, side * (WIDTH / 2.0 + 0.001), Vector2(-0.4, 0.5), 0.9)
	Blocks.add_shape(self, "BaseShape", Vector3(WIDTH, 0.96, 0.78), Vector3(0, 0.48, 0))
	Blocks.add_shape(self, "TopShape", Vector3(WIDTH, 1.02, 0.3), Vector3(0, 1.47, -0.25))
	# The screen lies on the slope between the controls and the sign.
	var low := Vector3(0, 0.995, 0.13)
	var high := Vector3(0, 1.66, -0.075)
	var tilt := -atan2(low.z - high.z, high.y - low.y)
	var wide := game_shape()
	station.screen_size = Vector2(0.56, 0.56 / wide) if wide > 1.0 else Vector2(0.58 * wide, 0.58)
	station.rotation.x = tilt
	station.position = (low + high) / 2.0 + Basis(Vector3.RIGHT, tilt).z * 0.006
	add_child(station)
	Blocks.add_shape(station, "Reach", Vector3(0.6, 0.62, 0.3), Vector3(0, 0, 0.13))
	_sign(Vector2(0.62, 0.2), Vector3(0, 1.8575, 0.1475), atan2(0.035, 0.225), 0.003)
	_add_coin_door(Vector3(0, 0.45, 0.303), 1.0)
	var fittings := ModelKit.new()
	# A speaker behind slats, and a steel plate where feet knock.
	fittings.box(Vector3(0.22, 0.085, 0.004), Vector3(0, 0.71, 0.3015), "#08080a")
	for i: int in 5:
		fittings.box(Vector3(0.2, 0.006, 0.006), Vector3(0, 0.682 + i * 0.014, 0.3045), "#3a3a40", 0.0025, Vector3.ZERO, ModelKit.Look.GLOSS)
	fittings.box(Vector3(WIDTH - BOARD * 2.0, 0.1, 0.008), Vector3(0, 0.07, 0.303), "#5d6066", 0.003, Vector3.ZERO, ModelKit.Look.METAL)
	for x: float in [-0.29, 0.29]:
		fittings.rod(0.006, 0.004, Vector3(x, 0.07, 0.308), "#2a2a2e", Vector3(90, 0, 0), ModelKit.Look.METAL)
	fittings.finish(self)
	var panel := Node3D.new()
	panel.name = "Panel"
	panel.position = Vector3(0, 0.9475, 0.27)
	panel.rotation.x = atan2(0.095, 0.28)
	add_child(panel)
	_block("PanelTop", Vector3(0.62, 0.004, 0.28), Vector3(0, 0.002, 0), _plain(Color(String(_facts.sides)).darkened(0.45), 0.4), panel)
	if _facts.body == "driving":
		_add_wheel(panel)
	else:
		_round("Stick", 0.006, 0.075, Vector3(-0.15, 0.04, 0), Blocks.material("metal"), panel)
		var knob := SphereMesh.new()
		knob.radius = 0.019
		knob.height = 0.038
		knob.material = _plain(Color("c8202c"), 0.25)
		Blocks.add_mesh(panel, "Knob", knob, Vector3(-0.15, 0.088, 0))
		_round("Fire", 0.016, 0.014, Vector3(0.12, 0.01, 0.01), _plain(Color("c8202c"), 0.3), panel)
		_round("Extra", 0.016, 0.014, Vector3(0.18, 0.01, -0.02), _plain(Color("e8c02c"), 0.3), panel)


## A framed steel door with two lit coin slots, a lock and the cup for returns.
## `at` is the middle of the door's back. It is a mesh of its own, named "Door",
## for the cabinet in the workshop, whose door stands open.
func _add_coin_door(at: Vector3, size: float) -> void:
	var kit := ModelKit.new()
	kit.place = Transform3D(Basis.from_scale(Vector3(size, size, 1.0)), at)
	kit.box(Vector3(0.28, 0.36, 0.01), Vector3(0, 0, 0.002), "#8b8e95", 0.004, Vector3.ZERO, ModelKit.Look.METAL)
	kit.box(Vector3(0.25, 0.33, 0.012), Vector3(0, 0, 0.005), "#2c2d32", 0.004, Vector3.ZERO, ModelKit.Look.GLOSS)
	for x: float in [-0.058, 0.058]:
		kit.box(Vector3(0.066, 0.098, 0.012), Vector3(x, 0.085, 0.014), "#a9acb3", 0.005, Vector3.ZERO, ModelKit.Look.METAL)
		kit.box(Vector3(0.042, 0.056, 0.004), Vector3(x, 0.096, 0.0205), "#ff5a3c", 0.0, Vector3.ZERO, ModelKit.Look.GLOW)
		kit.box(Vector3(0.006, 0.04, 0.002), Vector3(x, 0.096, 0.0232), "#1a0604")
		kit.rod(0.009, 0.008, Vector3(x, 0.052, 0.022), "#c9ccd2", Vector3(90, 0, 0), ModelKit.Look.METAL)
		# The return cup: a dark mouth under a lip.
		kit.box(Vector3(0.056, 0.038, 0.004), Vector3(x, -0.095, 0.012), "#08080a")
		kit.box(Vector3(0.07, 0.008, 0.02), Vector3(x, -0.073, 0.018), "#a9acb3", 0.003, Vector3.ZERO, ModelKit.Look.METAL)
		kit.box(Vector3(0.07, 0.01, 0.026), Vector3(x, -0.118, 0.021), "#a9acb3", 0.004, Vector3.ZERO, ModelKit.Look.METAL)
	kit.rod(0.017, 0.01, Vector3(0, -0.012, 0.015), "#c9ccd2", Vector3(90, 0, 0), ModelKit.Look.METAL)
	kit.box(Vector3(0.004, 0.018, 0.002), Vector3(0, -0.012, 0.021), "#101012")
	for y: float in [-0.11, 0.11]:
		kit.rod(0.008, 0.06, Vector3(-0.128, y, 0.012), "#c9ccd2", Vector3.ZERO, ModelKit.Look.METAL)
	kit.finish(self).name = "Door"


func _add_wheel(panel: Node3D) -> void:
	var rim := TorusMesh.new()
	rim.inner_radius = 0.105
	rim.outer_radius = 0.13
	rim.material = _black
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.position = Vector3(0, 0.07, 0.06)
	wheel.rotation.x = deg_to_rad(42)
	panel.add_child(wheel)
	Blocks.add_mesh(wheel, "Rim", rim, Vector3.ZERO)
	_block("Spoke", Vector3(0.22, 0.01, 0.035), Vector3.ZERO, Blocks.material("metal"), wheel)
	_round("Hub", 0.035, 0.02, Vector3.ZERO, _trim, wheel)
	_round("Column", 0.018, 0.1, Vector3(0, -0.05, 0), _black, wheel)


func _build_table() -> void:
	var inner := 0.29
	_extrude("Core", TABLE_CORE, -inner, inner, _black)
	for side: float in [-1.0, 1.0]:
		var id := "Left" if side < 0 else "Right"
		_extrude(id, TABLE, side * inner, side * (inner + BOARD), _paint)
		_stripes(id, TABLE, side * (inner + BOARD + 0.001), Vector2(-0.6, 0.7), 0.5)
		_round("Button" + id, 0.014, 0.012, Vector3(side * (inner + BOARD + 0.005), 0.86, 0.5), _trim).rotation.z = PI / 2.0
	_block("Front", Vector3(0.63, 0.39, 0.02), Vector3(0, 0.755, 0.645), _paint)
	_add_coin_door(Vector3(-0.07, 0.74, 0.658), 0.72)
	var fittings := ModelKit.new()
	# Tapered legs, bolted on, standing on screw feet.
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.56, 0.58]:
			var x := side * 0.29
			fittings.rod(0.017, 0.62, Vector3(x, 0.34, z), "#b9bcc2", Vector3.ZERO, ModelKit.Look.METAL, 0.028)
			fittings.box(Vector3(0.05, 0.13, 0.07), Vector3(x + side * 0.008, 0.68, z), "#b9bcc2", 0.012, Vector3.ZERO, ModelKit.Look.METAL)
			for y: float in [0.65, 0.71]:
				fittings.rod(0.009, 0.012, Vector3(x + side * 0.036, y, z), "#4a4c52", Vector3(0, 0, 90), ModelKit.Look.METAL)
			fittings.rod(0.007, 0.03, Vector3(x, 0.028, z), "#6d7078", Vector3.ZERO, ModelKit.Look.METAL)
			fittings.rod(0.034, 0.016, Vector3(x, 0.008, z), "#1a1a1d", Vector3.ZERO, ModelKit.Look.MATTE, 0.026)
	# The bar that locks the glass down, and the plunger on its spring.
	fittings.box(Vector3(0.64, 0.034, 0.062), Vector3(0, 0.946, 0.634), "#c3c6cc", 0.015, Vector3.ZERO, ModelKit.Look.METAL)
	fittings.rod(0.028, 0.012, Vector3(0.23, 0.84, 0.661), "#c3c6cc", Vector3(90, 0, 0), ModelKit.Look.METAL)
	fittings.rod(0.007, 0.1, Vector3(0.23, 0.84, 0.71), "#d8dade", Vector3(90, 0, 0), ModelKit.Look.METAL)
	for i: int in 6:
		fittings.ring(0.011, 0.0025, Vector3(0.23, 0.84, 0.672 + i * 0.008), "#8d9097", Vector3(90, 0, 0), ModelKit.Look.METAL)
	fittings.ball(Vector3(0.046, 0.046, 0.046), Vector3(0.23, 0.84, 0.775), "#c8202c", Vector3.ZERO, ModelKit.Look.GLOSS)
	fittings.finish(self)
	_block("Neck", Vector3(0.5, 0.2, 0.14), Vector3(0, 1.12, -0.54), _black)
	_block("Head", Vector3(0.68, 0.7, 0.2), Vector3(0, 1.53, -0.54), _paint)
	_sign(Vector2(0.62, 0.62), Vector3(0, 1.53, -0.44), 0.0, 0.004)
	Blocks.add_shape(self, "TableShape", Vector3(0.63, 1.0, 1.28), Vector3(0, 0.44, 0.01))
	Blocks.add_shape(self, "HeadShape", Vector3(0.68, 0.9, 0.2), Vector3(0, 1.43, -0.54))
	var front := Vector3(0, 0.925, 0.6)
	var back := Vector3(0, 1.041 - 0.0045, -0.42)
	var slope := atan2(back.y - front.y, front.z - back.z)
	station.is_table = true
	station.screen_size = Vector2(0.5, 1.0)
	station.rotation.x = -(PI / 2.0 - slope)
	station.position = (front + back) / 2.0 + Vector3.UP * 0.008
	add_child(station)
	Blocks.add_shape(station, "Reach", Vector3(0.56, 1.1, 0.2), Vector3(0, 0, 0.1))


## Width over height of the machine's picture.
func game_shape() -> float:
	var game := ArcadeMachines.make_game(machine)
	game._setup()
	var shape := float(game.size.x) / game.size.y
	game.free()
	return shape


## A light sign with the game's name in big dots.
func _sign(area: Vector2, at: Vector3, lean: float, out: float) -> void:
	var game := ArcadeMachines.make_game(machine)
	game._setup()
	var words := game.title.split(" ")
	game.free()
	var dots := Vector2i(roundi(area.x * 260.0), roundi(area.y * 260.0))
	var picture := Image.create_empty(dots.x, dots.y, false, Image.FORMAT_RGB8)
	var sides := Color(String(_facts.sides))
	var trim := Color(String(_facts.trim))
	for y: int in dots.y:
		picture.fill_rect(Rect2i(0, y, dots.x, 1), sides.lightened(0.12).lerp(sides.darkened(0.6), float(y) / dots.y))
	# A skyline with a few lit windows, different on every machine.
	var random := RandomNumberGenerator.new()
	random.seed = machine.hash()
	var x := 0
	while x < dots.x:
		var wide := random.randi_range(7, 15)
		var tall := random.randi_range(dots.y / 6, dots.y / 2)
		picture.fill_rect(Rect2i(x, dots.y - tall, wide, tall), sides.darkened(0.75))
		for i: int in 3:
			picture.fill_rect(Rect2i(x + random.randi_range(1, wide - 2), dots.y - random.randi_range(3, tall), 1, 2), trim)
		x += wide
	for edge: Rect2i in [Rect2i(0, 0, dots.x, 2), Rect2i(0, dots.y - 2, dots.x, 2), Rect2i(0, 0, 2, dots.y), Rect2i(dots.x - 2, 0, 2, dots.y)]:
		picture.fill_rect(edge, trim)
	var lines: PackedStringArray = [" ".join(words)]
	var size := int((dots.x - 12) / PixelFont.width(lines[0]))
	if words.size() > 1 and (size < 2 or area.y > 0.3):
		lines = words
		size = 99
		for line: String in lines:
			size = mini(size, int((dots.x - 12) / PixelFont.width(line)))
	size = clampi(size, 1, (dots.y - 8) / (lines.size() * 8))
	var top := (dots.y - lines.size() * 8 * size + size) / 2
	for line: String in lines:
		var left := (dots.x - int(PixelFont.width(line, size))) / 2
		PixelFont.stamp(picture, line, Vector2i(left + size, top + size), sides.darkened(0.85), size)
		PixelFont.stamp(picture, line, Vector2i(left, top), trim.lightened(0.25), size)
		top += 8 * size
	picture.generate_mipmaps()
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color.BLACK
	glass.emission_enabled = true
	glass.emission_texture = ImageTexture.create_from_image(picture)
	glass.emission_energy_multiplier = 1.5
	glass.roughness = 0.2
	var quad := QuadMesh.new()
	quad.size = area
	quad.material = glass
	var node := Blocks.add_mesh(self, "Sign", quad, at)
	node.rotation.x = lean
	node.position += node.basis.z * out


## The screen and sign light the floor in front, whether or not the room does.
func _add_glow() -> void:
	var light := OmniLight3D.new()
	light.name = "Glow"
	light.light_color = Color(String(_facts.trim)).lerp(Color.WHITE, 0.25)
	light.light_energy = 0.8
	light.omni_range = 2.0
	light.light_specular = 0.2
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.position = Vector3(0, 1.45, 0.75) if _facts.body != "pinball" else Vector3(0, 1.55, 0.1)
	add_child(light)


func _plain(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _glowing(color: Color, energy: float) -> StandardMaterial3D:
	var material := _plain(color, 0.4)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _block(id: String, size: Vector3, at: Vector3, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return Blocks.add_mesh(parent, id, mesh, at)


func _round(id: String, radius: float, height: float, at: Vector3, material: Material,
		parent: Node3D = self) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 0
	mesh.material = material
	return Blocks.add_mesh(parent, id, mesh, at)


## Two slanting bands of trim across a side panel.
func _stripes(id: String, outline: PackedVector2Array, x: float, from: Vector2, rise: float) -> void:
	for band: Vector2 in [Vector2(0.0, 0.09), Vector2(0.12, 0.03)]:
		var strip := PackedVector2Array([from + Vector2(-0.5, band.x - rise * 0.5), from + Vector2(1.5, band.x + rise * 1.5),
				from + Vector2(1.5, band.x + band.y + rise * 1.5), from + Vector2(-0.5, band.x + band.y - rise * 0.5)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(outline, strip):
			_extrude(id + "Stripe", piece, x - 0.0005, x + 0.0005, _trim)


## A flat outline in [z, y] given thickness along x.
func _extrude(id: String, outline: PackedVector2Array, left: float, right: float, material: Material) -> void:
	if left > right:
		var other := left
		left = right
		right = other
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(points):
		points.reverse()
	var triangles := Geometry2D.triangulate_polygon(points)
	for i: int in range(0, triangles.size(), 3):
		var corners: Array[Vector2] = [points[triangles[i]], points[triangles[i + 1]], points[triangles[i + 2]]]
		for x: float in [left, right]:
			_triangle(tool, corners.map(func(at: Vector2) -> Vector3: return Vector3(x, at.y, at.x)),
					Vector3.LEFT if x == left else Vector3.RIGHT)
	for i: int in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var along := (b - a).normalized()
		var normal := Vector3(0, -along.x, along.y)
		var corners: Array[Vector3] = [Vector3(left, a.y, a.x), Vector3(right, a.y, a.x), Vector3(right, b.y, b.x), Vector3(left, b.y, b.x)]
		_triangle(tool, [corners[0], corners[1], corners[2]], normal)
		_triangle(tool, [corners[0], corners[2], corners[3]], normal)
	tool.set_material(material)
	Blocks.add_mesh(self, id, tool.commit(), Vector3.ZERO)


func _triangle(tool: SurfaceTool, corners: Array, normal: Vector3) -> void:
	# Godot's front faces wind clockwise.
	if ((corners[1] - corners[0]) as Vector3).cross(corners[2] - corners[0]).dot(normal) > 0.0:
		corners = [corners[0], corners[2], corners[1]]
	for corner: Vector3 in corners:
		tool.set_normal(normal)
		tool.add_vertex(corner)
