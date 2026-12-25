extends Prop
## The desk that calls the numbers. The player can call any number, their own too.

const FACE := Vector3(0, 0.793, 0.02)

var _station: PropStation
var _number := 0
var _window := 3
var _digits: Label3D
var _at: Label3D
var _keys: Array[Vector3] = []


func _ready() -> void:
	for i: int in 8:
		var at := Vector3(-0.245 + i * 0.07, 0.8, 0.1)
		_keys.append(at)
		var label := words(str(i + 1), 0.024, at + Vector3(0, 0.0105, 0), WaitingKit.INK, "sign")
		label.rotation.x = -PI / 2.0
	for i: int in 2:
		var arrow := words("+" if i == 0 else "\u2212", 0.035, Vector3(-0.05 + i * 0.1, 0.8135, 0.01), Color("efe7d0"), "bold")
		arrow.rotation.x = -PI / 2.0
	var call_word := words("CALL", 0.026, Vector3(0.2, 0.8185, 0.01), Color("efe7d0"), "sign")
	call_word.rotation.x = -PI / 2.0
	_digits = words("", 0.085, Vector3(-0.12, 0.835, -0.13), Color("ffb23e"), "terminal")
	_at = words("", 0.085, Vector3(0.16, 0.835, -0.13), Color("ffb23e"), "terminal")
	_station = station("Run the numbers", "", Vector3(0.7, 0.3, 0.4), Vector3(0, 0.85, 0), Vector3(0, 1.2, 0.42), Vector3(0, 0.81, -0.02))
	_station.hint = "[W] [S]  Number      [1]-[8]  Window      [Space]  Call it      [9]  Skip to window 4"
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
			Captions.say(self, "(Your folder has been sent to window 4.)")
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
		Captions.say(self, "(There are no more numbers to call.)")
		return
	bureau.call_number(number, window)
	_number = bureau.serving
	if number == int(bureau.memory.get("number", -1)):
		fact("waiting_called_self")
		if bureau.serving_at != window:
			Captions.say(self, "(That is your number. The board has changed the window to %d.)" % bureau.serving_at)
	_window = bureau.serving_at
	_show()
