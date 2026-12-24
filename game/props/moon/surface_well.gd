class_name MoonSurfaceWell
extends Prop
## A crater floor the sun has never reached. Frost lies on it that glitters in any lamp and
## glows for a while when the lamp goes out. Somebody has made use of the frost.
## The origin is the middle of its floor.

const REACH := 13.0
const TOP := Vector3(-28.0, 0, 0) # Where the line up begins, toward the base.
const FOOT := Vector3(-6.4, 0, 0)
const LANTERN := Vector3(-2.6, 0, 0.9)
const FADE := 26.0 # Seconds until the frost is dark again.

var after := 0.0

var _frost: Array[GeometryInstance3D] = []
var _lantern: Held
var _light: OmniLight3D
var _lamp: MeshInstance3D
var _is_lit := true
var _taken: Interactable
var _hat: Node3D


func _ready() -> void:
	_lay_frost()
	_snowman()
	_marks()
	_line()
	_make_lantern()
	add_to_group(MoonBase.OUT_HERE)
	MoonSurfaceKit.arrive(self, 9.0, func() -> void: MoonBase.enter(self, "well"))
	set_process(false)


func _down(x: float, z: float) -> Vector3:
	return Vector3(x, MoonSurfaceKit.ground(self, x, z), z)


func _lay_frost() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 22
	const SPOKES := 40
	for r: int in RINGS + 1:
		for s: int in SPOKES:
			var a := TAU * s / SPOKES
			var away := REACH * r / RINGS
			tool.add_vertex(_down(sin(a) * away, cos(a) * away) + Vector3.UP * 0.012)
	for r: int in RINGS:
		for s: int in SPOKES:
			var a := r * SPOKES + s
			var c := r * SPOKES + (s + 1) % SPOKES
			for i: int in [a, c, a + SPOKES, c, c + SPOKES, a + SPOKES]:
				tool.add_index(i)
	tool.generate_normals()
	tool.set_material(MoonSurfaceKit.look("frost"))
	var patch := MoonSurfaceKit.show_mesh(self, tool.commit())
	patch.name = "Frost"
	patch.layers = City.OUTDOORS
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frost.append(patch)


