class_name PlantDial
extends Node3D
## A brass gauge. Make one with PlantKit.dial.

const SWEEP := 2.3 # Radians to either side of straight up.

static var _faces: Dictionary[String, Mesh] = {}
static var _needles: Dictionary[float, Mesh] = {}

var value := 0.0

var _needle: MeshInstance3D


func build(radius: float, title: String, marks: Array, green: Vector2) -> void:
	var key := "%.3f %s %s %s" % [radius, title, marks, green]
	if not _faces.has(key):
		_faces[key] = _face(radius, title, marks, green)
	_add(_faces[key])
	if not _needles.has(radius):
		var hand := BowlingAssembly.new()
		hand.prism(PackedVector2Array([Vector2(-0.045, -0.25) * radius, Vector2(0.045, -0.25) * radius, Vector2(0.008, 0.8) * radius, Vector2(-0.008, 0.8) * radius]), 0.003, Vector3.ZERO, "#231a14 r0.5")
		hand.cylinder(radius * 0.09, 0.008, Vector3.ZERO, "#b8893e r0.3 m0.8", Vector3(90, 0, 0), 12)
		_needles[radius] = hand.build()
	_needle = _add(_needles[radius])
	_needle.position.z = 0.047
	show_value(0.0)


func show_value(new_value: float) -> void:
	value = new_value
	_needle.rotation.z = SWEEP - clampf(new_value, -0.03, 1.04) * SWEEP * 2.0


## Moves the needle a part of the way, with a tremble.
func follow(goal: float, delta: float, tremble := 0.006) -> void:
	show_value(lerpf(value, goal + randf_range(-tremble, tremble), 1.0 - exp(-3.0 * delta)))


func _add(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 26.0
	add_child(node)
	return node


static func _face(radius: float, title: String, marks: Array, green: Vector2) -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(radius * 1.16, 0), Vector2(radius * 1.16, 0.045), Vector2(radius * 1.08, 0.06), Vector2(radius, 0.055), Vector2(radius, 0.04)], Vector3.ZERO, PlantKit.BRASS, Vector3(90, 0, 0), 28)
	made.cylinder(radius, 0.004, Vector3(0, 0, 0.04), PlantKit.FACE, Vector3(90, 0, 0), 28)
	for i: int in 21:
		var turn := SWEEP - i / 20.0 * SWEEP * 2.0
		var way := Vector3(-sin(turn), cos(turn), 0)
		var long := 0.14 if i % 5 == 0 else 0.08
		var part := i / 20.0
		var paint := "#2f7a3c r0.6" if green != Vector2.ZERO and part >= green.x - 0.001 and part <= green.y + 0.001 else "#231a14 r0.6"
		made.box(Vector3(radius * (0.035 if i % 5 == 0 else 0.02), radius * long, 0.002), way * radius * (0.92 - long / 2.0) + Vector3(0, 0, 0.043), paint, Vector3(0, 0, rad_to_deg(turn)))
	for i: int in marks.size():
		var turn := SWEEP - i / float(maxi(marks.size() - 1, 1)) * SWEEP * 2.0
		made.text(str(marks[i]), radius * 0.2, Vector3(-sin(turn), cos(turn), 0) * radius * 0.63 + Vector3(0, 0, 0.043), "#231a14 r0.6", "sign")
	if not title.is_empty():
		made.text(title, radius * (0.2 if title.length() < 9 else 0.15), Vector3(0, -radius * 0.42, 0.043), "#231a14 r0.6", "bold")
	return made.build()
