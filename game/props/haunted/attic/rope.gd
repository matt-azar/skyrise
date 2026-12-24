class_name HauntedSleepRope
extends HauntedAtticProp
## The rope that kept Mr. Crewe in at night. It runs from a bedpost through a
## hole at the foot of the wall. Something is still on the other end.

@export var to: Array = [2.2, 0.0] ## Where the hole is, from the bedpost: x and z.

const LINES: Array[String] = [
	"The rope goes tight. Something is on the other end.",
	"It gives a little. Then it takes it back.",
	"Two short tugs. That is how you say you are awake.",
	"A yard comes in, wet, with a knot you did not tie.",
	"It comes in all at once. One slipper, still warm.",
]

var tugs := 0

var _line: MeshInstance3D
var _slipper: Node3D
var _grip: Interactable


func _ready() -> void:
	remember()
	_draw_rope(0.0)
	var post := Vector3(0, 0.5, 0)
	for i: int in 4:
		var knot := tube([Vector3(0.05, 0, 0), Vector3(0, 0.004, 0.05), Vector3(-0.05, 0.008, 0), Vector3(0, 0.012, -0.05), Vector3(0.05, 0.016, 0)], 0.011, "#a08a5e r0.95")
		knot.position = post + Vector3(0, i * 0.02, 0)
	var hole := Vector3(to[0], 0, to[1])
	var way := hole.normalized()
	var arch := part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.07, 0), Vector2(0.07, 0), Vector2(0.06, 0.09), Vector2(0, 0.13), Vector2(-0.06, 0.09)]), 0.012, Blocks.material("#050404 r1")), hole + way * 0.03)
	arch.rotation.y = atan2(way.x, way.z)
	_slipper = pivot(hole - way * 0.55)
	_slipper.rotation.y = 0.8
	rounded(Vector3(0.09, 0.025, 0.25), 0.012, Vector3(0, 0.013, 0), "#5a2a2e r0.9", _slipper)
	lathe([Vector2(0.05, 0), Vector2(0.044, 0.04), Vector2(0, 0.055)], Vector3(0, 0.02, 0.06), "#6e3238 r0.9", _slipper)
	_slipper.hide()
	_grip = handle("Tug the rope", Vector3(0.3, 0.3, 0.3) + (hole * 0.7).abs(), hole * 0.5 + Vector3(0, 0.14, 0), func(_by: Player) -> void: tug())


## Slack when `pull` is 0 and straight when it is 1.
func _draw_rope(pull: float) -> void:
	if _line != null:
		_line.queue_free()
	var path: Array[Vector3] = [Vector3(0, 0.53, 0.05)]
	var hole := Vector3(to[0], 0.03, to[1])
	for i: int in range(1, 13):
		var t := i / 12.0
		var slack := Vector3(hole.x * t + sin(t * 9.0) * 0.12 * (1.0 - t), maxf(0.012, 0.5 * (1.0 - t * 4.0)), hole.z * t + sin(t * 7.0) * 0.14 * (1.0 - t))
		var tight := Vector3(0, 0.53, 0.05).lerp(hole, t)
		path.append(slack.lerp(tight, pull))
	_line = tube(path, 0.011, "#a08a5e r0.95")


func tug() -> void:
	if tugs >= LINES.size():
		Captions.say(self, "The end of the rope is cut quite clean.")
		return
	Captions.say(self, LINES[tugs])
	tugs += 1
	sound("haunted_attic_tug", Vector3(to[0], 0.1, to[1]), -4.0, 1.0 + tugs * 0.04)
	_draw_rope(1.0)
	var settle := create_tween()
	settle.tween_interval(0.7 if tugs < 3 else 0.25)
	settle.tween_callback(_draw_rope.bind(0.4))
	settle.tween_interval(0.25)
	settle.tween_callback(_draw_rope.bind(0.0))
	if tugs == 3:
		for i: int in 2:
			settle.tween_callback(_draw_rope.bind(1.0))
			settle.tween_callback(sound.bind("haunted_attic_tug", Vector3(to[0], 0.1, to[1]), -8.0, 1.3))
			settle.tween_interval(0.3)
			settle.tween_callback(_draw_rope.bind(0.0))
			settle.tween_interval(0.3)
	if tugs >= LINES.size():
		_slipper.show()
		_grip.prompt = "Look at the end of the rope"


func capture() -> Variant:
	return tugs


func restore(state: Variant) -> void:
	tugs = int(state)
	_slipper.visible = tugs >= LINES.size()
	if tugs >= LINES.size():
		_grip.prompt = "Look at the end of the rope"
