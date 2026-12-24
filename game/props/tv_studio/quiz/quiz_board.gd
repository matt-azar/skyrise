extends Prop
## The big question board. Its picture is drawn once each time it changes.

const SCREEN := Vector2(4.7, 2.64)
const MIDDLE := Vector3(0, 2.83, 0.135)

var _art: QuizBoardArt
var _sheet: SubViewport
var _bar: MeshInstance3D


func _ready() -> void:
	QuizSet.join(self, &"quiz_board")
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(1024, 576)
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_sheet)
	_art = QuizBoardArt.new()
	_sheet.add_child(_art)
	var quad := QuadMesh.new()
	quad.size = SCREEN
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = _sheet.get_texture()
	glass.albedo_color = Color.WHITE * 1.1
	glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = glass
	var screen := part(quad, MIDDLE)
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar = box(Vector3(SCREEN.x, 0.05, 0.02), Vector3(0, 1.45, 0.14), "#ffae3c g2.5")
	_bar.hide()
	var half := SCREEN / 2.0 + Vector2(0.12, 0.12)
	var frame: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		frame.append(MIDDLE + Vector3(corner.x * half.x, corner.y * half.y, 0.03))
	QuizSet.bulbs(self, QuizSet.along(frame, 0.17), Color("#ffd9a0"), 0.075)
	# The sign stands on the board like the top of a tower.
	for line: Array in [["TOP", 5.72, 0.95], ["FLOOR", 4.88, 0.8]]:
		var sign := words(line[0], line[2], Vector3(0, line[1], 0.17), Color("#ffb070") * 1.25, "deco")
		sign.outline_size = 10
		sign.outline_modulate = Color("#c9652a")
		var back := words(line[0], line[2], Vector3(0.035, line[1] - 0.035, 0.15), Color("#5a2410"), "deco")
		back.outline_size = 14
		back.outline_modulate = Color("#5a2410")
	quiz_idle()


## What the board says now, for tests.
func showing() -> String:
	return _art.heading + " " + _art.body


func quiz_idle() -> void:
	_draw("idle", "STAND BY", "The middle podium is yours.", [])


func quiz_title() -> void:
	_draw("idle", "TOP FLOOR", "The game that only goes up.", [])


func quiz_choices(names: Array) -> void:
	_draw("choices", "YOUR CHOICE", "", names)


func quiz_question(heading: String, question: String, answers: Array, count: String) -> void:
	_art.count = count
	_draw("question", heading, question, answers)


func quiz_express(statement: String, score: int) -> void:
	_art.count = "%d RIGHT" % score
	_draw("question", "THE EXPRESS", statement, ["True", "False"])


func quiz_final(level: int) -> void:
	_draw("final", "YOU GOT OFF AT", "the lobby" if level == 0 else "the top floor" if level >= 100 else "floor %d" % level, [])


## An answer is locked in and nobody knows yet.
func quiz_lock(chosen: int) -> void:
	_art.chosen = chosen
	_refresh()


func quiz_mark(chosen: int, right: int) -> void:
	_art.chosen = chosen
	_art.right = right
	_bar.hide()
	_refresh()


## A wrong answer from somebody else goes dark, and the question stays open.
func quiz_strike(answer: int) -> void:
	_art.struck.append(answer)
	_art.chosen = -1
	_refresh()


func quiz_levels(levels: Array[int]) -> void:
	_art.levels = levels.duplicate()
	_refresh()


func quiz_time(left: float) -> void:
	_bar.visible = left > 0.0
	_bar.scale.x = maxf(left, 0.001)


func _draw(kind: String, heading: String, body: String, answers: Array) -> void:
	_art.kind = kind
	_art.heading = heading
	_art.body = body
	_art.answers = answers
	_art.chosen = -1
	_art.right = -1
	_art.struck.clear()
	_bar.hide()
	_refresh()


func _refresh() -> void:
	_art.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
