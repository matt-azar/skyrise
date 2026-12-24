class_name WellBellModel
extends Node3D
## The bell for one: a white enamel ball with brass round it, and what the rider
## has in reach. The origin is on its floor and the rider faces -Z.

const CENTER := Vector3(0, 1.15, 0)
const BALL := 0.82
const WALL := 0.045
## Which way each round window looks, and its radius.
const PORTS: Array[Array] = [
	[Vector3(0, 0, -1), 0.37],
	[Vector3(0.951, 0, -0.309), 0.28],
	[Vector3(-0.951, 0, -0.309), 0.28],
	[Vector3(0, -0.848, -0.53), 0.22],
	[Vector3(0, 0.788, -0.616), 0.13],
	[Vector3(0, 0.1, 0.995), 0.2],
]
const LENS := Vector3(0, 2.02, -0.98)
const DIAL_METERS := 40.0 # Once around, nearly.

var inside_look := ShaderMaterial.new()
var ball_look := ShaderMaterial.new()
var lever: Node3D
var needle: Node3D
var switch: Node3D
var handset: Node3D

var _counter: Label3D
var _lens: MeshInstance3D
var _jewel: MeshInstance3D
var _lens_on: StandardMaterial3D = Blocks.paint("#fff0c8 g6")
var _lens_off: StandardMaterial3D = Blocks.paint("#8a9290 r0.1")


## `outer` is a material for its outside. See well_thing.gdshader.
func build(outer: ShaderMaterial, outer_ball: ShaderMaterial) -> void:
	var holes: Array[Vector4] = []
	for port: Array in PORTS:
		var way: Vector3 = (port[0] as Vector3).normalized()
		holes.append(Vector4(way.x, way.y, way.z, port[1]))
	for look: ShaderMaterial in [outer_ball, ball_look, inside_look]:
		look.set_shader_parameter(&"holes", holes)
		look.set_shader_parameter(&"hole_center", CENTER)
	outer_ball.set_shader_parameter(&"has_holes", true)
	ball_look.set_shader_parameter(&"has_holes", true)
	ball_look.set_shader_parameter(&"inward", true)
	for look: ShaderMaterial in [ball_look, inside_look]:
		look.shader = preload("res://game/props/aquarium/well_inside.gdshader")
	_mesh("Outside", _outside().mesh(outer))
	await FloorManager.breathe(get_parent())
	_mesh("Ball", _ball().mesh(outer_ball))
	await FloorManager.breathe(get_parent())
	var inner := WellKit.new()
	inner.add(Shapes.sphere(Vector3.ONE * (BALL - WALL) * 2.0, null, 48), Transform3D(Basis.IDENTITY, CENTER), Color("#c9cdbf"))
	_mesh("InnerBall", inner.mesh(ball_look))
	_mesh("Inside", _inside().mesh(inside_look)).visibility_range_end = 9.0
	await FloorManager.breathe(get_parent())
	_build_moving()
	await FloorManager.breathe(get_parent())
	var lens := Shapes.sphere(Vector3(0.24, 0.24, 0.1), null, 20)
	_lens = _mesh("Lens", lens, LENS + Vector3(0, 0, -0.1))
	show_lamp(false)


func show_lamp(on: bool) -> void:
	_lens.material_override = _lens_on if on else _lens_off
	_jewel.visible = on
	switch.rotation.x = -0.5 if on else 0.5


## Turns the dial and its counter.
func show_depth(meters: float) -> void:
	needle.rotation.z = -TAU * (meters / DIAL_METERS * 0.8 - 0.4)
	_counter.text = "%05.1f" % maxf(meters, 0.0)


func set_light(outside: Color, glare: Color, bulb: float) -> void:
	for look: ShaderMaterial in [ball_look, inside_look]:
		look.set_shader_parameter(&"outside", outside)
		look.set_shader_parameter(&"lamp_glare", glare)
		look.set_shader_parameter(&"bulb", bulb)


func _mesh(id: String, mesh: Mesh, at := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var node := Blocks.add_mesh(parent, id, mesh, at)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A place on the ball's wall, facing its middle, for things the rider reads.
## Yaw is to the right and pitch is up, in degrees. +Z of it points at the eyes.
func _spot(yaw: float, pitch: float, away: float) -> Transform3D:
	var way := Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(pitch)).rotated(Vector3.UP, -deg_to_rad(yaw))
	return Transform3D(Basis.looking_at(way), CENTER + way * away)


