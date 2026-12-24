class_name StudioPrompter
extends Prop
## The words in front of the camera, rolling past for whoever has the desk.
##
## The stories are in data/tv_studio/prompter.json: lists of blocks. "say" is a
## line, and "again" replaces it once the story has been read through. "cue" waits
## for nothing but notices whether the reader did it. "ask" stops for an answer,
## and goes on without one after a while. The picture is drawn only when it moves.

signal changed
signal asked(answers: Array)
signal finished(id: String)

const GROUP := &"tv_prompter"
const PATH := "res://data/tv_studio/prompter.json"
const GLASS := Vector2(1.3, 0.86)
const PIXELS := Vector2i(832, 550)
const LINE := 235.0 # Where on the glass the words are read.
const SPEEDS: Array[float] = [40.0, 65.0, 95.0, 130.0, 175.0]
const PATIENCE := 9.0
const INK := Color("#f3ead3")
const ORANGE := Color("#f08a3a")
const MUSTARD := Color("#dcae48")
const FAINT := Color("#7f8790")
const CUES: Dictionary[String, Array] = {
	"page": ["[ TURN YOUR PAGE ]", "Page turned.", "You kept that page."],
	"look": ["[ LOOK UP ]", "There you are.", "They noticed."],
	"smile": ["[ SMILE ]", "Lovely.", "Never mind."],
}

static var _stories: Array = []

var story := 0
var speed := 2
var running := false
## The question on the glass now, or empty.
var question: Dictionary = {}
## Cues done and cues passed in this reading.
var kept := 0
var passed := 0
var watching := 1

var _view: SubViewport
var _column: VBoxContainer
var _header: Label
var _count: Label
var _scroll := 0.0
var _next := 0 # The first block that has not reached the reading line.
var _blocks: Array[Label] = []
var _left := 0.0
var _whirr: AudioStreamPlayer3D
var _still := 0


static func stories() -> Array:
	if _stories.is_empty():
		_stories = Building.read_json(PATH).stories
	return _stories


## The floor's prompter, or null.
static func near(from: Node) -> StudioPrompter:
	return from.get_tree().get_first_node_in_group(GROUP) as StudioPrompter


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_view = SubViewport.new()
	_view.size = PIXELS
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_build_page()
	var quad := QuadMesh.new()
	quad.size = GLASS
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_texture = _view.get_texture()
	glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = glow
	part(quad, Vector3(0, 1.5, 0.0)).name = "Glass" # Seen only from the front: cameras shoot through the back.
	_frame()
	_whirr = loop("loop_tv_prompter", Vector3(0, 0.9, 0), -16.0, 7.0)
	handle("Start the prompter", Vector3(0.34, 0.14, 0.12), Vector3(0, 0.96, 0.05), func(_player: Player) -> void: toggle()).name = "Button"
	FloorManager.when_complete(StudioA.hide_from_news_cameras.bind(self))
	load_story(story)


func capture() -> Variant:
	return {"story": story, "speed": speed}


func restore(state: Variant) -> void:
	speed = clampi(int(state.speed), 0, SPEEDS.size() - 1)
	load_story(int(state.story))


func id() -> String:
	return stories()[story].id


func slug() -> String:
	return stories()[story].slug


func was_read() -> bool:
	return Facts.has("tv_studio.read." + id())


func toggle() -> void:
	if running:
		stop()
	else:
		start()


func start() -> void:
	if _next >= _blocks.size():
		load_story(story)
	running = true
	_whirr.play()
	_draw()
	_button().prompt = "Stop the prompter"
	changed.emit()


func stop() -> void:
	running = false
	_whirr.stop()
	_draw()
	_button().prompt = "Start the prompter"
	changed.emit()


func change_speed(step: int) -> void:
	speed = clampi(speed + step, 0, SPEEDS.size() - 1)
	_draw()
	changed.emit()


func choose(step: int) -> void:
	load_story(posmod(story + step, stories().size()))


