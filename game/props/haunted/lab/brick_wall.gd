class_name HauntedNiche
extends HauntedProp
## A niche somebody began to brick up. Lay the last bricks. Whoever is inside
## is grateful.

const WIDE := 0.96
const BRICK := Vector3(0.232, 0.076, 0.11)
const JOINT := 0.008
const COURSES := 21
const MISSING := 10
const FACE := 0.42

var laid := 0

var _bricks: Array[Node3D] = []
var _use: Interactable
var _trowel: Node3D
var _pile: Array[Node3D] = []
var _voice: Voice
var _busy := false


func _ready() -> void:
	remember()
	var spots := spots()
	var built := spots.size() - MISSING
	var wall := SurfaceTool.new()
	var mortar: Array[Vector3] = []
	for i: int in spots.size():
		var spot: Array = spots[i]
		if i < built:
			_lay(wall, spot, i)
			mortar.append(spot[0])
		else:
			var tool := SurfaceTool.new()
			_lay(tool, spot, i)
			var brick := part(tool.commit(), Vector3.ZERO)
			brick.material_override = Blocks.paint(_clay(i))
			brick.visibility_range_end = 0.0
			_bricks.append(brick)
	var made := part(wall.commit(), Vector3.ZERO)
	made.material_override = Blocks.paint("#4c3830 r0.95")
	var last_course := int((spots[built - 1] as Array)[2])
	box(Vector3(WIDE, (last_course + 1) * (BRICK.y + JOINT), 0.07), Vector3(0, (last_course + 1) * (BRICK.y + JOINT) / 2.0, FACE - 0.062), "#a89880 r1")
	for i: int in MISSING:
		_pile.append(part(Blocks.box_mesh(BRICK, _clay(i + built)), Vector3(0.72 + 0.24 * (i % 2) + 0.01 * (i % 3), 0.04 + 0.077 * (i / 4), 0.5 + 0.13 * ((i / 2) % 2))))
		(_pile[-1] as MeshInstance3D).rotation.y = 0.06 * (i % 3 - 1)
		(_pile[-1] as MeshInstance3D).visibility_range_end = 0.0
	_trowel = pivot(Vector3(0.28, 0.36, 0.7))
	_trowel.rotation = Vector3(0.2, 0.7, 0)
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0, 0.15)]), 0.003, Blocks.material("#a8a8a4 r0.4 m1")), Vector3(0, 0, 0), _trowel).rotation.x = -PI / 2.0
	tube([Vector3(0, 0, 0), Vector3(0, 0.03, 0.02), Vector3(0, 0.035, 0.05)] as Array[Vector3], 0.005, "haunted_iron", _trowel)
	var grip := lathe([Vector2(0, 0), Vector2(0.012, 0.004), Vector2(0.015, 0.05), Vector2(0.01, 0.1), Vector2(0, 0.104)], Vector3(0, 0.035, 0.05), "haunted_wood", _trowel)
	grip.rotation.x = PI / 2.0
	_use = handle("Lay a brick", Vector3(1.0, 1.8, 0.2), Vector3(0, 0.95, FACE), func(_by: Player) -> void: lay())
	_voice = Voice.add_to(self, Vector3(0, 1.5, 0.2))
	_show()


## Where every brick goes, in the order they are laid: [middle, width, course].
static func spots() -> Array:
	var made := []
	for course: int in COURSES:
		var y := course * (BRICK.y + JOINT) + BRICK.y / 2.0
		var cuts: Array = [[-0.36, 0.232], [-0.12, 0.232], [0.12, 0.232], [0.36, 0.232]] if course % 2 == 0 else [[-0.422, 0.112], [-0.24, 0.232], [0.0, 0.232], [0.24, 0.232], [0.422, 0.112]]
		for cut: Array in cuts:
			made.append([Vector3(cut[0], y, FACE - 0.045), cut[1], course])
	return made


static func _clay(i: int) -> String:
	return ["#4a342c r0.95", "#5a3e34 r0.95", "#3c2c28 r0.95", "#54382c r0.95"][(i * 7) % 4]


static func _lay(tool: SurfaceTool, spot: Array, i: int) -> void:
	var tilt := Basis.from_euler(Vector3(0, 0.02 * sin(i * 5.0), 0.012 * sin(i * 3.0)))
	tool.append_from(Blocks.box_mesh(Vector3(spot[1], BRICK.y, BRICK.z), _clay(i)), 0, Transform3D(tilt, (spot[0] as Vector3) + Vector3(0, 0, 0.005 * sin(i * 9.0))))


func lay() -> void:
	if _busy:
		return
	if laid >= MISSING:
		sound("haunted_lab_knock", Vector3(0, 1.2, FACE), -10.0, 0.8)
		Captions.say(self, "You knock. Two knocks, comfortable ones.")
		sound.call_deferred("haunted_lab_jingle", Vector3(0, 1.4, 0.1), -14.0)
		return
	_busy = true
	var at: Vector3 = (spots()[spots().size() - MISSING + laid] as Array)[0]
	sound("haunted_lab_brick", at, -7.0, randf_range(0.95, 1.05))
	var home := _trowel.transform
	var sweep := create_tween()
	sweep.tween_property(_trowel, ^"position", at + Vector3(-0.12, -0.02, 0.16), 0.25)
	sweep.tween_property(_trowel, ^"position", at + Vector3(0.12, -0.02, 0.16), 0.3)
	sweep.tween_callback(func() -> void:
		laid += 1
		_show()
		_answer())
	sweep.tween_property(_trowel, ^"transform", home, 0.3)
	sweep.tween_callback(func() -> void: _busy = false)


func _answer() -> void:
	match laid:
		3:
			_voice.speak("haunted_lab/wall_1")
		6:
			_voice.speak("haunted_lab/wall_2")
		9:
			_voice.speak("haunted_lab/wall_3")
		MISSING:
			await get_tree().create_timer(1.6).timeout
			_voice.speak("haunted_lab/wall")
			var house := HauntedHouse.of(self)
			if house != null:
				house.gutter(global_position, 7.0)
			fact("haunted_lab_wall")


func _show() -> void:
	for i: int in MISSING:
		_bricks[i].visible = i < laid
		_pile[MISSING - 1 - i].visible = i >= laid
	_use.prompt = "Lay a brick" if laid < MISSING else "Knock on the wall"


func capture() -> Variant:
	return laid


func restore(state: Variant) -> void:
	laid = int(state)
	_show()
