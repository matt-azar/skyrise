extends Prop
## Where the numbers come from. Anybody at this desk can call one, their own too.

const FACE := Vector3(0, 0.793, 0.02)

var _station: PropStation
var _number := 0
var _window := 3
var _digits: Label3D
var _at: Label3D
var _keys: Array[Vector3] = []


func _ready() -> void:
	var parts: Array = []
	for i: int in 8:
		var at := Vector3(-0.245 + i * 0.07, 0.8, 0.1)
		_keys.append(at)
		parts.append([Blocks.rounded_mesh(Vector3(0.05, 0.02, 0.04), 0.005, "#efe7d0 r0.4"), WaitingKit.at(at.x, at.y, at.z)])
		var label := words(str(i + 1), 0.024, at + Vector3(0, 0.0105, 0), WaitingKit.INK, "sign")
		label.rotation.x = -PI / 2.0
	for i: int in 2:
		parts.append([Blocks.rounded_mesh(Vector3(0.06, 0.025, 0.05), 0.006, "#c9743a r0.4" if i == 0 else "#3c8482 r0.4"), WaitingKit.at(-0.05 + i * 0.1, 0.8, 0.01)])
		var arrow := words("+" if i == 0 else "\u2212", 0.035, Vector3(-0.05 + i * 0.1, 0.8135, 0.01), Color("efe7d0"), "bold")
		arrow.rotation.x = -PI / 2.0
	parts.append([Blocks.rounded_mesh(Vector3(0.12, 0.03, 0.08), 0.01, "#b8452e r0.35"), WaitingKit.at(0.2, 0.803, 0.01)])
	parts.append([Blocks.box_mesh(Vector3(0.24, 0.08, 0.004), "#120d08 r0.2"), WaitingKit.at(-0.12, 0.835, -0.133)])
	parts.append([Blocks.box_mesh(Vector3(0.1, 0.08, 0.004), "#120d08 r0.2"), WaitingKit.at(0.16, 0.835, -0.133)])
	part(WaitingKit.join(parts), Vector3.ZERO)
	var call_word := words("CALL", 0.026, Vector3(0.2, 0.8185, 0.01), Color("efe7d0"), "sign")
	call_word.rotation.x = -PI / 2.0
	_digits = words("", 0.085, Vector3(-0.12, 0.835, -0.13), Color("ffb23e"), "terminal")
	_at = words("", 0.085, Vector3(0.16, 0.835, -0.13), Color("ffb23e"), "terminal")
	_station = station("Run the numbers", "", Vector3(0.7, 0.3, 0.4), Vector3(0, 0.85, 0), Vector3(0, 1.2, 0.42), Vector3(0, 0.81, -0.02))
	_station.hint = "[W] [S]  Number      [1]-[8]  Window      [Space]  Call it      [9]  Go straight to the last window"
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		var bureau := WaitingBureau.of(self)
		if bureau != null:
			_number = bureau.serving
			_window = bureau.serving_at
		_show())
	_show()


func _show() -> void:
	_digits.text = "%02d" % _number if _number > 0 else "--"
	_at.text = str(_window)


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0 and picked < 8:
		_window = picked + 1
		sound("waiting_button", _keys[picked], -12.0)
	elif picked == 8:
		var bureau := WaitingBureau.of(self)
		if bureau != null and bureau.step() not in ["custody", "held", "kept"]:
			sound("waiting_button", FACE, -8.0, 0.8)
			bureau.skip_ahead()
			Captions.say(self, "(Your folder has gone ahead of you. Window four.)")
			_station.leave()
		return
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		_number = WaitingBureau._wrap(_number + (1 if event.is_action_pressed(&"forward") else -1))
		sound("click", FACE, -18.0, 1.1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		call_it(_number, _window)
	else:
		return
	_show()


func call_it(number: int, window: int) -> void:
	var bureau := WaitingBureau.of(self)
	if bureau == null:
		return
	sound("waiting_button", FACE, -6.0, 0.9)
	if bureau.is_quiet:
		Captions.say(self, "(It lights up. There's nobody left to call.)")
		return
	bureau.call_number(number, window)
	_number = bureau.serving
	if number == int(bureau.memory.get("number", -1)):
		fact("waiting_called_self")
		if bureau.serving_at != window:
			Captions.say(self, "(That's your number. The board corrects you: window %d.)" % bureau.serving_at)
	_window = bureau.serving_at
	_show()