## The ball and the belt round it, which the windows are cut out of.
func _ball() -> WellKit:
	var kit := WellKit.new()
	var middle := Transform3D(Basis.IDENTITY, CENTER)
	kit.add(Shapes.sphere(Vector3.ONE * BALL * 2.0, null, 48), middle, WellKit.ENAMEL)
	var belt: Array[Vector2] = [Vector2(BALL - 0.01, -0.055), Vector2(BALL + 0.022, -0.05), Vector2(BALL + 0.022, 0.05), Vector2(BALL - 0.01, 0.055)]
	kit.lathe(belt, middle, WellKit.BRASS, 1.0, 56)
	for y: float in [-0.032, 0.032]:
		for i: int in 36:
			var out := Vector3(sin(TAU * i / 36.0), 0, cos(TAU * i / 36.0))
			kit.rivets(1, 0.0, 0.012, WellKit.facing(out, CENTER + out * (BALL + 0.02) + Vector3.UP * y), WellKit.BRASS)
	# The flared skirt, and lead under it. The low window is cut out of these too.
	var skirt: Array[Vector2] = [Vector2(0.44, 0.02), Vector2(0.7, 0.04), Vector2(0.72, 0.08), Vector2(0.62, 0.12), Vector2(0.55, 0.26), Vector2(0.56, 0.42), Vector2(0.52, 0.46)]
	kit.lathe(skirt, Transform3D.IDENTITY, WellKit.BRASS, 1.0, 48)
	kit.rivets(24, 0.575, 0.012, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0)), WellKit.BRASS)
	for i: int in 8:
		var angle := TAU * (i + 0.5) / 8.0
		kit.rounded(Vector3(0.2, 0.13, 0.1), 0.025, Vector3(sin(angle) * 0.6, 0.02, cos(angle) * 0.6), WellKit.IRON, 0.3, Basis(Vector3.UP, angle))
	return kit


func _outside() -> WellKit:
	var kit := WellKit.new()
	# The crown and the shackle.
	var crown: Array[Vector2] = [Vector2(0.4, 1.83), Vector2(0.42, 1.88), Vector2(0.36, 1.93), Vector2(0.24, 1.985), Vector2(0.2, 2.06), Vector2(0.1, 2.1), Vector2(0.0, 2.1)]
	kit.lathe(crown, Transform3D.IDENTITY, WellKit.BRASS, 1.0, 40)
	kit.rivets(18, 0.39, 0.014, Transform3D(Basis.IDENTITY, Vector3(0, 1.9, 0)), WellKit.BRASS)
	var loop: Array[Vector3] = []
	for i: int in 13:
		var angle := PI * i / 12.0
		loop.append(Vector3(cos(angle) * 0.1, 2.08 + sin(angle) * 0.16, 0))
	kit.tube(loop, 0.024, WellKit.IRON, 0.7, 8)
	# Rims, with a glass for each.
	for port: Array in PORTS:
		var way: Vector3 = (port[0] as Vector3).normalized()
		var wide: float = port[1]
		var place := WellKit.facing(way, CENTER + way * sqrt(BALL * BALL - wide * wide))
		var rim: Array[Vector2] = [Vector2(wide + 0.075, -0.03), Vector2(wide + 0.062, 0.045), Vector2(wide + 0.02, 0.066), Vector2(wide - 0.012, 0.05), Vector2(wide - 0.012, -0.05)]
		kit.lathe(rim, place, WellKit.BRASS, 1.0, 56 if wide > 0.3 else 36)
		kit.rivets(maxi(roundi(wide * 38.0), 6), wide + 0.036, 0.013, place * Transform3D(Basis.IDENTITY, Vector3.UP * 0.05), WellKit.BRASS)
	# The hatch is round the back window: a seam, hinges and a wheel.
	var back: Vector3 = (PORTS[5][0] as Vector3).normalized()
	var hatch := WellKit.facing(back, CENTER + back * 0.66)
	var seam: Array[Vector2] = [Vector2(0.5, -0.03), Vector2(0.49, 0.05), Vector2(0.455, 0.05), Vector2(0.45, 0.0)]
	kit.lathe(seam, hatch, WellKit.BRASS, 1.0, 40)
	for y: float in [-0.2, 0.2]:
		kit.rounded(Vector3(0.16, 0.07, 0.05), 0.02, CENTER + Vector3(-0.47, y + 0.06, 0.66), WellKit.BRASS, 1.0, Basis(Vector3.UP, -0.6))
	kit.tube([Vector3(0.36, 1.02, 0.77), Vector3(0.38, 1.02, 0.86), Vector3(0.38, 1.26, 0.86), Vector3(0.36, 1.26, 0.77)], 0.016, WellKit.BRASS, 1.0)
	# The lamp on its arm.
	kit.tube([Vector3(0, 1.86, -0.38), Vector3(0, 2.05, -0.62), Vector3(0, 2.05, -0.86)], 0.026, WellKit.BRASS, 1.0)
	var can: Array[Vector2] = [Vector2(0.0, -0.17), Vector2(0.07, -0.16), Vector2(0.12, -0.08), Vector2(0.135, 0.08), Vector2(0.15, 0.09), Vector2(0.15, 0.115), Vector2(0.11, 0.115)]
	kit.lathe(can, WellKit.facing(Vector3.FORWARD, LENS), WellKit.BRASS, 1.0, 24)
	# A step, and its number.
	kit.tube([Vector3(-0.2, 0.32, 0.56), Vector3(-0.2, 0.28, 0.72), Vector3(0.2, 0.28, 0.72), Vector3(0.2, 0.32, 0.56)], 0.016, WellKit.BRASS, 1.0)
	for x: float in [-0.52, 0.52]:
		var way := Vector3(x, -0.42, 0.62).normalized()
		kit.words("No. 2", 0.1, Transform3D(Basis.looking_at(-way), CENTER + way * (BALL + 0.015)), Color("#14323a"), "serif_bold")
	return kit


