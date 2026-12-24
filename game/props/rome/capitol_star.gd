class_name RomeCapitolStar
extends Prop
## The star in the floor under the oculus. Cassius stood out in the storm on purpose,
## and here the player can too. The third time, it answers.

const EYE := Vector3(0, 1.62, 0.3)
const REST := 3.2 # Seconds between flashes, always.

var bared := 0
var struck := 0

var _station: PropStation
var _voice: Voice
var _wait := 0.0
var _sway := 0.0


func _ready() -> void:
	_station = station("Stand under the open sky", "[Space]  Bare your breast to the thunder      [Esc]  Think better of it",
			Vector3(1.1, 0.06, 1.1), Vector3(0, 0.05, 0), EYE, Vector3(0, 7.05, -0.75))
	_station.pressed.connect(_press)
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		set_process(false)
		if _voice.is_inside_tree(): # Not when the whole floor is going.
			_voice.quiet())
	_voice = Voice.add_to(self, Vector3(0.4, 1.5, 0.4))
	remember()
	set_process(false)


func _begin() -> void:
	bared = 0
	_wait = 0.8
	set_process(true)


func _press(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and _wait <= 0.0:
		dare()


func dare() -> void:
	var oculus := RomeCapitol.other(self, "CapitolOculus") as RomeCapitolOculus
	if oculus != null and not oculus.is_open:
		_wait = 1.0
		Captions.say(self, "The shutters are closed. Even lightning needs to be let in. There is a chain by the door.", 4.5)
		return
	var rome := Rome.of(self)
	_wait = REST
	bared += 1
	sound("rome_capitol_cloth", EYE, -4.0)
	if rome != null:
		rome.strike([0.55, 0.8, 1.0][mini(bared, 3) - 1])
	match bared:
		1:
			_voice.speak("rome_capitol_night/bosom")
		2:
			_voice.speak("rome_capitol_night/flash")
		3:
			struck += 1
			bared = 0
			if oculus != null:
				oculus.spark()
			sound("rome_capitol_clap", Vector3(0, 6, 0), -6.0)
			RomeCapitol.saw(self, "thunder")
			_answer()


func _answer() -> void:
	await get_tree().create_timer(2.6, false).timeout
	if _station.in_use():
		_voice.speak("rome_capitol_night/pleasing")
	Rome.play(self, "1.3")


func _process(delta: float) -> void:
	_wait -= delta
	_sway += delta
	var at := EYE + Vector3(sin(_sway * 0.6) * 0.012, sin(_sway * 0.9) * 0.008, 0)
	_station.aim(global_transform * Transform3D(Basis.looking_at(Vector3(sin(_sway * 0.31) * 0.1, 7.05, -0.75) - at, Vector3.FORWARD), at))


func capture() -> Dictionary:
	return {"struck": struck}


func restore(state: Dictionary) -> void:
	struck = int(state.get("struck", 0))