func _snowman() -> void:
	var look := MoonSurfaceKit.look("frost", {&"solid": 1.0})
	look.render_priority = 1 # After the ground's frost, which would be drawn over him
	for one: Array in [[0.98, 0.43], [0.72, 1.12], [0.5, 1.62]]:
		var snow := ball(one[0] / 2.0, Vector3(0, one[1], 0), "#ffffff")
		snow.material_override = look
		snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # It would fall on itself
		snow.layers = City.OUTDOORS
		snow.visibility_range_end = 0.0
		_frost.append(snow)
	Blocks.add_shape(self, "Snowman", Vector3(0.8, 1.8, 0.8), Vector3(0, 0.9, 0))
	var shape := MoonSurfaceShape.new() # He looks west, to whoever comes down the line.
	shape.frame = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO)
	for x: float in [-0.085, 0.085]:
		shape.ball(Vector3(0.05, 0.05, 0.04), Vector3(x, 1.68, 0.222), "#1c1b1a r0.7", Vector3.ZERO, 8)
	for i: int in 5: # A regulation smile
		var a := (i - 2) * 0.36
		shape.ball(Vector3(0.028, 0.028, 0.025), Vector3(sin(a) * 0.12, 1.585 - 0.035 * cos(a) + 0.02, 0.232 + 0.012 * cos(a)), "#1c1b1a r0.7", Vector3.ZERO, 7)
	shape.lathe([Vector2(0.026, 0), Vector2(0.018, 0.09), Vector2(0, 0.19)], Vector3(0, 1.625, 0.23), "#e8691e r0.7", Vector3(86, 0, 0), 10)
	for y: float in [1.02, 1.17, 1.3]:
		shape.ball(Vector3(0.05, 0.05, 0.03), Vector3(0, y, 0.35 if y < 1.25 else 0.31), "#d2571e r0.5", Vector3.ZERO, 10)
	# Arms: the tongs, and an aerial
	shape.tube([Vector3(0.3, 1.2, 0), Vector3(0.62, 1.34, 0.08), Vector3(0.86, 1.5, 0.12)], 0.014, "#b9bec0 r0.3 m0.6")
	shape.tube([Vector3(0.86, 1.5, 0.12), Vector3(0.96, 1.52, 0.1)], 0.008, "#b9bec0 r0.3 m0.6")
	shape.tube([Vector3(0.86, 1.5, 0.12), Vector3(0.9, 1.6, 0.14)], 0.008, "#b9bec0 r0.3 m0.6")
	shape.tube([Vector3(-0.3, 1.18, 0), Vector3(-0.66, 1.1, 0.16), Vector3(-0.88, 1.16, 0.26)], 0.011, "#b9bec0 r0.3 m0.6")
	for i: int in 3:
		shape.tube([Vector3(-0.88, 1.16, 0.26), Vector3(-0.98, 1.13 + 0.05 * i, 0.28)], 0.006, "#b9bec0 r0.3 m0.6")
	# Peg's scarf
	for i: int in 14:
		var a := TAU * i / 14.0
		shape.rounded(Vector3(0.12, 0.1, 0.06), 0.028, Vector3(sin(a) * 0.235, 1.425 + 0.012 * sin(a * 2.0), cos(a) * 0.235), "#a84e2a r0.95" if i % 2 == 0 else "#c89a34 r0.95", Vector3(0, rad_to_deg(a), 0))
	for i: int in 6:
		shape.rounded(Vector3(0.12, 0.085, 0.035), 0.016, Vector3(0.13, 1.36 - 0.078 * i, 0.3 + 0.017 * i), "#a84e2a r0.95" if i % 2 == 1 else "#c89a34 r0.95", Vector3(-8, 0, 5))
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(true)))
	_hat = pivot(Vector3(0, 1.83, 0))
	var hat := MoonSurfaceShape.new()
	hat.frame = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO)
	hat.lathe([Vector2(0.17, 0), Vector2(0.18, 0.06), Vector2(0.24, 0.11), Vector2(0.23, 0.14), Vector2(0, 0.16)], Vector3.ZERO, "#2b3646 r0.8")
	hat.lathe([Vector2(0.182, 0.005), Vector2(0.185, 0.05)], Vector3.ZERO, "#101214 r0.4")
	hat.ball(Vector3(0.3, 0.02, 0.2), Vector3(0, 0.005, 0.16), "#101214 r0.25", Vector3(14, 0, 0))
	hat.ball(Vector3(0.05, 0.05, 0.02), Vector3(0, 0.085, 0.212), "#d8a83c r0.3 m0.5", Vector3.ZERO, 10)
	MoonSurfaceKit.show_mesh(self, hat.finish(MoonSurfaceKit.paint(true)), Vector3.ZERO, _hat)
	_hat.rotation = Vector3(0.05, 0, 0.16)
	var fix := handle("Straighten his hat", Vector3(0.55, 0.35, 0.55), Vector3(0, 1.88, 0), func(_who: Player) -> void: pass)
	fix.used.connect(func(_who: Player) -> void:
		var straight := absf(_hat.rotation.z) < 0.02
		create_tween().tween_property(_hat, ^"rotation:z", 0.16 if straight else 0.0, 0.5).set_trans(Tween.TRANS_BACK)
		fix.prompt = "Straighten his hat" if straight else "Tip his hat")


## Two frost angels, and the boots of whoever made them.
func _marks() -> void:
	var marks: Array[Dictionary] = []
	for one: Array in [[Vector3(2.4, 0, 2.3), 0.5], [Vector3(3.0, 0, -1.6), 2.2]]:
		marks.append(MoonSurfacePrints.mark(MoonSurfacePrints.ANGEL, to_global(one[0]), one[1], 2.1))
	var home := Vector2(global_position.x, global_position.z)
	for i: int in 3:
		var path := PackedVector2Array([home + Vector2(-6.2, 0.4 * i - 0.4), home + Vector2(-3.4, 1.2 - i), home + Vector2(-1.2, 1.7 - 1.7 * i), home + Vector2(0.9 + 0.4 * i, [2.3, -1.5, -1.9][i])])
		marks.append_array(MoonSurfacePrints.walk(path, MoonSurfacePrints.BOOT, 0.7, 0.36, 0.0, 40 + i))
	for one: Dictionary in marks:
		one.at = (one.at as Transform3D).translated(Vector3.UP * 0.012)
	MoonSurfacePrints.show_in(self, marks)