## Puts a story on the glass from its beginning, stopped or rolling as before.
func load_story(which: int) -> void:
	story = posmod(which, stories().size())
	question = {}
	kept = 0
	passed = 0
	watching = 1
	_next = 0
	_scroll = 0.0
	_left = 0.0
	_blocks.clear()
	for old: Node in _column.get_children():
		_column.remove_child(old)
		old.queue_free()
	var again := was_read()
	for block: Dictionary in _data():
		var text: String
		var tint := INK
		if block.has("cue"):
			text = CUES[block.cue][0]
			tint = MUSTARD
		elif block.has("ask"):
			text = block.ask
			tint = ORANGE
		else:
			text = block.again if again and block.has("again") else block.say
		_blocks.append(_line(text, tint))
	_draw()
	asked.emit([])
	changed.emit()


## The reader does what a cue asks. True if one was near enough to count.
func answer_cue() -> bool:
	for i: int in range(maxi(_next - 1, 0), mini(_next + 2, _blocks.size())):
		var block: Dictionary = _data()[i]
		if block.has("cue") and not _blocks[i].has_meta(&"done") and absf(_place(i) - LINE) < 150.0:
			_blocks[i].set_meta(&"done", true)
			_blocks[i].text = CUES[block.cue][1]
			_blocks[i].modulate = Color("#8fd0c0")
			kept += 1
			_draw()
			return true
	return false


## Answers the question on the glass. -1 says nothing.
func answer(which: int) -> void:
	if question.is_empty() or which >= (question.answers as Array).size():
		return
	var words_back: String = question.silence if which < 0 else question.answers[which][1]
	var asked_at := _next - 1
	var reply := _line(words_back, INK)
	_column.move_child(reply, _blocks[asked_at].get_index() + 1)
	if which >= 0:
		_blocks[asked_at].text = "\"%s\"" % question.answers[which][0]
	question = {}
	asked.emit([])
	_draw()


func _data() -> Array:
	return stories()[story].blocks


func _process(delta: float) -> void:
	if _still > 0 and not running:
		_still -= 1
		if _still == 0:
			_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not running:
		return
	if not question.is_empty():
		_left -= delta
		if _left <= 0.0:
			answer(-1)
		return
	_scroll += SPEEDS[speed] * delta
	_column.position.y = LINE + 40.0 - _scroll
	while _next < _blocks.size() and _place(_next) < LINE:
		_reach(_next)
		_next += 1
		if not question.is_empty():
			return
	for i: int in _next: # A cue left too long.
		if _data()[i].has("cue") and not _blocks[i].has_meta(&"done") and _place(i) < LINE - 150.0:
			_blocks[i].set_meta(&"done", true)
			_blocks[i].text = CUES[_data()[i].cue][2]
			_blocks[i].modulate = FAINT
	if _column.position.y + _column.size.y < LINE - 60.0:
		_end()


func _place(i: int) -> float:
	return _column.position.y + _blocks[i].position.y


func _reach(i: int) -> void:
	var block: Dictionary = _data()[i]
	if block.has("cue"):
		passed += 1
	if block.has("watching"):
		watching = int(block.watching)
		_count.text = "WATCHING  %d" % watching
	if block.has("ask"):
		question = block
		_left = PATIENCE
		asked.emit((block.answers as Array).map(func(pair: Array) -> String: return pair[0]))


func _end() -> void:
	Facts.put("tv_studio.read." + id())
	fact("read_the_news:" + id())
	_next = _blocks.size()
	finished.emit(id())
	stop()


func _draw() -> void:
	_column.position.y = LINE + 40.0 - _scroll
	_header.text = "%d  %s" % [story + 1, slug()]
	_count.text = "WATCHING  %d" % watching if running or _scroll > 0.0 else "SPEED  %d" % (speed + 1)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_still = 4 # The layout settles over a few frames.


func _button() -> Interactable:
	return get_node(^"Button") as Interactable


