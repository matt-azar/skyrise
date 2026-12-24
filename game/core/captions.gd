class_name Captions
extends CanvasLayer
## Words over the game: subtitles, choices in a conversation, and what the
## player is carrying. Any node can call the static functions.

const FADE := 0.4

static var _shown: Captions

var _said: Label
var _choices: Label
var _carried: Label
var _until := 0.0


## Shows a line of speech for some seconds, or until the next one.
static func say(from: Node, text: String, seconds := 0.0) -> void:
	var captions := _find(from)
	captions._said.text = text
	captions._said.modulate.a = 1.0
	captions._until = _now() + (seconds if seconds > 0.0 else 1.6 + text.length() * 0.055)


## Shows numbered answers. An empty list clears them.
static func offer(from: Node, answers: Array) -> void:
	var lines := PackedStringArray()
	for i: int in answers.size():
		lines.append("[%d]  %s" % [i + 1, answers[i]])
	_find(from)._choices.text = "\n".join(lines)


## True while numbered answers are on screen, so number keys mean those.
static func is_asking(from: Node) -> bool:
	return not _find(from)._choices.text.is_empty()


static func hush(from: Node) -> void:
	var captions := _find(from)
	captions._until = 0.0
	captions._said.text = ""
	captions._choices.text = ""


static func carry(from: Node, text: String) -> void:
	_find(from)._carried.text = text


## The line on screen now, for tests.
static func showing(from: Node) -> String:
	return _find(from)._said.text


## Which answer a key press picks, counting from 0, or -1.
static func picked(event: InputEvent) -> int:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code >= KEY_1 and code <= KEY_9:
			return code - KEY_1
		if code >= KEY_KP_1 and code <= KEY_KP_9:
			return code - KEY_KP_1
	return -1


static func _find(from: Node) -> Captions:
	if not is_instance_valid(_shown) or not _shown.is_inside_tree():
		_shown = Captions.new()
		_shown.name = "Captions"
		var player := from.get_tree().get_first_node_in_group(&"player")
		var home: Node = player.get_parent() if player != null else from.get_tree().root
		home.add_child(_shown)
	return _shown


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _init() -> void:
	_said = _label(0.7, 28, HORIZONTAL_ALIGNMENT_CENTER)
	_choices = _label(0.6, 24, HORIZONTAL_ALIGNMENT_LEFT)
	_choices.anchor_left = 0.36
	_choices.anchor_right = 0.95
	_carried = _label(0.93, 22, HORIZONTAL_ALIGNMENT_RIGHT)
	_carried.anchor_right = 0.98


func _process(_delta: float) -> void:
	if not _said.text.is_empty():
		_said.modulate.a = clampf((_until - _now()) / FADE, 0.0, 1.0)
		if _until < _now():
			_said.text = ""


func _label(top: float, font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.anchor_left = 0.18
	label.anchor_right = 0.82
	label.anchor_top = top
	label.anchor_bottom = top
	label.horizontal_alignment = align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	return label
