extends Prop
## The public counter: a bell that a small speaker answers, and a rubber stamp.

const BELL := Vector3(-0.75, 1.0, 0.06)
const PAD := Vector3(0.72, 1.004, 0.02)
const ANSWERS := 4

var rung := 0
var stamps := 0

var _plunger: MeshInstance3D
var _voice: Voice
var _stamp: Node3D
var _marks: Array[Label3D] = []


func _ready() -> void:
	remember()
	part(Shapes.lathe(PackedVector2Array([Vector2(0.044, 0.006), Vector2(0.044, 0.012), Vector2(0.041, 0.026), Vector2(0.03, 0.04), Vector2(0.012, 0.046), Vector2(0, 0.047)]), Blocks.material("chrome")), BELL)
	cylinder(0.05, 0.008, BELL + Vector3(0, 0.004, 0), "#26282a r0.4")
	_plunger = cylinder(0.006, 0.02, BELL + Vector3(0, 0.054, 0), "chrome")
	handle("Ring the bell", Vector3(0.13, 0.1, 0.13), BELL + Vector3(0, 0.04, 0), func(_player: Player) -> void: _ring())
	_voice = Voice.add_to(self, Vector3(-0.35, 1.1, 0.0), -5.0)
	_voice.earshot = 7.0
	_stamp = pivot(PAD + Vector3(0.17, 0, 0))
	part(LabFrontKit.join([[Blocks.rounded_mesh(Vector3(0.075, 0.018, 0.03), 0.003, "walnut"), LabFrontKit.at(0, 0.012, 0)],
		[Blocks.box_mesh(Vector3(0.07, 0.004, 0.026), "#7a2a24 r0.9"), LabFrontKit.at(0, 0.002, 0)],
		[Shapes.lathe(PackedVector2Array([Vector2(0.008, 0.02), Vector2(0.007, 0.04), Vector2(0.015, 0.06), Vector2(0.012, 0.078), Vector2(0, 0.084)]), Blocks.material("#1c1a17 r0.35"), 14), Transform3D.IDENTITY]]), Vector3.ZERO, _stamp).visibility_range_end = SMALL_REACH
	handle("Stamp something", Vector3(0.4, 0.12, 0.24), PAD + Vector3(0.05, 0.04, 0), func(_player: Player) -> void: _press())
	var card := words("OFFICE CLOSED\nPLEASE RING\nAND WAIT", 0.02, Vector3(1.3, 1.053, 0.104), LabFrontKit.INK, "typed")
	card.rotation.x = -deg_to_rad(14.0)
	card.visibility_range_end = 7.0
	for i: int in 6:
		var mark := words("", 0.022, PAD + Vector3(-0.035 + (i % 2) * 0.06, 0.0015, -0.07 + (i / 2) * 0.05), Color("8f3328"), "bold")
		mark.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
		mark.rotate_y([0.12, -0.2, 0.28, -0.06, 0.18, -0.3][i])
		_marks.append(mark)


func capture() -> Dictionary:
	return {"rung": rung, "stamps": stamps}


func restore(state: Dictionary) -> void:
	rung = int(state.get("rung", 0))
	stamps = int(state.get("stamps", 0))
	_show()


func _ring() -> void:
	rung += 1
	sound("desk_bell", BELL, -4.0, 1.0)
	var push := create_tween()
	push.tween_property(_plunger, "position:y", BELL.y + 0.049, 0.04)
	push.tween_property(_plunger, "position:y", BELL.y + 0.054, 0.12)
	if rung <= ANSWERS and not _voice.is_speaking():
		await get_tree().create_timer(1.3, false).timeout
		if LabFrontKit.is_near(self, 8.0):
			_voice.speak("lab_front/bell_%d" % rung)


func _press() -> void:
	var home := PAD + Vector3(0.17, 0, 0)
	var next := stamps % 7
	var goal := _marks[next].position if next < 6 else PAD
	var move := create_tween()
	move.tween_property(_stamp, "position", goal + Vector3.UP * 0.05, 0.16)
	move.tween_property(_stamp, "position", goal, 0.07)
	move.tween_callback(func() -> void:
		stamps += 1
		sound("rubber_stamp" if stamps % 7 != 0 else "page", PAD, -8.0)
		_show())
	move.tween_property(_stamp, "position", home, 0.25)


## Six marks fill a sheet. Then comes a new one.
func _show() -> void:
	for i: int in 6:
		_marks[i].text = ["WEIGHED", "NOT WEIGHED", "WEIGHED", "WEIGHED", "TOO HEAVY", "ABOUT RIGHT"][i] if i < stamps % 7 else ""
