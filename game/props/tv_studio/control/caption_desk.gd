extends TvDeskPanel
## The caption keyboard. It types onto the station's title cards, and can put
## the same words on air as a name strap. The origin is on the desk top.

var net: TvNet
var slate: TvSlate


func _ready() -> void:
	remember()
	net = TvNet.of(self)
	slate = TvSlate.new()
	net.add_picture(&"slate", "Slate", slate)
	lay_face(Vector3(0, 0.055, 0.14), 9.0)
	open_desk("Type a caption", "Type     [Tab]  Next page     [Up] [Down]  Line     [Esc]  Step back", Vector3(0.86, 0.5, 0.56), Vector3(0, 0.24, 0),
			Vector3(0, 0.56, 0.62), Vector3(0, 0.2, -0.08))
	desk.name = "CaptionDesk"
	desk.field_of_view = 64.0
	desk.began.connect(func() -> void: slate.typing = 0)
	desk.finished.connect(func() -> void: slate.typing = -1)
	var tube := TvScreen.make(&"slate", Vector2(0.4, 0.225))
	tube.position = Vector3(0, 0.27, -0.045)
	tube.rotation.x = deg_to_rad(-8)
	add_child(tube)
	for i: int in TvSlate.PAGES.size():
		var name_print: String = ["TITLE", "CLOCK", "STAND BY", "BE BACK", "TONIGHT", "NIGHT"][i]
		add_key(StringName("page_%d" % i), Vector2(-0.355 + (i % 2) * 0.07, 0.045 - (i / 2) * 0.042), Vector2(0.064, 0.034), name_print,
				TvSlate.NAMES[TvSlate.PAGES[i]], 0.0105)
	add_key(&"send", Vector2(0.325, 0.045), Vector2(0.12, 0.034), "TO PREVIEW", "Line the slate up", 0.0125)
	add_key(&"strap", Vector2(0.325, 0.003), Vector2(0.12, 0.034), "USE AS STRAP", "Put these words on the name strap", 0.0115)
	add_key(&"clear", Vector2(0.294, -0.039), Vector2(0.057, 0.034), "CLEAR", "Clear the page", 0.0115)
	add_key(&"reset", Vector2(0.357, -0.039), Vector2(0.057, 0.034), "RESET", "Put back the usual words", 0.0115)
	light(&"send", &"green")
	light(&"strap", &"amber")
	_show()


func capture() -> Variant:
	var words_now := {}
	for id: StringName in slate.lines:
		words_now[String(id)] = slate.lines[id]
	return {"page": String(slate.page), "lines": words_now}


func restore(state: Variant) -> void:
	for id: String in state.lines:
		if slate.lines.has(StringName(id)):
			slate.lines[StringName(id)] = (state.lines[id] as Array).duplicate()
	if StringName(state.page) in TvSlate.PAGES:
		slate.turn_to(StringName(state.page))
	_show()


func _show() -> void:
	for i: int in TvSlate.PAGES.size():
		light(StringName("page_%d" % i), &"amber" if slate.page == TvSlate.PAGES[i] else &"off")


func _key_pressed(id: StringName) -> void:
	match id:
		&"send":
			net.choose_preview(&"slate")
		&"strap":
			var lines: Array = slate.lines[slate.page]
			net.set_caption(lines[0], lines[1])
		&"clear":
			slate.clear()
		&"reset":
			slate.start_over()
		_:
			slate.turn_to(TvSlate.PAGES[int(String(id).get_slice("_", 1))])
	_show()


## Typing. Every letter goes to the slate, so no key here does anything else.
func _shortcut(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null:
		return false
	if not key.pressed:
		return true
	match key.keycode:
		KEY_TAB:
			slate.turn_to(TvSlate.PAGES[posmod(TvSlate.PAGES.find(slate.page) + (-1 if key.shift_pressed else 1), TvSlate.PAGES.size())])
			_show()
		KEY_UP, KEY_DOWN, KEY_ENTER, KEY_KP_ENTER:
			slate.typing = (slate.typing + 1) % slate.line_count()
		KEY_BACKSPACE:
			slate.rub_out()
		_:
			if key.unicode >= 32 and key.unicode != 127:
				slate.type(char(key.unicode))
			else:
				return true
	Sounds.play(self, "click", face.position, -20.0, randf_range(1.2, 1.5))
	return true