func _build_page() -> void:
	var back := ColorRect.new()
	back.color = Color("#07090c")
	back.size = PIXELS
	_view.add_child(back)
	_column = VBoxContainer.new()
	_column.position = Vector2(74, LINE)
	_column.custom_minimum_size.x = PIXELS.x - 100
	_column.size.x = PIXELS.x - 100
	_column.add_theme_constant_override("separation", 34)
	back.add_child(_column)
	var top := ColorRect.new()
	top.color = Color("#14213d")
	top.size = Vector2(PIXELS.x, 50)
	back.add_child(top)
	var stripe := ColorRect.new()
	stripe.color = Color("#d06a28")
	stripe.position.y = 50
	stripe.size = Vector2(PIXELS.x, 5)
	back.add_child(stripe)
	_header = Label.new()
	_header.position = Vector2(20, 2)
	Lettering.apply(_header, "bold", 34, Color("#d9cfb8"))
	back.add_child(_header)
	_count = Label.new()
	_count.position = Vector2(PIXELS.x - 330, 2)
	_count.size.x = 310
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Lettering.apply(_count, "bold", 30, MUSTARD)
	back.add_child(_count)
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(16, LINE + 44), Vector2(50, LINE + 66), Vector2(16, LINE + 88)])
	arrow.color = Color("#f08a3a")
	back.add_child(arrow)


func _line(text: String, tint: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Lettering.apply(label, "sign", 74, Color.WHITE)
	label.add_theme_constant_override("line_spacing", -6)
	label.modulate = tint
	label.visible = not text.is_empty()
	_column.add_child(label)
	return label


## A hood, open behind, on legs wide enough for a camera to nose in between.
func _frame() -> void:
	var half := GLASS / 2.0
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.045, GLASS.y + 0.09, 0.07), 0.012, Vector3(side * (half.x + 0.022), 1.5, 0), "#121316 r0.6")
		var wing := part(Shapes.prism(PackedVector2Array([Vector2(0, -half.y), Vector2(0, half.y + 0.04), Vector2(0.3, half.y + 0.04), Vector2(0.08, -half.y)]), 0.012, Blocks.material("#121316 r0.95")), Vector3(side * (half.x + 0.03), 1.5, 0.03))
		wing.rotation.y = -PI / 2.0
		tube([Vector3(side * (half.x + 0.02), 1.06, 0), Vector3(side * (half.x + 0.02), 0.1, 0)], 0.022, "#5b5e63 r0.4 m0.6")
		tube([Vector3(side * (half.x + 0.02), 0.09, -0.32), Vector3(side * (half.x + 0.02), 0.09, 0.32)], 0.02, "#5b5e63 r0.4 m0.6")
		for end: float in [-0.32, 0.32]:
			cylinder(0.035, 0.03, Vector3(side * (half.x + 0.02), 0.036, end), "#121316 r0.6").rotation.z = PI / 2.0
	rounded(Vector3(GLASS.x + 0.09, 0.045, 0.07), 0.012, Vector3(0, 1.5 + half.y + 0.022, 0), "#121316 r0.6")
	rounded(Vector3(GLASS.x + 0.09, 0.045, 0.07), 0.012, Vector3(0, 1.5 - half.y - 0.022, 0), "#121316 r0.6")
	rounded(Vector3(GLASS.x + 0.1, 0.012, 0.32), 0.004, Vector3(0, 1.5 + half.y + 0.05, 0.16), "#121316 r0.95")
	# The switch box under the glass.
	rounded(Vector3(0.36, 0.12, 0.07), 0.012, Vector3(0, 0.955, 0.0), "#14213d r0.4")
	cylinder(0.022, 0.02, Vector3(0.1, 0.955, 0.04), "#d06a28 r0.3").rotation.x = PI / 2.0
	words("PROMPTER", 0.03, Vector3(-0.05, 0.955, 0.037), Color("#d9cfb8"), "bold")
