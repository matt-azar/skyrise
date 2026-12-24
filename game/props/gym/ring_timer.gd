class_name GymRingTimer
extends GymRingProp
## The round timer: three minutes of work and one of rest, for as long as anybody
## lasts. Green is work, amber the last ten seconds, red is rest.
##
## The origin is on the floor at the wall.

const WORK := 180.0
const REST := 60.0
const LAMPS: Array[Color] = [Color("3f8f5f"), Color("f2b632"), Color("e4572e")]
const HEIGHT := 2.36

var going := false
var working := true
var round_now := 1
var left := WORK

var _lamps: Array[StandardMaterial3D] = []
var _digits: Label3D
var _round: Label3D
var _button: Interactable
var _warned := false


func _ready() -> void:
	for i: int in 3:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = LAMPS[i].darkened(0.45)
		glass.roughness = 0.25
		glass.emission = LAMPS[i]
		_lamps.append(glass)
		part(Shapes.sphere(Vector3(0.13, 0.13, 0.07), glass, 18), Vector3(-0.36 + i * 0.16, HEIGHT + 0.16, 0.115))
	_digits = words("", 0.2, Vector3(0, HEIGHT - 0.065, 0.118), Color("ffb469"), "terminal")
	_round = words("", 0.062, Vector3(0.3, HEIGHT + 0.16, 0.118), Color("f1ece0"), "bold")
	rounded(Vector3(0.05, 0.05, 0.03), 0.012, Vector3(0, 1.3, 0.05), "#e4572e r0.4")
	_button = handle("", Vector3(0.2, 0.24, 0.1), Vector3(0, 1.3, 0.05), func(_by: Player) -> void: start(not going))
	set_process(false)
	_show()


func start(now := true) -> void:
	going = now
	working = true
	round_now = 1
	left = WORK
	_warned = false
	sound("button", Vector3(0, 1.3, 0.05), -8.0)
	if going:
		_ring()
		fact("gym_ring_timer")
	set_process(going)
	_show()


func _process(delta: float) -> void:
	var before := ceili(left)
	left -= delta
	if working and left <= 10.0 and not _warned:
		_warned = true
		sound(S + "clapper", Vector3(0, HEIGHT, 0.1), 0.0)
	if left <= 0.0:
		working = not working
		if working:
			round_now += 1
		left = WORK if working else REST
		_warned = false
		_ring()
	if ceili(left) != before:
		_show()


func _ring() -> void:
	sound(S + "bell", Vector3(0, HEIGHT, 0.1), 3.0)
	GymClub.tell(self, &"bell")


func _show() -> void:
	var on := -1
	if going:
		on = 2 if not working else (1 if left <= 10.0 else 0)
	for i: int in 3:
		_lamps[i].emission_enabled = i == on
		_lamps[i].emission_energy_multiplier = 1.8
	var seconds := ceili(left)
	_digits.text = "%d:%02d" % [seconds / 60, seconds % 60]
	_round.text = ("ROUND %d" % round_now if working else "REST") if going else "ROUND"
	_button.prompt = "Stop the round timer" if going else "Start the round timer"
