class_name MoonSurfaceFinds
extends Prop
## Small things people have left on the way to somewhere: markers that point to places, a cairn,
## initials in the dust and a wrench. Positions are from the middle of the floor.

## Where each marker stands and what it points to, by the names in tools/moon/terrain.py.
const MARKERS: Array[Array] = [
	[Vector2(-3.4, 21), "chairs", "SUPPER HILL"], [Vector2(8, 21), "well", "THE WELL"], [Vector2(24, -14), "house_rock", "HOUSE ROCK"], [Vector2(-24, -20), "earth_set", "FILM SET"],
	[Vector2(-3, -34), "canyon", "CANYON"], [Vector2(55, 34), "well", "THE WELL"], [Vector2(105, 60), "well", "THE WELL"], [Vector2(47, -56), "house_rock", "HOUSE ROCK"],
	[Vector2(-58, -44), "earth_set", "FILM SET"], [Vector2(-92, -62), "earth_set", "FILM SET"], [Vector2(-14, -78), "canyon", "CANYON"], [Vector2(3, -132), "canyon", "CANYON"],
]
const CANYON := Vector2(0, -177)
const CAIRN := Vector2(44, -47)
const WRENCH := Vector2(-22.4, -15.2)

var _things: Dictionary[String, Mesh] = {}
var _wrench: Interactable


## Runs on the reading thread.
func prepare() -> void:
	_things = MoonSurfaceKit.meshes("things")


func _ready() -> void:
	if _things.is_empty():
		prepare()
	_markers()
	_cairn()
	_drop_wrench()
	_writing(Vector2(24.5, 93.5), 0.0, 4.2, 2.1, 0.55)
	MoonBase.outdoors(self)


func _at(spot: Vector2) -> Vector3:
	return to_local(Vector3(MoonBase.middle.x + spot.x, MoonGround.height(MoonBase.middle + Vector3(spot.x, 0, spot.y)), MoonBase.middle.z + spot.y))


func _markers() -> void:
	var spots: Array[Transform3D] = []
	for one: Array in MARKERS:
		var spot: Vector2 = one[0]
		var at := _at(spot)
		var goal := CANYON
		if one[1] != "canyon":
			var there := MoonGround.place(one[1]) - MoonBase.middle
			goal = Vector2(there.x, there.z)
		var way := (goal - spot).normalized()
		var yaw := atan2(way.x, way.y) - PI / 2.0 # The board's +X points there.
		spots.append(Transform3D(Basis(Vector3.UP, yaw), at))
		var words_on := "%s   %d m" % [one[2], roundi(spot.distance_to(goal) / 5.0) * 5]
		for face: float in [0.0, PI]:
			var turn := Basis(Vector3.UP, yaw + face)
			var label := MoonSurfaceKit.lettering(self, words_on, 0.075, at + Vector3(0, 1.32, 0) + Basis(Vector3.UP, yaw) * Vector3(0.1, 0, 0) + turn * Vector3(0, 0, 0.0415), Color("f4f2ea"))
			label.basis = turn
			label.visibility_range_end = 30.0
	MoonSurfaceKit.show_many(self, _things["Marker"], MoonSurfaceKit.paint(false, 0.3), spots).name = "Markers"


func _cairn() -> void:
	var at := _at(CAIRN)
	MoonSurfaceKit.show_painted(self, _things["Cairn"], MoonSurfaceKit.paint(false, 0.2), at - Vector3(0, 0.03, 0)).name = "Cairn"
	Blocks.add_shape(self, "Cairn", Vector3(0.75, 0.95, 0.75), at + Vector3(0, 0.45, 0))


func _drop_wrench() -> void:
	var at := _at(WRENCH) + Vector3(0, 0.02, 0)
	var held := Held.new(&"wrench:pokorny", "Wrench", Vector3(0.28, 0.03, 0.08))
	MoonSurfaceKit.show_painted(self, _things["Wrench"], MoonSurfaceKit.paint(), Vector3.ZERO, held)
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
	tool.set_material(MoonSurfaceKit.look("print", {&"pressed": load(MoonSurfaceKit.OWN + "writing.png"), &"cells": 1.0, &"first": which, &"texel": Vector2(0.001, 0.002)}))
	var sheet := MoonSurfaceKit.show_mesh(self, tool.commit())
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visibility_range_end = 70.0