## A line up the side that is least steep, with a clip to hold on to.
func _line() -> void:
	var shape := MoonSurfaceShape.new()
	var points: Array[Vector3] = []
	for i: int in 7:
		var at := FOOT.lerp(TOP, i / 6.0)
		points.append(_down(at.x, at.z))
	MoonSurfaceKit.rope(shape, points)
	var book := _down(-3.1, 1.5)
	shape.tube([book - Vector3(0, 0.1, 0), book + Vector3(0, 0.85, 0)], 0.025, "#b9bec0 r0.35 m0.6")
	shape.rounded(Vector3(0.24, 0.02, 0.3), 0.006, book + Vector3(0, 0.88, 0), "#8fa392 r0.5", Vector3(0, -90, -20))
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(true)))
	for end: int in 2:
		var at := points[-1] if end == 1 else points[0]
		handle("Go down the line" if end == 1 else "Go up the line", Vector3(0.4, 1.0, 0.5), at + Vector3(0, 0.5, 0), func(who: Player) -> void:
			var way: Array[Vector3] = []
			for point: Vector3 in points:
				way.append(to_global(point + Vector3(0, 0.03, -0.6)))
			if end == 1:
				way.reverse()
				way.append(to_global(_down(-5.2, -0.6)) + Vector3.UP * 0.03)
			else:
				way.append(to_global(_down(-29.5, -0.6)) + Vector3.UP * 0.03)
			MoonSurfaceKit.carry(self, who, way, 3.6))
	var sheet := Document.new()
	sheet.name = "Book"
	sheet.text = "moon_surface/well"
	sheet.position = book + Vector3(-0.004, 0.893, 0)
	sheet.rotation = Vector3(0, -PI / 2.0, deg_to_rad(-20))
	add_child(sheet)


func _make_lantern() -> void:
	_lantern = Held.new(&"moon_lantern", "Lantern", Vector3(0.17, 0.3, 0.17))
	_lantern.verb = "Put it out"
	_lantern.pose = Transform3D(Basis.IDENTITY, Vector3(0.26, -0.42, -0.55))
	_lantern.on_use = func(_who: Player) -> void: _switch(not _is_lit)
	var shape := MoonSurfaceShape.new()
	shape.lathe([Vector2(0.085, 0), Vector2(0.085, 0.07), Vector2(0.06, 0.08), Vector2(0, 0.08)], Vector3.ZERO, "#d2571e r0.5", Vector3.ZERO, 18)
	shape.lathe([Vector2(0.085, 0.215), Vector2(0.08, 0.235), Vector2(0.03, 0.265), Vector2(0, 0.268)], Vector3.ZERO, "#d2571e r0.5", Vector3.ZERO, 18)
	for i: int in 4:
		var a := TAU * i / 4.0
		shape.tube([Vector3(sin(a) * 0.075, 0.07, cos(a) * 0.075), Vector3(sin(a) * 0.075, 0.22, cos(a) * 0.075)], 0.005, "#b9bec0 r0.3 m0.6", 5)
	shape.tube([Vector3(-0.08, 0.22, 0), Vector3(-0.07, 0.32, 0), Vector3(0.07, 0.32, 0), Vector3(0.08, 0.22, 0)], 0.006, "#b9bec0 r0.3 m0.6", 5)
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(true)), Vector3.ZERO, _lantern)
	_lamp = cylinder(0.055, 0.135, Vector3(0, 0.147, 0), "#fff2d8 r0.3 g2.4", _lantern)
	_light = lamp(Vector3(0, 0.3, 0), Color("fff0d6"), 2.6, 9.0, _lantern)
	_light.distance_fade_begin = 60.0
	_light.distance_fade_length = 20.0
	_light.omni_attenuation = 1.2
	add_child(_lantern)
	_lantern.position = _down(LANTERN.x, LANTERN.z)
	_taken = handle("Take the lantern", Vector3(0.3, 0.4, 0.3), _lantern.position + Vector3(0, 0.18, 0), func(who: Player) -> void:
		_taken.enabled = false
		_taken.collision_layer = 0
		Hands.of(who).take(_lantern))


## In the dark, the frost gives back what light it had.
func _switch(on: bool) -> void:
	_is_lit = on
	_lantern.verb = "Put it out" if on else "Light it"
	_light.visible = on
	_lamp.visible = on
	sound("click", LANTERN)
	var who := get_tree().get_first_node_in_group(&"player") as Player
	if who != null:
		Hands.of(who).describe()
	after = 0.0 if on else 1.0
	set_process(not on)
	_glow()


func _process(delta: float) -> void:
	after = maxf(after - delta / FADE, 0.0)
	_glow()
	if after <= 0.0:
		set_process(false)


func _glow() -> void:
	for node: GeometryInstance3D in _frost:
		node.set_instance_shader_parameter(&"after", after * after * (3.0 - 2.0 * after))


## For pictures.
func show_dark(on: bool) -> void:
	_switch(not on)
	set_process(false)
	var sheet := get_node(^"Book") as ActivityStation
	sheet.view = Marker3D.new()
	add_child(sheet.view)
	sheet.view.global_position = global_position + _down(LANTERN.x, LANTERN.z) + Vector3(-1.2, 1.6, 0.4)
	sheet.view.look_at(global_position + Vector3(0, 0.9, 0))


func _exit_tree() -> void:
	# If it was carried off, it goes with the floor.
	if is_instance_valid(_lantern) and not is_ancestor_of(_lantern) and _lantern.get_parent() is Hands:
		(_lantern.get_parent() as Hands).discard()