func _inside() -> WellKit:
	var kit := WellKit.new()
	var inner := BALL - WALL
	for port: Array in PORTS:
		var way: Vector3 = (port[0] as Vector3).normalized()
		var wide: float = port[1]
		var place := WellKit.facing(-way, CENTER + way * (sqrt(inner * inner - wide * wide)))
		var rim: Array[Vector2] = [Vector2(wide + 0.05, -0.012), Vector2(wide + 0.045, 0.014), Vector2(wide + 0.037, 0.02), Vector2(wide + 0.01, 0.024), Vector2(wide, 0.02), Vector2(wide - 0.006, 0.01), Vector2(wide - 0.006, -0.05)]
		kit.lathe(rim, place, WellKit.BRASS, 1.0, 60 if wide > 0.3 else 40)
		kit.rivets(maxi(roundi(wide * 42.0), 6), wide + 0.025, 0.007, place * Transform3D(Basis.IDENTITY, Vector3.UP * 0.018), WellKit.BRASS)
	# Seams of the plates, with rivets.
	for angle: float in [0.62, -0.62, 2.2, -2.2]:
		var rib: Array[Vector3] = []
		for i: int in 17:
			var pitch := deg_to_rad(-72.0 + i * 9.0)
			rib.append(CENTER + Vector3(sin(angle) * cos(pitch), sin(pitch), -cos(angle) * cos(pitch)) * (inner - 0.002))
		if absf(angle) > 1.0:
			kit.tube(rib, 0.012, WellKit.BRASS, 1.0, 6)
			for at: Vector3 in rib:
				kit.rivets(1, 0.0, 0.016, WellKit.facing(CENTER - at, at), WellKit.BRASS)
	# A floor, a bench across the hatch, and a cushion somebody mended.
	kit.lathe([Vector2(0.36, -0.03), Vector2(0.36, 0.0), Vector2(0.0, 0.0)] as Array[Vector2], Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0.26)), Color("#2b2f2e"), 0.0, 24)
	kit.rounded(Vector3(0.86, 0.11, 0.42), 0.045, Vector3(0, 0.76, 0.4), Color("#5a2320"))
	kit.rounded(Vector3(0.7, 0.05, 0.3), 0.02, Vector3(0, 0.69, 0.4), Color("#3b2a1a"))
	# The dial's case.
	var dial := _spot(38.0, -11.0, 0.62)
	var case_place := dial * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	var case_rim: Array[Vector2] = [Vector2(0.112, -0.05), Vector2(0.116, 0.022), Vector2(0.108, 0.03), Vector2(0.098, 0.022), Vector2(0.098, 0.0)]
	kit.lathe(case_rim, case_place, WellKit.BRASS, 1.0, 36)
	kit.lathe([Vector2(0.1, 0.0), Vector2(0.0, 0.0)] as Array[Vector2], case_place, Color("#e6dfc8"), 0.0, 30)
	for i: int in 41:
		var turn := Basis(Vector3.BACK, -TAU * (float(i) / DIAL_METERS * 0.8 - 0.4))
		var big := i % 10 == 0
		kit.box(Vector3(0.0032 if big else 0.0016, 0.017 if big else 0.009, 0.0006), dial * (turn * Vector3(0, 0.086, 0.0015)), Color("#9c2a1c") if i > 28 else Color("#1a1a18"), 0.0, dial.basis * turn)
		if big:
			kit.words(str(i), 0.017, dial.translated_local(turn * Vector3(0, 0.064, 0.0015)), Color("#1a1a18"), "sign")
	kit.words("METERS", 0.009, dial.translated_local(Vector3(0, 0.028, 0.0015)), Color("#1a1a18"), "sign")
	kit.words("BOTTOM", 0.008, dial.translated_local(Vector3(0.0, -0.086, 0.0015)), Color("#9c2a1c"), "sign")
	kit.box(Vector3(0.066, 0.023, 0.004), dial * Vector3(0, -0.037, 0.0005), Color("#0c0c0c"), 0.0, dial.basis)
	kit.tube([dial * Vector3(0, -0.11, -0.02), dial * Vector3(0.02, -0.2, -0.05), dial * Vector3(0.09, -0.3, -0.08), dial * Vector3(0.12, -0.46, 0.0)], 0.011, WellKit.BRASS, 1.0, 8)
	# The lever's box, with what it does.
	var gear := _spot(34.0, -41.0, 0.62)
	kit.rounded(Vector3(0.13, 0.2, 0.05), 0.012, gear * Vector3(0, 0, -0.01), Color("#24474a"), 0.0, gear.basis)
	kit.words("UP", 0.018, gear.translated_local(Vector3(0.042, 0.078, 0.017)), WellKit.PAINT)
	kit.words("DOWN", 0.018, gear.translated_local(Vector3(0.036, -0.078, 0.017)), WellKit.PAINT)
	kit.box(Vector3(0.016, 0.13, 0.004), gear * Vector3(-0.012, 0, 0.016), Color("#080a0a"), 0.0, gear.basis)
	# The lamp's switch, on the other side.
	var plate := _spot(-38.0, -14.0, 0.655)
	kit.rounded(Vector3(0.085, 0.13, 0.018), 0.008, plate.origin, WellKit.BRASS, 1.0, plate.basis)
	kit.words("LAMP", 0.017, plate.translated_local(Vector3(0, 0.043, 0.0105)), Color("#1a1408"))
	kit.words("NO. 2 BELL   ONE PERSON", 0.02, _spot(0.0, 33.5, 0.7), Color("#14323a"), "sign")
	kit.words("PLEASE DO NOT WAVE", 0.017, _spot(0.0, 36.5, 0.7), Color("#8c2c20"), "sign")
	# The telephone's cradle and cord.
	var rest := _spot(-42.0, 14.0, 0.66)
	kit.rounded(Vector3(0.1, 0.17, 0.035), 0.012, rest.origin, Color("#1c1d1f"), 0.0, rest.basis)
	for y: float in [-0.058, 0.058]:
		kit.rounded(Vector3(0.075, 0.014, 0.05), 0.006, rest * Vector3(0, y, 0.03), WellKit.BRASS, 1.0, rest.basis)
	var cord: Array[Vector3] = []
	for i: int in 40:
		var t := i / 39.0
		cord.append(rest * Vector3(-0.03 - 0.05 * sin(t * PI) + sin(i * 1.6) * 0.008, -0.09 - 0.2 * t, 0.015 + cos(i * 1.6) * 0.008))
	kit.tube(cord, 0.0035, WellKit.RUBBER, 0.0, 5)
	# Pipes, a valve, and the lamp in its cage.
	for side: float in [-1.0, 1.0]:
		var pipe: Array[Vector3] = []
		for i: int in 9:
			var angle := side * (2.55 - 0.32 * i * 0.42)
			pipe.append(CENTER + Vector3(sin(angle) * 0.55, 0.5, -cos(angle) * 0.55))
		kit.tube(pipe, 0.012, WellKit.BRASS, 1.0, 8)
	kit.lathe([Vector2(0.06, 0.0), Vector2(0.05, 0.03), Vector2(0.02, 0.04), Vector2(0.0, 0.04)] as Array[Vector2], WellKit.facing(Vector3.DOWN, CENTER + Vector3(0, 0.74, 0.18)), WellKit.BRASS, 1.0, 20)
	for i: int in 4:
		var way := Vector3(sin(i * PI / 2.0), 0, cos(i * PI / 2.0)) * 0.045
		kit.tube([CENTER + Vector3(0, 0.71, 0.18) + way, CENTER + Vector3(0, 0.63, 0.18) + way * 0.9, CENTER + Vector3(0, 0.6, 0.18)], 0.0035, WellKit.BRASS, 1.0, 5)
	# Someone kept count.
	var tally := _spot(141.0, 4.0, 0.735)
	for i: int in 23:
		if i % 5 == 4:
			kit.box(Vector3(0.0022, 0.05, 0.001), tally * Vector3(0.012 * (i - 2) - 0.13, 0, 0), Color("#5e645c"), 0.0, tally.basis * Basis(Vector3.BACK, 1.0))
		else:
			kit.box(Vector3(0.0022, 0.03, 0.001), tally * Vector3(0.012 * i - 0.13, sin(i * 9.0) * 0.002, 0), Color("#5e645c"), 0.0, tally.basis * Basis(Vector3.BACK, sin(i * 5.0) * 0.1))
	return kit


