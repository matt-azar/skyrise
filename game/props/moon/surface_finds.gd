class_name MoonSurfaceFinds
extends Prop
## Small things people have left on the way to somewhere: markers that point to places, a cairn
## with a note, writing in the dust and a wrench. Positions are from the middle of the floor.

## Where each marker stands and what it points to, by the names in tools/moon/terrain.py.
const MARKERS: Array[Array] = [
	[Vector2(-3.4, 21), "chairs", "SUPPER HILL"], [Vector2(8, 21), "well", "THE WELL"], [Vector2(24, -14), "house_rock", "HOUSE ROCK"], [Vector2(-24, -20), "earth_set", "EARTH"],
	[Vector2(-3, -34), "canyon", "OVERLOOK"], [Vector2(55, 34), "well", "THE WELL"], [Vector2(105, 60), "well", "THE WELL"], [Vector2(47, -56), "house_rock", "HOUSE ROCK"],
	[Vector2(-58, -44), "earth_set", "EARTH"], [Vector2(-92, -62), "earth_set", "EARTH"], [Vector2(-14, -78), "canyon", "OVERLOOK"], [Vector2(3, -132), "canyon", "OVERLOOK"],
]
const CANYON := Vector2(0, -177)
const CAIRN := Vector2(44, -47)
const WRENCH := Vector2(-22.4, -15.2)

var _wrench: Interactable


func _ready() -> void:
	_markers()
	_cairn()
	_drop_wrench()
	_writing(Vector2(24.5, 93.5), 0.0, 4.2, 2.1, 0.55)
	_writing(Vector2(11.5, 31), 1.0, 2.6, 5.2, -0.4)
	MoonBase.outdoors(self)


func _at(spot: Vector2) -> Vector3:
	return to_local(Vector3(MoonBase.middle.x + spot.x, MoonGround.height(MoonBase.middle + Vector3(spot.x, 0, spot.y)), MoonBase.middle.z + spot.y))


func _markers() -> void:
	var shape := MoonSurfaceShape.new()
	for one: Array in MARKERS:
		var spot: Vector2 = one[0]
		var at := _at(spot)
		var goal := CANYON
		if one[1] != "canyon":
			var there := MoonGround.place(one[1]) - MoonBase.middle
			goal = Vector2(there.x, there.z)
		var way := (goal - spot).normalized()
		var yaw := atan2(way.x, way.y) - PI / 2.0 # The board's +X points there.
		shape.tube([at - Vector3(0, 0.2, 0), at + Vector3(0, 1.5, 0)], 0.022, "#e6e8e2 r0.5")
		shape.lathe([Vector2(0.024, 1.0), Vector2(0.024, 1.08)], at, "#d2571e r0.5", Vector3.ZERO, 10)
		shape.frame = Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, 1.32, 0))
		shape.prism([Vector2(-0.38, -0.09), Vector2(0.34, -0.09), Vector2(0.46, 0), Vector2(0.34, 0.09), Vector2(-0.38, 0.09)], 0.018, Vector3(0.1, 0, 0), "#d2571e r0.5")
		shape.frame = Transform3D.IDENTITY
		var words_on := "%s   %d m" % [one[2], roundi(spot.distance_to(goal) / 5.0) * 5]
		for face: float in [0.0, PI]:
			var turn := Basis(Vector3.UP, yaw + face)
			var label := MoonSurfaceKit.lettering(self, words_on, 0.075, at + Vector3(0, 1.318, 0) + Basis(Vector3.UP, yaw) * Vector3(0.1, 0, 0) + turn * Vector3(0, 0, 0.0105), Color("f4f2ea"))
			label.basis = turn
			label.visibility_range_end = 30.0
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(false, 0.3))).name = "Markers"


func _cairn() -> void:
	var at := _at(CAIRN)
	var shape := MoonSurfaceShape.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 1204
	for row: int in 5:
		var count := 6 - row
		for i: int in count:
			var a := TAU * i / count + row * 0.7
			var out := 0.36 - 0.085 * row if count > 1 else 0.0
			shape.ball(Vector3(dice.randf_range(0.3, 0.42), dice.randf_range(0.2, 0.28), dice.randf_range(0.26, 0.34)) * (1.0 - 0.09 * row), at + Vector3(sin(a) * out, 0.08 + 0.18 * row, cos(a) * out), ["#77736b r1", "#5b5852 r1", "#8a857b r1"][dice.randi() % 3], Vector3(dice.randf_range(-15, 15), dice.randf_range(0, 180), dice.randf_range(-15, 15)), 8)
	shape.ball(Vector3(0.2, 0.24, 0.17), at + Vector3(0.02, 0.98, 0), "#8a857b r1", Vector3(0, 30, 12), 7)
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(false, 0.2))).name = "Cairn"
	Blocks.add_shape(self, "Cairn", Vector3(0.75, 0.95, 0.75), at + Vector3(0, 0.45, 0))
	var note := Document.new()
	note.name = "Note"
	note.text = "moon_surface/cairn"
	note.lying = false
	note.position = at + Vector3(0, 0.62, 0.41)
	note.rotation.x = deg_to_rad(-22)
	add_child(note)


func _drop_wrench() -> void:
	var at := _at(WRENCH) + Vector3(0, 0.02, 0)
	var held := Held.new(&"wrench:pokorny", "Wrench, engraved E.P.", Vector3(0.28, 0.03, 0.08))
	var shape := MoonSurfaceShape.new()
	shape.rounded(Vector3(0.2, 0.014, 0.026), 0.006, Vector3(0, 0.01, 0), "#b9bec0 r0.3 m0.6")
	for hand: float in [-1.0, 1.0]:
		for z: float in [-0.018, 0.018]:
			shape.rounded(Vector3(0.05, 0.016, 0.018), 0.006, Vector3(hand * 0.115, 0.01, z), "#b9bec0 r0.3 m0.6", Vector3(0, -hand * signf(z) * 16, 0))
	shape.rounded(Vector3(0.05, 0.015, 0.028), 0.006, Vector3(0.03, 0.01, 0), "#d2571e r0.6")
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint()), Vector3.ZERO, held)
	add_child(held)
	held.position = at
	held.rotation.y = 0.7
	_wrench = handle("Pick up the wrench", Vector3(0.4, 0.2, 0.3), at + Vector3(0, 0.08, 0), func(who: Player) -> void:
		_wrench.enabled = false
		_wrench.collision_layer = 0
		Hands.of(who).take(held))


## A sheet over the ground with something drawn on it with a finger.
func _writing(spot: Vector2, which: float, wide: float, deep: float, yaw: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 14
	var turn := Basis(Vector3.UP, yaw)
	for j: int in STEPS + 1:
		for i: int in STEPS + 1:
			var part := Vector2(i, j) / STEPS
			var off := turn * Vector3((part.x - 0.5) * wide, 0, (part.y - 0.5) * deep)
			tool.set_uv(part)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(_at(spot + Vector2(off.x, off.z)) + Vector3.UP * 0.02)
	for j: int in STEPS:
		for i: int in STEPS:
			var k := j * (STEPS + 1) + i
			for corner: int in [k, k + 1, k + STEPS + 1, k + 1, k + STEPS + 2, k + STEPS + 1]:
				tool.add_index(corner)
	tool.set_material(MoonSurfaceKit.look("print", {&"pressed": load(MoonSurfaceKit.OWN + "writing.png"), &"cells": 2.0, &"first": which, &"texel": Vector2(0.001, 0.002)}))
	var sheet := MoonSurfaceKit.show_mesh(self, tool.commit())
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visibility_range_end = 70.0
