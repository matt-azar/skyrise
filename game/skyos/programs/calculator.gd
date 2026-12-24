extends SkyProgram
## A desk calculator with a paper tape.

const KEYS: Array[String] = [
	"C", "±", "%", "÷",
	"7", "8", "9", "×",
	"4", "5", "6", "-",
	"1", "2", "3", "+",
	"0", ".", "⌫", "=",
]
const TYPED := {"/": "÷", "*": "×", "x": "×", "c": "C", ",": ".", "\r": "=", "\n": "="}
const MOST_DIGITS := 12
const TAPE_LINES := 40

## What the display shows.
var shown := "0"

var _held := 0.0
var _waiting := "" # The sum to do when the next number is in.
var _fresh := true # The next digit starts a new number.
var _last_by := 0.0 # So = can repeat the last sum.
var _last_sum := ""
var _display: Label
var _tape: Label
var _roll := ScrollContainer.new()


func _build() -> void:
	focus_mode = Control.FOCUS_ALL
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 12)
	fill(halves, 12)
	var machine := VBoxContainer.new()
	machine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	machine.size_flags_stretch_ratio = 1.7
	machine.add_theme_constant_override("separation", 12)
	halves.add_child(machine)
	var glass := SkyLook.panel(Color("1a1408"), 6, 16, 2)
	_display = SkyLook.label("0", 58, SkyLook.AMBER, "terminal")
	_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_display.clip_text = true
	glass.add_child(_display)
	machine.add_child(glass)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	machine.add_child(grid)
	for id: String in KEYS:
		var key := SkyLook.button("DEL" if id == "⌫" else id, press.bind(id))
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key.size_flags_vertical = Control.SIZE_EXPAND_FILL
		key.add_theme_font_size_override("font_size", 30 if id != "⌫" else 22)
		if id == "=":
			key.add_theme_stylebox_override("normal", SkyLook.box(SkyLook.DEEP_AMBER, 6))
		elif id in "÷×-+":
			key.add_theme_color_override("font_color", SkyLook.AMBER)
		grid.add_child(key)
	var paper := SkyLook.panel(SkyLook.PAPER, 2, 12, 10)
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(paper)
	_tape = SkyLook.label("", 20, SkyLook.PAPER_INK, "typed")
	_tape.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tape.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tape.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roll.add_child(_tape)
	paper.add_child(_roll)
	_tape.text = memory().get("tape", "")
	_roll_down()


func _take_keys() -> void:
	grab_focus()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	var letter := char((event as InputEventKey).unicode).to_lower() if event.unicode > 0 else ""
	match (event as InputEventKey).keycode:
		KEY_ENTER, KEY_KP_ENTER:
			letter = "="
		KEY_BACKSPACE:
			letter = "⌫"
		KEY_DELETE:
			letter = "C"
	letter = TYPED.get(letter, letter)
	if not letter.is_empty() and letter in KEYS:
		press(letter)
		accept_event()


func press(id: String) -> void:
	match id:
		"C":
			shown = "0"
			_held = 0.0
			_waiting = ""
			_last_sum = ""
			_fresh = true
		"±":
			if shown != "0":
				shown = shown.trim_prefix("-") if shown.begins_with("-") else "-" + shown
		"%":
			shown = _plain(shown.to_float() / 100.0)
			_fresh = true
		"⌫":
			shown = shown.left(-1) if not _fresh and shown.trim_prefix("-").length() > 1 else "0"
		"÷", "×", "-", "+":
			if not _waiting.is_empty() and not _fresh:
				_work_out(shown.to_float())
			_held = shown.to_float()
			_waiting = id
			_last_sum = ""
			_fresh = true
		"=":
			if not _waiting.is_empty():
				_last_sum = _waiting
				_last_by = shown.to_float()
			elif not _last_sum.is_empty():
				_held = shown.to_float()
				_waiting = _last_sum
			if not _waiting.is_empty():
				_work_out(_last_by)
				_waiting = ""
			_fresh = true
		_:
			if _fresh:
				shown = "0"
				_fresh = false
				_last_sum = _last_sum if not _waiting.is_empty() else ""
			if id == "." and "." in shown:
				return
			if shown.length() < MOST_DIGITS:
				shown = id if shown == "0" and id != "." else shown + id
	_display.text = shown


func _work_out(by: float) -> void:
	var from := _held
	if _waiting == "÷" and is_zero_approx(by):
		shown = "Error"
	else:
		match _waiting:
			"÷":
				_held /= by
			"×":
				_held *= by
			"-":
				_held -= by
			"+":
				_held += by
		shown = _plain(_held)
	var lines := _tape.text.split("\n", false)
	lines.append_array([_plain(from), "%s  %s" % [_waiting, _plain(by)], "=  " + shown])
	_tape.text = "\n".join(lines.slice(maxi(0, lines.size() - TAPE_LINES)))
	memory()["tape"] = _tape.text
	_roll_down()


func _roll_down() -> void:
	await get_tree().process_frame
	if is_inside_tree():
		_roll.scroll_vertical = 100000


## A number that fits the display, without needless zeros.
func _plain(number: float) -> String:
	if absf(number) >= 1e12:
		return "%.5fe%d" % [number / pow(10.0, floorf(log(absf(number)) / log(10.0))), floori(log(absf(number)) / log(10.0))]
	var text := "%.8f" % number
	text = text.rstrip("0").trim_suffix(".")
	if text == "-0":
		return "0"
	return text.left(MOST_DIGITS + 1).trim_suffix(".")