func _build_moving() -> void:
	var dial := _spot(38.0, -11.0, 0.62)
	var on_dial := Node3D.new()
	on_dial.transform = dial.translated_local(Vector3(0, 0, 0.005))
	add_child(on_dial)
	needle = Node3D.new()
	on_dial.add_child(needle)
	var hand := WellKit.new()
	hand.box(Vector3(0.0035, 0.094, 0.0012), Vector3(0, 0.033, 0), Color("#9c2a1c"))
	hand.lathe([Vector2(0.009, 0.0), Vector2(0.009, 0.004), Vector2(0.0, 0.004)] as Array[Vector2], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), WellKit.BRASS, 1.0, 12)
	_mesh("Hand", hand.mesh(inside_look), Vector3.ZERO, needle)
	_counter = Label3D.new()
	_counter.font = Lettering.font("typed")
	_counter.font_size = 64
	_counter.pixel_size = 0.0185 / 64.0
	_counter.outline_size = 0
	_counter.modulate = Color(0.8, 0.86, 0.62)
	_counter.position = Vector3(0, -0.037, -0.001)
	on_dial.add_child(_counter)
	var gear := _spot(34.0, -41.0, 0.62)
	lever = Node3D.new()
	lever.transform = gear.translated_local(Vector3(-0.012, 0, 0.0))
	add_child(lever)
	var arm := WellKit.new()
	arm.rod(Vector3.ZERO, Vector3(0, 0, 0.11), 0.008, WellKit.BRASS, 1.0, 10)
	arm.ball(0.026, Vector3(0, 0, 0.125), Color("#7a1f18"), 0.0, 16)
	var swing := Node3D.new()
	lever.add_child(swing)
	_mesh("Arm", arm.mesh(inside_look), Vector3.ZERO, swing)
	lever = swing
	var plate := _spot(-38.0, -14.0, 0.655)
	switch = Node3D.new()
	var seat := Node3D.new()
	seat.transform = plate.translated_local(Vector3(0, -0.008, 0.008))
	add_child(seat)
	seat.add_child(switch)
	_mesh("Toggle", WellKit.new().rod(Vector3.ZERO, Vector3(0, 0, 0.034), 0.006, WellKit.BRASS, 1.0, 8).ball(0.0095, Vector3(0, 0, 0.036), WellKit.BRASS, 1.0, 10).mesh(inside_look), Vector3.ZERO, switch)
	_jewel = _mesh("Jewel", Shapes.sphere(Vector3.ONE * 0.012, Blocks.paint("#ff8a30 g3"), 10), Vector3(0, -0.042, 0.004), seat)
	handset = Node3D.new()
	var rest := _spot(-42.0, 14.0, 0.66)
	handset.transform = rest.translated_local(Vector3(0, 0, 0.05))
	add_child(handset)
	var phone := WellKit.new()
	phone.tube([Vector3(0, -0.07, 0), Vector3(0, -0.03, 0.02), Vector3(0, 0.03, 0.02), Vector3(0, 0.07, 0)], 0.013, Color("#1c1d1f"), 0.0, 10)
	for y: float in [-0.078, 0.078]:
		phone.lathe([Vector2(0.0, -0.012), Vector2(0.031, -0.008), Vector2(0.026, 0.02), Vector2(0.0, 0.022)] as Array[Vector2], WellKit.facing(Vector3.FORWARD, Vector3(0, y, 0)), Color("#1c1d1f"), 0.0, 18)
	_mesh("Handset", phone.mesh(inside_look), Vector3.ZERO, handset)
