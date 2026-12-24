extends Prop
## Four lockers. Each keeper left something. The last one goes back farther
## than the wall allows.

const DOOR := preload("res://game/props/aquarium/keepers_door.gd")
const NAMES: Array[String] = ["JUNE", "WALT", "OSEI", ""]
const DARK := preload("res://game/props/aquarium/keepers_locker_sea.gdshader")

## What each locker holds, drawn only while its door is open.
var _inside: Array[Node3D] = []


func _ready() -> void:
	for i: int in 4:
		_inside.append(pivot(Vector3.ZERO))
		_inside[i].hide()
		var door := DOOR.new() as Prop
		door.name = "Door%d" % (i + 1)
		door.set(&"door", Vector3(0.425, 1.84, 0.02))
		door.set(&"at", Vector3(-0.667 + i * 0.445, 1.035, 0.245))
		door.set(&"material", "#34695d r0.34")
		door.set(&"title", "%s's locker" % NAMES[i].capitalize() if not NAMES[i].is_empty() else "the last locker")
		door.set(&"label", NAMES[i])
		door.set(&"louvers", true)
		add_child(door)
		door.connect(&"moved", func(open: bool) -> void: _inside[i].visible = open)
	_fill_june()
	_fill_walt()
	_fill_osei()
	_fill_last()


func _fill_june() -> void:
	var x := -0.667
	part(KeepersKit.join([
		[KeepersKit.drape([Vector2(0.15, 0), Vector2(0.14, 0.3), Vector2(0.13, 0.55), Vector2(0.14, 0.72), Vector2(0.05, 0.8)], "#2b4a66 r0.85", Vector2(0.9, 0.55), 6, 0.2, 28), Vector3(x, 0.72, -0.02)],
		[KeepersKit.tube([Vector3(x - 0.1, 1.49, -0.02), Vector3(x, 1.525, -0.02), Vector3(x + 0.1, 1.49, -0.02)], 0.006, "wood", 6), Vector3.ZERO],
		[Blocks.rounded_mesh(Vector3(0.2, 0.06, 0.16), 0.01, "#d8d2bf r0.7"), Vector3(x, 1.665, 0)],
		[Blocks.cylinder_mesh(Vector3(0.07, 0.2, 0.07), "#8a2f22 r0.3"), Vector3(x + 0.13, 1.735, -0.05)],
	]), Vector3.ZERO, _inside[0])
	var photo := Document.new()
	photo.name = "Photo"
	photo.text = "aquarium_keepers/photo"
	photo.lying = false
	photo.position = Vector3(x, 1.77, 0.09)
	photo.rotation.x = -0.18
	_inside[0].add_child(photo)


func _fill_walt() -> void:
	var x := -0.222
	part(KeepersKit.join([
		[KeepersKit.drape([Vector2(0.14, 0), Vector2(0.13, 0.5), Vector2(0.1, 0.62), Vector2(0.03, 0.66)], "#d9d2c0 r0.95", Vector2(0.8, 0.5), 5, 0.25, 26), Vector3(x, 0.86, -0.04)],
		[KeepersKit.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.17), Vector2(0.042, 0.19), Vector2(0.042, 0.23), Vector2(0, 0.23)], "#2f5f58 r0.35", 20), Vector3(x - 0.1, 1.635, 0)],
		[Blocks.rounded_mesh(Vector3(0.16, 0.07, 0.3), 0.03, "#3a2618 r0.45"), Vector3(x, 0.15, 0)],
		[KeepersKit.lathe([Vector2(0.04, 0), Vector2(0.046, 0.012), Vector2(0.04, 0.024), Vector2(0.034, 0.012), Vector2(0.04, 0)], "#17191a r0.5", 20), KeepersKit.turned(Vector3(70, 0, 0), Vector3(x + 0.05, 1.68, 0.02))],
		[KeepersKit.lathe([Vector2(0.04, 0), Vector2(0.046, 0.012), Vector2(0.04, 0.024), Vector2(0.034, 0.012), Vector2(0.04, 0)], "#17191a r0.5", 20), KeepersKit.turned(Vector3(70, 0, 0), Vector3(x + 0.14, 1.68, 0.02))],
	]), Vector3.ZERO, _inside[1])
	var flask := handle("Shake the flask", Vector3(0.12, 0.26, 0.12), Vector3(x - 0.1, 1.75, 0), func(_player: Player) -> void:
		sound("aquarium_plop", Vector3(x, 1.7, 0), -16.0, 1.4)
		Captions.say(self, "Full. The cup has been rinsed for the next person."))
	flask.name = "Flask"


## Sand to the third shelf hole, and something that slept in it.
func _fill_osei() -> void:
	var x := 0.223
	var slope := Shapes.prism(PackedVector2Array([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0.2, 0.3), Vector2(0.12, 0.34), Vector2(0.02, 0.32), Vector2(-0.08, 0.25), Vector2(-0.2, 0.22)]), 0.42, Blocks.material("#c9b48a r0.95"))
	part(KeepersKit.join([
		[slope, Vector3(x, 0.112, -0.015)],
		[KeepersKit.lathe([Vector2(0, 0), Vector2(0.012, 0.002), Vector2(0.03, 0.02), Vector2(0.034, 0.035), Vector2(0.026, 0.05), Vector2(0.027, 0.055), Vector2(0.018, 0.072), Vector2(0.01, 0.094), Vector2(0, 0.112)], "#e0b79a r0.35", 18), KeepersKit.turned(Vector3(70, 30, 0), Vector3(x + 0.03, 0.45, 0.06))],
		[Blocks.rounded_mesh(Vector3(0.26, 0.14, 0.2), 0.03, "#5a4632 r0.85"), Vector3(x, 1.705, -0.02)],
	]), Vector3.ZERO, _inside[2])
	var sand := handle("Feel the sand", Vector3(0.4, 0.4, 0.4), Vector3(x, 0.3, 0), func(_player: Player) -> void:
		sound("step_soft_2", Vector3(x, 0.4, 0), -8.0, 0.8)
		Captions.say(self, "Warm, as if the sun had only just left it."))
	sand.name = "Sand"


func _fill_last() -> void:
	var at := Vector3(0.668, 1.12, -0.226)
	part(KeepersKit.lathe([Vector2(0.15, 0), Vector2(0.15, 0.012), Vector2(0.162, 0.024), Vector2(0.185, 0.022), Vector2(0.196, 0)], "aq_brass", 32), at, _inside[3]).rotation.x = PI / 2.0
	var water := QuadMesh.new()
	water.size = Vector2(0.31, 0.31)
	var dark := ShaderMaterial.new()
	dark.shader = DARK
	water.material = dark
	part(water, at + Vector3(0, 0, 0.004), _inside[3])
	var tap := handle("Look out", Vector3(0.36, 0.36, 0.06), at + Vector3(0, 0, 0.03), func(_player: Player) -> void:
		sound("aquarium_knock", at, -20.0, 0.7)
		Captions.say(self, "Water, and a long way of it. This wall is an inside wall."))
	tap.name = "Porthole"
