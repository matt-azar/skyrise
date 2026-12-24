class_name LullGalleryPhone
extends Prop
## A coin telephone on the wall of a booth. A nickel gets the tone. Numbers are dialed
## with digits, or with the letters on the dial.

## The receiver went back on its hook, after this number answered, or "".
signal hung_up(number: String)

const HINT := "[Space]  Drop a nickel     [Q]  Hang up"
const DIAL_HINT := "[0]-[9] or letters  Dial     [Q]  Hang up"
const LETTERS := ["", "", "ABC", "DEF", "GHI", "JKL", "MNO", "PRS", "TUV", "WXY"]
const BLACK := "#0d0c0c r0.22"
const REST := Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3(-0.155, 0.0, 0.085))
## At the edge of sight, as if by the ear.
const LIFTED := Transform3D(Basis(Vector3(0.3, 0.94, 0.16), Vector3(-0.9, 0.24, 0.36), Vector3(0.3, -0.25, 0.92)), Vector3(-0.2, -0.05, 0.25))
## Who answers, a different thing each time until they run out.
const NUMBERS: Dictionary[String, Array] = {
	"8463": [["time_1"], ["time_2"], ["time_3"]], # TIME
	"7246": [["weather"]], # RAIN
	"5825": [["book_1", 0.7, "book_2"]], # LUCK. The winners are the number to dial next.
	"4287": [["hats_1"], ["hats_2"]], # HATS
	"2580": [["wrong"]],
	"8837": [["*hum"]], # TUES
	"4467": [["gin"]], # GINS
}
const SECRET := "4467"

## The second booth is the one with a way through it.
var second := false
var is_lifted := false
var paid := false
var dialed := ""
## The number that last answered, while the receiver is up.
var reached := ""
var visits: Dictionary = {}
var nickel_waiting := true

var _station: PropStation
var _handset: Node3D
var _wheel: Node3D
var _cords: Array[MeshInstance3D] = []
var _tone: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _voice: Voice
var _call := 0
var _tween: Tween
var _coin: MeshInstance3D
var _return: Interactable


func _ready() -> void:
	remember()
	_build()
	var ear := Vector3(-0.1, 0.05, 0.3)
	_tone = loop("loop_jazz_gallery_tone", ear, -24.0, 3.0)
	_hum = loop("jazz_gallery_hum", ear, -6.0, 3.0)
	_hum.finished.connect(func() -> void:
		if is_lifted and reached == "8837":
			_dead())
	_voice = Voice.add_to(self, ear, -2.0)
	_station = station("Pick up the telephone", HINT, Vector3(0.42, 0.34, 0.16), Vector3(0, 0.05, 0.09), Vector3(0, 0.06, 0.47), Vector3(0, 0.0, 0.05))
	_station.began.connect(_pick_up)
	_station.finished.connect(_put_back)
	_station.pressed.connect(_on_pressed)
	_return = handle("Check the coin return", Vector3(0.12, 0.08, 0.1), Vector3(0.055, -0.19, 0.12), _take_nickel)
	_coin.visible = nickel_waiting


func capture() -> Variant:
	return {"visits": visits, "nickel": nickel_waiting}


func restore(state: Variant) -> void:
	visits = ((state as Dictionary).get("visits", {}) as Dictionary).duplicate()
	nickel_waiting = bool((state as Dictionary).get("nickel", true))
	_coin.visible = nickel_waiting


func _pick_up() -> void:
	is_lifted = true
	paid = false
	dialed = ""
	reached = ""
	_move_handset(LIFTED)
	sound("hotel_receiver_up", Vector3.ZERO, -8.0)
	_station.say_hint(HINT)


func _put_back() -> void:
	var number := reached
	is_lifted = false
	_call += 1
	_tone.stop()
	_hum.stop()
	_voice.quiet()
	Captions.hush(self)
	if not is_inside_tree():
		return
	_move_handset(REST)
	sound("hotel_receiver_down", Vector3.ZERO, -8.0)
	if paid: # It always comes back.
		paid = false
		nickel_waiting = true
		_coin.visible = true
		sound("hotel_coin", Vector3(0.05, -0.19, 0.1), -10.0, 1.1)
	hung_up.emit(number)


## A nickel in the slot, and the line wakes up.
func pay() -> void:
	if paid or not is_lifted:
		return
	paid = true
	if Hands.has(self, "nickel"):
		Hands.of(_station.player).discard()
	sound("hotel_coin", Vector3(0, 0.15, 0.1), -6.0)
	_station.say_hint(DIAL_HINT)
	var call := _call
	await get_tree().create_timer(0.7, false).timeout
	if call == _call and is_lifted and dialed.is_empty():
		_tone.play()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	if event.is_action_pressed(&"fire") and bool(_station.get(&"_armed")) and not paid:
		pay()
		return
	var digit := _digit(event)
	if digit >= 0:
		dial(digit)


