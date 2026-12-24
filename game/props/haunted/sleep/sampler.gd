class_name HauntedSampler
extends HauntedSleep
## An embroidery frame that stitches out a message, a little more at each visit.
## The red thread on the floor leads here. A stitch can be added by hand.

const GROUP := &"haunted_sleep_sampler"
const VISITS := 6
const LINES: Array[String] = ["You add a stitch. It is unpicked, and done again properly.", "Somebody has marked the next cross for you with a pin.", "You are getting better at this. You don't sew."]

## Stitches made, from 0 to 1.
var made := 0.14

var _look: ShaderMaterial
var _needle: Node3D
var _was_here := false
var _tries := 0
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/haunted/sleep/sampler.gdshader") as Shader
	_look.set_shader_parameter(&"stitches", load(DRAWN + "sampler.png"))
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.54, 0.63)
	sheet.material = _look
	var board := pivot(Vector3(0, 0.98, 0.02))
	board.rotation.x = -0.42
	part(sheet, Vector3(0, 0, 0), board)
	_needle = pivot(Vector3(0.12, -0.05, 0.004), board)
	tube([Vector3(0, 0, 0), Vector3(0.03, 0.025, 0.012)] as Array[Vector3], 0.0012, "haunted_silver", _needle)
	tube([Vector3(0.03, 0.025, 0.012), Vector3(0.08, -0.05, 0.03), Vector3(0.1, -0.25, 0.02), Vector3(0.14, -0.34, 0.03)] as Array[Vector3], 0.0011, "#a02028 r0.8", _needle)
	var desk := station("Look at the embroidery", "Space makes a stitch", Vector3(0.6, 0.6, 0.24), Vector3(0, 0.98, 0.03), Vector3(0, 1.28, 0.68), Vector3(0, 0.98, 0.02))
	desk.field_of_view = 56.0
	desk.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not event.is_echo():
			stitch(0.02)
			if _tries % 4 == 0:
				say_next(LINES, _tries / 4)
			_tries += 1)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_look_in)
	add_child(timer)
	_show(made)


func capture() -> Variant:
	return made


func restore(state: Variant) -> void:
	made = float(state)
	_show(made)


## Sews on a little, where it can be watched.
func stitch(more: float) -> void:
	var from := made
	made = minf(made + more, 1.0)
	sound(A + "needle", Vector3(0, 1.0, 0.05), -12.0, randf_range(0.93, 1.08))
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_show, from, made, 0.6 + more * 12.0)
	if from < 1.0 and made >= 1.0:
		_tween.tween_callback(func() -> void: Captions.say(self, "The last two words are in red. Somebody bites the thread."))


## Each visit finds more done than the last one left.
func _look_in() -> void:
	var home := house()
	if home == null:
		return
	var is_here := home.player_place() == home.place_of(global_position + Vector3.UP * 0.1)
	if is_here and not _was_here and made < 1.0:
		stitch(1.0 / VISITS)
	_was_here = is_here


func _show(now: float) -> void:
	_look.set_shader_parameter(&"made", now)
	var row := clampf(now * 1.25, 0.0, 1.0) # Roughly where the thread has got to.
	_needle.position = Vector3(0.24 * sin(now * 90.0), 0.19 - row * 0.4, 0.004)
