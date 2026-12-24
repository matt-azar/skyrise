class_name RomeTiberCalendar
extends Prop
## The month of March in wax: thirty-one holes and a bronze pin. It stands at the 14th.
## Pressed in at the 15th, it is the Ides everywhere: the storm comes up, the soothsayer
## changes his answer, and somebody has left a mantle on Caesar's chair. Any other day
## puts it off. The day is `Rome.memory["day"]`, and the news is "ides" {"on": true}.

const IDES := 15
const ACROSS := 0.062
const HINT := "[A] [D]  Move the pin      [Space]  Press it in      [Esc]  Leave it"
const REMARKS: Dictionary[int, String] = {
	1: "The Kalends. The rent is due.",
	7: "The Nones. Nothing happens on the Nones.",
	14: "The 14th. There is still time to stay at home.",
	16: "The 16th. A day for speeches.",
	17: "The 17th. Somebody reads a will.",
	31: "The 31st. Nobody plans this far.",
}

var board: PropStation
var day := 14

var _pin: Node3D
var _over := 14
var _face: Node3D
var _tween: Tween


func _ready() -> void:
	_face = pivot(Vector3(0, 0.93, 0))
	_face.rotation.x = -0.42
	rounded(Vector3(0.58, 0.50, 0.035), 0.01, Vector3(0, 0.25, -0.02), "#4d331f r0.7", _face)
	rounded(Vector3(0.52, 0.44, 0.02), 0.006, Vector3(0, 0.25, -0.002), "#6f2019 r0.38", _face)
	words("MARTIVS", 0.042, Vector3(0, 0.43, 0.0095), Color("d9b878"), "serif_bold", _face)
	for one: int in range(1, 32):
		var at := _hole(one)
		var marked := one in [1, 7, IDES]
		var pit := cylinder(0.0075, 0.002, at + Vector3(0, 0, 0.0085), "#1d0705 r0.8", _face)
		pit.rotation.x = PI / 2.0
		words({1: "KAL", 7: "NON", IDES: "EID"}.get(one, str(one)), 0.019 if marked else 0.017, at + Vector3(0, -0.021, 0.0095), Color("f0d9a0") if marked else Color("c08a68"), "serif_bold" if marked else "serif", _face)
	_pin = pivot(Vector3.ZERO, _face)
	var shaft := cylinder(0.0045, 0.05, Vector3(0, 0, 0.018), "#b8923f r0.35 m0.9", _pin)
	shaft.rotation.x = PI / 2.0
	ball(0.012, Vector3(0, 0, 0.045), "#b8923f r0.3 m0.9", _pin)
	var eye := _face.transform * Vector3(0, 0.27, 0.62)
	board = station("Set the day", HINT, Vector3(0.62, 0.62, 0.3), Vector3(0, 1.12, 0.0), eye, _face.transform * Vector3(0, 0.25, 0))
	board.pressed.connect(_on_pressed)
	board.finished.connect(func() -> void:
		_over = day
		_place(true))
	_place(true)
	remember()


func _hole(one: int) -> Vector3:
	return Vector3(((one - 1) % 7 - 3) * ACROSS, 0.365 - floorf((one - 1) / 7.0) * 0.068, 0)


func _place(pressed_in: bool) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_pin, ^"position", _hole(_over) + Vector3(0, 0, 0.0 if pressed_in else 0.028), 0.14)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and not event.is_echo():
		_place(true)
		sound("rome_tiber_peg", Vector3(0, 1.2, 0))
		if _over != day:
			_set_day(_over)
		return
	var step := 0
	if event.is_action_pressed(&"right"):
		step = 1
	elif event.is_action_pressed(&"left"):
		step = -1
	elif event.is_action_pressed(&"back"):
		step = 7
	elif event.is_action_pressed(&"forward"):
		step = -7
	if step != 0 and _over + step >= 1 and _over + step <= 31:
		_over += step
		_place(false)
		sound("rome_tiber_peg", Vector3(0, 1.2, 0), -14.0, 1.6)


func _set_day(to: int) -> void:
	var was := day
	day = to
	var rome := Rome.of(self)
	if day == IDES:
		Captions.say(self, "It is the Ides of March.", 3.5)
	else:
		Captions.say(self, String(REMARKS.get(day, "The wax has nothing to say about it.")))
	if rome == null:
		return
	rome.memory["day"] = day
	if day == IDES:
		rome.memory["storm_before_ides"] = rome.storm
		rome.set_storm(1.0)
		rome.strike(1.0)
		rome.tell(&"ides", {"on": true})
	elif was == IDES:
		rome.set_storm(float(rome.memory.get("storm_before_ides", 0.7)))
		rome.tell(&"ides", {"on": false})


func capture() -> Dictionary:
	return {"day": day}


func restore(state: Dictionary) -> void:
	day = clampi(int(state.get("day", day)), 1, 31)
	_over = day
	_place(true)