static func _digit(event: InputEvent) -> int:
	if not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return -1
	var code := (event as InputEventKey).physical_keycode
	if code >= KEY_0 and code <= KEY_9:
		return code - KEY_0
	if code >= KEY_KP_0 and code <= KEY_KP_9:
		return code - KEY_KP_0
	if code >= KEY_A and code <= KEY_Z:
		for i: int in LETTERS.size():
			if (LETTERS[i] as String).contains(char(code)):
				return i
	return -1


func dial(digit: int) -> void:
	if not is_lifted or dialed.length() >= 4 or dialed == "0" or (_tween != null and _tween.is_running()):
		return
	_tone.stop()
	dialed += str(digit)
	var shown := PackedStringArray()
	for i: int in 4:
		shown.append(dialed[i] if i < dialed.length() else "_")
	Captions.say(self, "  ".join(shown), 12.0)
	var turn := deg_to_rad(90.0 + 28.0 * ((digit + 9) % 10))
	_tween = create_tween()
	_tween.tween_property(_wheel, ^"rotation:z", -turn, 0.1 + turn * 0.045).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(sound.bind("hotel_dial", Vector3(0, 0, 0.1), -10.0, 1.9 - turn * 0.16))
	_tween.tween_property(_wheel, ^"rotation:z", 0.0, 0.08 + turn * 0.07)
	if dialed.length() == 4 or dialed == "0":
		_tween.tween_callback(_connect_to.bind(dialed))


func _connect_to(number: String) -> void:
	if not is_lifted:
		return
	if number == "0": # She answers for nothing.
		reached = number
		_run([0.4, "operator", 0.5, _dead])
		return
	if not paid:
		_run([0.3, func() -> void:
			dialed = ""
			_station.say_hint("It wants a nickel.     " + HINT)])
		return
	var ring := func() -> void: sound("hotel_ringback", Vector3(-0.1, 0.05, 0.3), -12.0)
	if not NUMBERS.has(number):
		_run([0.4, ring, 3.0, ring, 2.6, "none", 0.4, _dead])
		return
	var said: Array = NUMBERS[number]
	var turn := int(visits.get(number, 0))
	visits[number] = turn + 1
	reached = number
	fact("jazz_phone_" + number)
	var steps: Array = (said[turn % said.size()] as Array).duplicate()
	if number == SECRET and not second:
		steps = ["gin_wrong"]
	if steps[0] == "*hum":
		_run([0.4, ring, 3.0, func() -> void:
			_hum.play()
			Captions.say(self, "(Somebody is humming.)", 8.0)])
		return
	_run([0.4, ring, 2.4] + steps + [0.6, _dead])


## The other end has gone. The player may dial again.
func _dead() -> void:
	dialed = ""
	Captions.hush(self)
	if is_lifted:
		_tone.play()


## Pauses, lines and calls, one after another, until the receiver goes down.
func _run(steps: Array) -> void:
	_call += 1
	var call := _call
	for step: Variant in steps:
		if step is Callable:
			(step as Callable).call()
		elif step is String:
			_voice.speak("jazz_gallery/" + String(step))
			await _voice.said
		else:
			await get_tree().create_timer(float(step), false).timeout
		if call != _call or not is_inside_tree():
			return


func _take_nickel(by: Player) -> void:
	sound("click", _return.position, -12.0, 0.8)
	if not nickel_waiting:
		Captions.say(self, "Empty.")
		return
	nickel_waiting = false
	_coin.visible = false
	var held := Held.new(&"nickel", "Nickel", Vector3(0.022, 0.003, 0.022))
	held.verb = "Flip it"
	held.on_use = func(_by: Player) -> void:
		Captions.say(held, ["Heads.", "Tails."].pick_random())
		Sounds.play(held, "hotel_coin", Vector3.ZERO, -16.0, 1.3)
	held.pose = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(65)), Vector3(0.16, -0.17, -0.38))
	held.add_child(_nickel())
	Hands.of(by).take(held)


static func _nickel() -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = Blocks.cylinder_mesh(Vector3(0.0212, 0.002, 0.0212), "#c9c8c4 r0.3 m1")
	made.position.y = 0.0015
	return made


# --- Shape


