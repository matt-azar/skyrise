extends RadioFoley
## A wind machine: a slatted drum turned under canvas. The faster it goes, the
## higher the wind.

const GUST_SECONDS := 4.2

var speed := 0.0

var _drum: Node3D
var _crank: Interactable
var _howl: AudioStreamPlayer3D
var _gust := 0.0


func effects() -> PackedStringArray:
	return ["wind:blow"]


func _ready() -> void:
	_drum = pivot(Vector3(0, 0.66, 0))
	for side: float in [-0.3, 0.3]:
		cylinder(0.275, 0.028, Vector3(side, 0, 0), "radio_walnut", _drum).rotation.z = PI / 2.0
		cylinder(0.05, 0.05, Vector3(side * 1.05, 0, 0), "#b08a42 r0.3 m0.9", _drum).rotation.z = PI / 2.0
	for i: int in 16:
		var turn := TAU * i / 16.0
		var slat := rounded(Vector3(0.64, 0.016, 0.05), 0.005, Vector3(0, sin(turn), cos(turn)) * 0.288, "wood", _drum)
		slat.rotation.x = -turn + PI / 2.0
	cylinder(0.014, 0.98, Vector3(0.03, 0, 0), "steel", _drum).rotation.z = PI / 2.0
	rounded(Vector3(0.022, 0.2, 0.04), 0.008, Vector3(0.52, 0.08, 0), "metal_dark", _drum)
	cylinder(0.019, 0.12, Vector3(0.585, 0.165, 0), "radio_walnut", _drum).rotation.z = PI / 2.0
	fuse(_drum)
	_howl = loop("loop_radio_wind", Vector3(0, 0.7, 0), -40.0, 20.0)
	_crank = handle("Hold to crank the wind machine", Vector3(1.2, 0.9, 0.7), Vector3(0.05, 0.62, 0), func(_player: Player) -> void:
		try_out("wind:blow")
		_gust = 0.4)
	add_card(Vector3(-0.2, 0.985, 0.1))
	set_process(false)


func perform(effect: String) -> void:
	super(effect)
	_gust = GUST_SECONDS
	if not _howl.playing:
		_howl.play(randf() * 4.0)
	set_process(true)


func _process(delta: float) -> void:
	_gust -= delta
	var driven := _gust > 0.0 or is_cranked(_crank)
	speed = move_toward(speed, 1.0 if driven else 0.0, delta * (0.75 if driven else 0.42))
	_drum.rotate_x(-speed * 7.5 * delta)
	_howl.volume_db = linear_to_db(maxf(speed, 0.004)) + 2.0
	_howl.pitch_scale = 0.55 + 0.7 * speed
	if speed <= 0.0 and not driven:
		_howl.stop()
		set_process(false)
