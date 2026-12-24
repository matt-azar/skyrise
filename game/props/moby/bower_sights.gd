extends Prop
## What Sir Clifford Constable meant to charge for: "twopence for a peep at the
## whispering gallery in the spinal column; threepence to hear the echo in the
## hollow of his cerebellum; and sixpence for the unrivalled view from his
## forehead". Here they are free. Also the jaw that hangs over everyone.

const TAIL := Vector3(6.75, 1.24, 0.7)
const HEAD := Vector3(-3.05, 2.05, 0)
const JAW := Vector3(-1.7, 3.28, 4.05)
const EYE := Vector3(-3.95, 3.72, 0.0)

var swinging := 0.0

var _voice: Voice
var _next := 0
var _jaw: Node3D
var _view: PropStation
var _look := Vector2.ZERO


func _ready() -> void:
	_voice = Voice.add_to(self, HEAD, -6.0)
	_voice.earshot = 16.0
	handle("Whisper into the spine", Vector3(0.3, 0.45, 0.4), TAIL + Vector3(0.2, 0.0, 0.0), _whisper)
	handle("Knock on the back of the skull", Vector3(0.35, 0.6, 0.7), HEAD + Vector3(-0.1, -0.45, 0), _knock)
	# A ladder against the skull, and the view from the top of it
	for x: float in [-0.19, 0.19]:
		tube([Vector3(-4.5 + x, 0.0, -1.62), Vector3(-4.5 + x * 0.85, 2.55, -1.06)] as Array[Vector3], 0.024, "#6a5238 r0.8")
	for i: int in 8:
		var t := (i + 0.6) / 8.4
		tube([Vector3(-4.70, 2.55 * t, -1.62 + 0.56 * t), Vector3(-4.30, 2.55 * t, -1.62 + 0.56 * t)] as Array[Vector3], 0.016, "#7a6248 r0.8")
	_view = station("See the view from his forehead", "[Mouse]  Look round      [Esc]  Climb down", Vector3(0.6, 1.9, 0.5), Vector3(-4.5, 1.2, -1.45), EYE, EYE + Vector3(4, -0.9, 0.3))
	_view.began.connect(func() -> void:
		_look = Vector2(-1.52, -0.22)
		_turn()
		sound("moby_bower_ladder", Vector3(-4.5, 1.0, -1.4), -10.0)
		Captions.say(self, "“and sixpence for the unrivalled view from his forehead”", 4.0))
	_view.pressed.connect(_on_pressed)
	_hang_jaw()
	set_process(false)


func _hang_jaw() -> void:
	_jaw = pivot(JAW + Vector3(0, 1.9, 0))
	MobyBower.add(self, "skeleton/jaw", MobyBower.bone(self), Vector3(0, -1.9, 0), _jaw).rotation = Vector3(0, 0, 0.05)
	var cord := "#8f7a55 r0.95"
	for x: float in [-0.9, 0.35]:
		tube([Vector3(x, -1.98, 0.1), Vector3(x, -1.84, 0.13), Vector3(x * 0.4, -0.9, 0), Vector3(0, 0.25, 0)] as Array[Vector3], 0.011, cord, _jaw)
		tube([Vector3(x, -1.98, -0.1), Vector3(x, -1.84, -0.13), Vector3(x * 0.4, -0.9, 0)] as Array[Vector3], 0.011, cord, _jaw)
	tube([Vector3(0.1, -1.95, 0), Vector3(0.12, -2.6, 0.02), Vector3(0.1, -2.72, 0)] as Array[Vector3], 0.007, cord, _jaw)
	ball(0.03, Vector3(0.1, -2.74, 0), "#6e2a22 r0.8", _jaw)
	handle("Set the jaw swinging", Vector3(0.3, 0.75, 0.3), JAW + Vector3(0.1, -0.6, 0), func(_player: Player) -> void:
		swinging = 14.0
		set_process(true)
		sound("moby_bower_jaw", JAW, -5.0)
		Captions.say(self, "It hangs “like the hair-hung sword that so affrighted Damocles”.", 4.0))


func _process(delta: float) -> void:
	swinging = maxf(swinging - delta, 0.0)
	var hard := smoothstep(0.0, 9.0, swinging)
	var now := Time.get_ticks_msec() * 0.001
	_jaw.rotation = Vector3(0.05 * sin(now * 2.1) * hard, 0.10 * sin(now * 1.1) * hard, 0.03 * sin(now * 2.4 + 1.0) * hard)
	if swinging <= 0.0:
		_jaw.rotation = Vector3.ZERO
		set_process(false)


## It runs up the bones, and something at the other end has heard.
func _whisper(_player: Player) -> void:
	sound("moby_bower_whisper", TAIL, -8.0)
	for i: int in 4:
		await get_tree().create_timer(0.32).timeout
		if not is_inside_tree():
			return
		sound("moby_bower_whisper", TAIL.lerp(Vector3(0, 2.75, 0), (i + 1) / 4.0) if i < 3 else HEAD, -16.0 - 2.0 * i, 0.9 - 0.06 * i)
	await get_tree().create_timer(1.1).timeout
	if is_inside_tree():
		_voice.speak("moby_bower/spine_%d" % (_next % 4 + 1))
		_next += 1


func _knock(_player: Player) -> void:
	sound("moby_bower_knock", HEAD, -4.0)
	Captions.say(self, "Threepence. The echo goes round the hollow of his cerebellum and comes back older.", 5.0)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_look -= (event as InputEventMouseMotion).screen_relative * 0.0018 * Settings.mouse_sensitivity
		_look = Vector2(clampf(_look.x, -3.0, 0.2), clampf(_look.y, -1.1, 0.5))
		_turn()


func _turn() -> void:
	_view.view.global_transform = Transform3D(global_basis * Basis(Vector3.UP, _look.x) * Basis(Vector3.RIGHT, _look.y), to_global(EYE))