func _build() -> void:
	var still := pivot(Vector3.ZERO)
	rounded(Vector3(0.21, 0.42, 0.11), 0.018, Vector3(0, 0.0, 0.055), BLACK, still)
	rounded(Vector3(0.235, 0.46, 0.012), 0.004, Vector3(0, 0, 0.006), "#5a3a24 r0.42", still)
	rounded(Vector3(0.19, 0.1, 0.014), 0.005, Vector3(0, 0.145, 0.112), "#c9c8c4 r0.25 m1", still)
	for i: int in 3: # Five, ten and twenty-five cents.
		var x := (i - 1) * 0.056
		cylinder(0.019 - 0.002 * i, 0.004, Vector3(x, 0.15, 0.12), "#8f8e8a r0.4 m1", still).rotation.x = PI / 2.0
		box(Vector3(0.004, 0.024, 0.004), Vector3(x, 0.15, 0.1225), "#050505 r1", still)
		words(["5", "10", "25"][i], 0.011, Vector3(x, 0.115, 0.1195), Color("151515"), "sign", still)
	var face := pivot(Vector3(0, 0.02, 0.112), still)
	cylinder(0.066, 0.01, Vector3(0, 0, 0.004), "#c9c8c4 r0.25 m1", face).rotation.x = PI / 2.0
	HotelPanel.add(face, "plate.png", Vector2(0.118, 0.118), Vector3(0, 0, 0.0095))
	_wheel = pivot(Vector3(0, 0, 0.013), face)
	HotelPanel.add(_wheel, "wheel.png", Vector2(0.118, 0.118), Vector3.ZERO)
	box(Vector3(0.006, 0.022, 0.004), Vector3(0.047, -0.034, 0.016), "#c9c8c4 r0.25 m1", face).rotation.z = deg_to_rad(55)
	words("CO 5-1470", 0.008, Vector3(0, 0, 0.0155), Color("1c1814"), "typed", face)
	words("LIFT.  DROP A NICKEL.  DIAL.", 0.0085, Vector3(0, -0.075, 0.1115), Color("d8d2c0"), "sign", still)
	# The cup that coins fall into.
	rounded(Vector3(0.086, 0.052, 0.03), 0.008, Vector3(0.045, -0.165, 0.115), "#c9c8c4 r0.25 m1", still)
	box(Vector3(0.062, 0.032, 0.004), Vector3(0.045, -0.163, 0.1295), "#0a0a0a r1", still)
	_coin = part(Blocks.cylinder_mesh(Vector3(0.0212, 0.002, 0.0212), "#c9c8c4 r0.3 m1"), Vector3(0.045, -0.168, 0.133))
	_coin.rotation.x = deg_to_rad(70)
	# What to dial, for people who dial words.
	var card := pivot(Vector3(0, 0.31, 0.004), still)
	rounded(Vector3(0.25, 0.125, 0.006), 0.002, Vector3.ZERO, "#e6dabd r0.8", card)
	var list := words("ABC 2    DEF 3    GHI 4\nJKL 5    MNO 6    PRS 7\nTUV 8    WXY 9    OPER 0", 0.0145, Vector3(0, 0, 0.0036), Color("2a1a10"), "typed", card)
	list.shaded = true
	# The hook.
	tube([Vector3(-0.09, 0.07, 0.06), Vector3(-0.13, 0.07, 0.06), Vector3(-0.135, 0.07, 0.08)], 0.006, "#c9c8c4 r0.25 m1", still)
	tube([Vector3(-0.09, -0.07, 0.06), Vector3(-0.13, -0.07, 0.06), Vector3(-0.135, -0.07, 0.08)], 0.006, "#c9c8c4 r0.25 m1", still)
	_handset = pivot(Vector3.ZERO)
	_handset.transform = REST
	tube([Vector3(-0.085, -0.004, 0), Vector3(-0.05, 0.014, 0), Vector3(0, 0.02, 0), Vector3(0.05, 0.014, 0), Vector3(0.085, -0.004, 0)], 0.0125, BLACK, _handset)
	for side: float in [-1.0, 1.0]:
		var cup := pivot(Vector3(side * 0.092, -0.008, 0), _handset)
		cup.rotation.z = side * 0.35
		lathe([Vector2(0.0, -0.026), Vector2(0.027, -0.028), Vector2(0.03, -0.02), Vector2(0.024, 0.006), Vector2(0.012, 0.018)], Vector3.ZERO, BLACK, cup)
	_cords.append(tube(_cord(Vector3(-0.155, -0.1, 0.085)), 0.0035, "#2a1a14 r0.9"))
	_cords.append(tube(_cord(LIFTED * Vector3(-0.1, -0.01, 0)), 0.0035, "#2a1a14 r0.9"))
	_cords[1].visible = false


static func _cord(to: Vector3) -> Array[Vector3]:
	var from := Vector3(-0.09, -0.19, 0.05)
	var low := Vector3(-0.17, -0.42, 0.09)
	var path: Array[Vector3] = []
	for i: int in 13:
		var part := i / 12.0
		path.append(from.lerp(low, part).lerp(low.lerp(to, part), part))
	return path


func _move_handset(to: Transform3D) -> void:
	var from := _handset.transform
	_cords[0].visible = not is_lifted
	_cords[1].visible = is_lifted
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(part: float) -> void:
		_handset.transform = from.interpolate_with(to, part), 0.0, 1.0, 0.35)
