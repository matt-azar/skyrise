class_name PlantSwitchboard
extends Prop
## The marble switchboard over the generator hall. Its main switch feeds every
## level of the basement. Opening it stops the generators, and starting them again
## takes four steps: prime, spin up, match the needle, close the breaker.
## The lever beside the board (autostart.gd) does all of it by itself.

enum Step { RUNNING, STOPPING, PRIME, SPIN, MATCH, LIGHTING }

const EYE := Vector3(0, 1.72, 2.05)
const RAIL := Vector3(1.2, 1.9, 5.1) # Where the camera goes to watch the hall.
const MAIN := Vector3(0, 1.02, 0.1)
const GREEN := Vector2(0.95, 1.05) # Of full speed.
const HOLD_GREEN := 0.8
const PRIMING := 1.7
const NEAR_ENOUGH := 0.3 # Radians from the top of the synchroscope.
const SLOW_ENOUGH := 1.3 # Radians each second.
const DRIFT := 15.0 # How fast the needle goes round for how wrong the speed is.
## Feeders, the panel each is on, and what is heard when it is switched.
const FEEDERS: Array[Array] = [
	["GARAGE", -4.0], ["FREIGHT", -3.0], ["HALLS", -2.0], ["VAULT", 2.0], ["SUBWAY", 3.0], ["WATERWORKS", 4.0],
]

var step := Step.RUNNING
var phase := 2.0
var primed := 0.0

var _works: PlantWorks
var _basement: Basement
var _station: PropStation
var _pull: Interactable
var _blades: Node3D
var _valve: Node3D
var _governor: Node3D
var _needle: Node3D
var _speed: PlantDial
var _prime: PlantDial
var _volts: PlantDial
var _lamps: Array[MeshInstance3D] = []
var _mains: Array[MeshInstance3D] = []
var _own_light: OmniLight3D
var _feeders: Array[Node3D] = []
var _feeder_lamps: Array[MeshInstance3D] = []
var _shut: Array[bool] = [true, true, true, true, true, true, false]
var _steam_sound: AudioStreamPlayer3D
var _out := 0.0
var _look_out := false
var _in_green := 0.0
var _tick := 0
var _told := Step.LIGHTING


func _ready() -> void:
	remember()
	_works = PlantWorks.of(self)
	_basement = Basement.of(self)
	_build_board()
	_build_desk()
	for i: int in FEEDERS.size() + 1:
		_build_feeder(i)
	_station = station("Stand at the switchboard", "", Vector3(2.4, 0.5, 0.5), Vector3(0, 1.12, 1.3), EYE, Vector3(0, 1.5, 0))
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_station.pressed.connect(_on_pressed)
	_pull = handle("Open the main switch", Vector3(0.7, 1.1, 0.4), MAIN + Vector3(0, 0.5, 0.1), func(_player: Player) -> void: throw_main())
	_steam_sound = loop("loop_plant_steam", Vector3(-0.8, 1, 1.2), -20.0, 12.0)
	_own_light = lamp(Vector3(0, 2.5, 1.5), Color("ffcf8a"), 1.1, 5.5)
	_works.settled.connect(_on_settled)
	_basement.power_changed.connect(_on_power)
	step = Step.RUNNING if _basement.power() else Step.PRIME
	_show_main(_basement.power(), true)
	_describe()


func capture() -> Variant:
	return {"feeders": _shut.duplicate()}


func restore(state: Variant) -> void:
	for i: int in _shut.size():
		if _shut[i] != bool(state.feeders[i]):
			_switch_feeder(i, true)


## Opens the main switch if it is closed.
func throw_main() -> void:
	if not _basement.power() or _works.busy:
		return
	step = Step.STOPPING
	_show_main(false)
	_sparks()
	sound("plant_knife", MAIN + Vector3.UP * 0.6, 0.0)
	_look_out = _station.in_use()
	primed = 0.0
	fact("plant_main_switch")
	_works.cut()
	_describe()


## Closes the breaker if the needle is near the top and slow. Returns whether it held.
func try_breaker() -> bool:
	if step != Step.MATCH:
		return false
	var off := absf(wrapf(phase, -PI, PI))
	if off < NEAR_ENOUGH and absf(_rate()) < SLOW_ENOUGH:
		step = Step.LIGHTING
		_show_main(true)
		_look_out = _station.in_use()
		_works.close()
		_describe()
		return true
	sound("plant_trip", MAIN, -3.0)
	_sparks()
	_works.drive = clampf(_works.speed + (0.05 if randf() < 0.5 else -0.05), 0.93, 1.07)
	phase = wrapf(phase + PI * 0.7, -PI, PI)
	_station.say_hint("The breaker opened again. Close it when the needle comes slowly to the top.")
	return false


func _rate() -> float:
	return (_works.speed - 1.0) * DRIFT


func _build_board() -> void:
	var made := BowlingAssembly.new()
	made.text("TOWER LIGHT, HEAT & POWER", 0.17, Vector3(0, 2.77, 0.102), "#d9b566 r0.35 m0.7", "deco")
	# The main switch: two jaws above, two hinges below.
	made.rounded(Vector3(0.72, 1.16, 0.03), 0.01, MAIN + Vector3(0, 0.5, -0.03), "#2c3032 r0.45")
	for x: float in [-0.33, 0.33]:
		for y: float in [-0.05, 1.05]:
			made.cylinder(0.022, 0.014, MAIN + Vector3(x, y, -0.012), PlantKit.BRASS, Vector3(90, 0, 0), 8)
	for x: float in [-0.2, 0.0, 0.2]:
		for y: float in [0.0, 0.82]:
			made.rounded(Vector3(0.11, 0.15, 0.022), 0.006, MAIN + Vector3(x, y, 0.0), "#a5622f r0.3 m0.8")
			for side: float in [-1.0, 1.0]:
				made.rounded(Vector3(0.012, 0.13, 0.1), 0.004, MAIN + Vector3(x + side * 0.028, y, 0.05), "#a5622f r0.3 m0.8")
			made.cylinder(0.011, 0.076, MAIN + Vector3(x, y, 0.06), PlantKit.BRASS, Vector3(0, 0, 90), 8)
			made.cylinder(0.017, 0.016, MAIN + Vector3(x, y + (0.052 if y > 0.1 else -0.052), 0.016), PlantKit.BRASS, Vector3(90, 0, 0), 6)
		# A porcelain fuse under each pole.
		made.lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.03, 0.012), Vector2(0.021, 0.024), Vector2(0.021, 0.096), Vector2(0.03, 0.108), Vector2(0.026, 0.12), Vector2(0, 0.12)], MAIN + Vector3(x, -0.3, 0.03), "#d9d5c6 r0.2", Vector3.ZERO, 12)
		for y: float in [-0.312, -0.168]:
			made.rounded(Vector3(0.042, 0.02, 0.03), 0.004, MAIN + Vector3(x, y, 0.01), PlantKit.BRASS)
	made.text("MAIN", 0.09, MAIN + Vector3(0, 1.13, -0.03), "#d9b566 r0.35 m0.7", "deco")
	# The synchroscope's face.
	var at := Vector3(1, 2.06, 0.05)
	made.lathe([Vector2(0, 0), Vector2(0.31, 0), Vector2(0.31, 0.05), Vector2(0.28, 0.065), Vector2(0.265, 0.04)], at, PlantKit.BRASS, Vector3(90, 0, 0), 32)
	made.cylinder(0.265, 0.004, at + Vector3(0, 0, 0.04), "#14181a r0.4", Vector3(90, 0, 0), 32)
	for i: int in 24:
		var way := Vector3(sin(TAU * i / 24.0), cos(TAU * i / 24.0), 0)
		made.box(Vector3(0.006, 0.03, 0.002), at + way * 0.24 + Vector3(0, 0, 0.044), "#63c46f r0.5 g1" if i in [23, 0, 1] else "#d8cfb0 r0.5", Vector3(0, 0, -15.0 * i))
	made.text("SLOW", 0.032, at + Vector3(-0.13, -0.09, 0.043), "#d8cfb0 r0.5", "sign")
	made.text("FAST", 0.032, at + Vector3(0.13, -0.09, 0.043), "#d8cfb0 r0.5", "sign")
	made.text("SYNCHROSCOPE", 0.045, Vector3(1, 1.7, 0.052), "#1a1814 r0.6", "deco")
	made.text("SPEED", 0.045, Vector3(-1, 1.7, 0.052), "#1a1814 r0.6", "deco")
	for x: float in [0.86, 1.14]:
		made.cylinder(0.055, 0.03, Vector3(x, 1.55, 0.065), PlantKit.BRASS, Vector3(90, 0, 0))
	for x: float in [-0.12, 0.12]:
		made.cylinder(0.045, 0.03, Vector3(x, 2.36, 0.065), PlantKit.BRASS, Vector3(90, 0, 0))
	for i: int in FEEDERS.size():
		var x := float(FEEDERS[i][1])
		made.rounded(Vector3(0.32, 0.46, 0.02), 0.008, Vector3(x, 1.4, 0.06), "#2c3032 r0.45")
		for dx: float in [-0.137, 0.137]:
			for y: float in [1.19, 1.61]:
				made.cylinder(0.011, 0.01, Vector3(x + dx, y, 0.072), PlantKit.BRASS, Vector3(90, 0, 0), 8)
		for y: float in [1.27, 1.55]:
			for side: float in [-0.07, 0.07]:
				made.rounded(Vector3(0.05, 0.05, 0.014), 0.004, Vector3(x + side, y, 0.076), "#a5622f r0.3 m0.8")
				for cheek: float in [-0.013, 0.013]:
					made.rounded(Vector3(0.008, 0.066, 0.05), 0.003, Vector3(x + side + cheek, y, 0.105), "#a5622f r0.3 m0.8")
				made.cylinder(0.009, 0.042, Vector3(x + side, y, 0.11), PlantKit.BRASS, Vector3(0, 0, 90), 8)
		for side: float in [-0.07, 0.07]:
			made.cylinder(0.02, 0.07, Vector3(x + side, 1.205, 0.09), "#d9d5c6 r0.2", Vector3(0, 0, 90), 10)
		made.rounded(Vector3(0.62, 0.12, 0.012), 0.004, Vector3(x, 1.74, 0.056), "#151716 r0.42")
		made.text(FEEDERS[i][0], 0.06, Vector3(x, 1.74, 0.063), "#e0bf74 r0.5", "deco")
	made.box(Vector3(0.2, 0.28, 0.02), Vector3(4.2, 0.62, 0.06), "#24282a r0.4")
	made.text("B10", 0.05, Vector3(4.2, 0.83, 0.052), "#4c3a22 r0.6", "hand")
	part(made.build(), Vector3.ZERO)
	_blades = pivot(MAIN + Vector3(0, 0, 0.05))
	var blades := BowlingAssembly.new()
	for x: float in [-0.2, 0.0, 0.2]:
		blades.box(Vector3(0.036, 0.92, 0.05), Vector3(x, 0.43, 0), "#c07a3e r0.25 m0.85")
	blades.box(Vector3(0.56, 0.07, 0.05), Vector3(0, 0.74, 0.045), PlantKit.BLACK)
	blades.cylinder(0.024, 0.26, Vector3(0, 0.74, 0.17), PlantKit.BRASS, Vector3(90, 0, 0))
	blades.lathe([Vector2(0, 0), Vector2(0.036, 0.01), Vector2(0.044, 0.09), Vector2(0.03, 0.17), Vector2(0, 0.18)], Vector3(0, 0.74, 0.38), "#6e1a12 r0.3", Vector3(90, 0, 0))
	part(blades.build(), Vector3.ZERO, _blades)
	_needle = pivot(at + Vector3(0, 0, 0.05))
	var hand := BowlingAssembly.new()
	hand.prism(PackedVector2Array([Vector2(-0.016, -0.08), Vector2(0.016, -0.08), Vector2(0.006, 0.215), Vector2(-0.006, 0.215)]), 0.004, Vector3.ZERO, "#f1e6c6 r0.4 g0.6")
	hand.cylinder(0.026, 0.012, Vector3.ZERO, PlantKit.BRASS, Vector3(90, 0, 0))
	part(hand.build(), Vector3.ZERO, _needle)
	_speed = PlantKit.dial(self, Vector3(-1, 2.06, 0.05), 0.26, "RPM", [0, 25, 50, 75, 100, 125], Vector2(0.76, 0.84))
	_prime = PlantKit.dial(self, Vector3(-1.32, 1.36, 0.05), 0.15, "STEAM", ["SHUT", "OPEN"], Vector2(0.75, 1.0))
	_volts = PlantKit.dial(self, Vector3(-0.72, 1.36, 0.05), 0.15, "VOLTS", [0, 60, 120], Vector2(0.75, 0.9))
	for x: float in [0.86, 1.14]:
		_lamps.append(part(Shapes.sphere(Vector3.ONE * 0.08, null, 14), Vector3(x, 1.55, 0.09)))
	for x: float in [-0.12, 0.12]:
		_mains.append(part(Shapes.sphere(Vector3.ONE * 0.065, null, 14), Vector3(x, 2.36, 0.09)))


func _build_desk() -> void:
	var still := BowlingAssembly.new()
	for words_at: Array in [["STEAM", -0.8], ["GOVERNOR", 0.0], ["TRIM", 0.8]]:
		still.box(Vector3(0.4, 0.004, 0.07), Vector3(words_at[1], 0.873, 1.52), PlantKit.BRASS)
		still.text(words_at[0], 0.045, Vector3(words_at[1], 0.877, 1.52), "#1a1814 r0.6", "deco", Vector3(-90, 0, 0))
	still.cylinder(0.05, 0.12, Vector3(-0.8, 0.93, 1.25), PlantKit.BRASS)
	still.cylinder(0.06, 0.06, Vector3(0, 0.9, 1.25), PlantKit.BRASS)
	still.lathe([Vector2(0, 0), Vector2(0.105, 0), Vector2(0.11, 0.008), Vector2(0.092, 0.016), Vector2(0, 0.018)], Vector3(0.8, 0.868, 1.25), PlantKit.BRASS)
	still.lathe([Vector2(0.052, 0), Vector2(0.058, 0.012), Vector2(0.05, 0.05), Vector2(0.03, 0.058), Vector2(0, 0.06)], Vector3(0.8, 0.886, 1.25), PlantKit.BLACK, Vector3.ZERO, 10)
	still.box(Vector3(0.008, 0.006, 0.05), Vector3(0.8, 0.947, 1.226), PlantKit.BRASS)
	part(still.build(), Vector3.ZERO)
	_valve = pivot(Vector3(-0.8, 1.0, 1.25))
	var turned := part(PlantKit.works("handwheel"), Vector3.ZERO, _valve)
	turned.scale = Vector3.ONE * 0.33
	turned.rotation_degrees.x = -90.0
	_governor = pivot(Vector3(0, 0.92, 1.25))
	var lever := BowlingAssembly.new()
	lever.cylinder(0.014, 0.3, Vector3(0, 0.15, 0), PlantKit.STEEL)
	lever.ball(Vector3.ONE * 0.075, Vector3(0, 0.31, 0), PlantKit.BLACK)
	part(lever.build(), Vector3.ZERO, _governor)


## The last one is low on the panel, has no lamp to speak of, and starts open.
func _build_feeder(i: int) -> void:
	var odd := i == FEEDERS.size()
	var at := Vector3(4.2, 0.54, 0.1) if odd else Vector3(float(FEEDERS[i][1]), 1.27, 0.1)
	var tall := 0.17 if odd else 0.32
	var blade := pivot(at)
	var made := BowlingAssembly.new()
	for side: float in ([-0.03, 0.03] if odd else [-0.07, 0.07]):
		made.box(Vector3(0.016, tall, 0.03), Vector3(side, tall / 2.0, 0.01), "#c07a3e r0.25 m0.85")
	made.box(Vector3(0.1 if odd else 0.2, 0.03, 0.025), Vector3(0, tall * 0.88, 0.03), PlantKit.BLACK)
	made.cylinder(0.011, 0.05, Vector3(0, tall * 0.88, 0.065), PlantKit.BRASS, Vector3(90, 0, 0), 8)
	made.lathe([Vector2(0, 0), Vector2(0.016, 0.005), Vector2(0.022, 0.03), Vector2(0.017, 0.055), Vector2(0.021, 0.07), Vector2(0, 0.08)], Vector3(0, tall * 0.88, 0.085), "#6b4527 r0.5", Vector3(90, 0, 0), 10)
	part(made.build(), Vector3.ZERO, blade)
	_feeders.append(blade)
	_feeder_lamps.append(part(Shapes.sphere(Vector3.ONE * (0.03 if odd else 0.055), null, 12), at + (Vector3(0.0, 0.225, -0.03) if odd else Vector3(0.24, 0.3, -0.03))))
	handle("Switch", Vector3(0.24 if odd else 0.4, tall + 0.14, 0.24), at + Vector3(0, tall / 2.0, 0.05), func(_player: Player) -> void: _switch_feeder(i, false))
	_show_feeder(i, true)


func _switch_feeder(i: int, quietly: bool) -> void:
	_shut[i] = not _shut[i]
	_show_feeder(i, quietly)
	if quietly:
		return
	sound("plant_relay", _feeders[i].position, -4.0)
	if i < FEEDERS.size():
		Captions.say(self, "%s: %s." % [String(FEEDERS[i][0]).capitalize(), "on" if _shut[i] else "off"])
		return
	_works.below = _shut[i]
	Captions.say(self, "B10: %s." % ("on" if _shut[i] else "off"))


func _show_feeder(i: int, quietly: bool) -> void:
	var turn := 0.0 if _shut[i] else 1.0
	if quietly:
		_feeders[i].rotation.x = turn
	else:
		create_tween().tween_property(_feeders[i], "rotation:x", turn, 0.16)
	_light(_feeder_lamps[i], _shut[i] and (_basement.power() or i == FEEDERS.size()))


func _light(bulb: MeshInstance3D, on: bool, tint := "#ffb14a") -> void:
	bulb.material_override = Blocks.material(tint + " r0.4 g3.2" if on else "#3a2c1c r0.25")


func _show_main(closed: bool, quietly := false) -> void:
	var turn := 0.0 if closed else 1.05
	if quietly:
		_blades.rotation.x = turn
	else:
		create_tween().tween_property(_blades, "rotation:x", turn, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pull.enabled = closed
	for bulb: MeshInstance3D in _mains:
		_light(bulb, closed, "#ff5a3a")


func _sparks() -> void:
	sound("plant_spark", MAIN + Vector3.UP * 0.8, -4.0)
	var made := PlantKit.sparks(self, MAIN + Vector3(0, 0.84, 0.08), Vector3(0, 0.4, 1))
	made.one_shot = true
	made.emitting = true
	var flash := lamp(MAIN + Vector3(0, 0.9, 0.5), Color("bfe0ff"), 7.0, 6.0)
	var tween := create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)
	tween.tween_interval(1.0)
	tween.tween_callback(made.queue_free)


func _on_began() -> void:
	if step == Step.SPIN or step == Step.MATCH:
		step = Step.PRIME
	_told = Step.LIGHTING
	_out = 0.0
	_look_out = false
	_describe()


func _on_finished() -> void:
	_works.drive = -1.0 if not _works.busy else _works.drive
	_steam_sound.stop()
	if step in [Step.SPIN, Step.MATCH]:
		step = Step.PRIME


func _on_settled(on: bool) -> void:
	step = Step.RUNNING if on else Step.PRIME
	await get_tree().create_timer(1.4, false).timeout
	_look_out = false
	_describe()


## Also when somebody else did it, such as the lever.
func _on_power(on: bool) -> void:
	if on:
		step = Step.RUNNING
		_show_main(true)
		_look_out = false
	elif step == Step.RUNNING: # Cut from somewhere else.
		step = Step.PRIME
		primed = 0.0
		_show_main(false)
	for i: int in _shut.size():
		_show_feeder(i, true)
	_describe()


func _describe() -> void:
	if not _station.in_use():
		return
	match step:
		Step.RUNNING:
			_station.say_hint("[Space]  Open the main switch      [Esc]  Step back")
		Step.STOPPING, Step.LIGHTING:
			_station.say_hint("")
		Step.PRIME:
			_station.say_hint("1 of 3     Hold [Space]  Open the steam valve")
		Step.SPIN:
			_station.say_hint("2 of 3     Hold [Space]  Speed up. Let go in the green")
		Step.MATCH:
			_station.say_hint("3 of 3     [A] [D]  Slower, faster      [Space]  Close the breaker when the needle is slow and at the top")


func _on_pressed(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire") or not _station.is_held() or _out > 0.4:
		return
	match step:
		Step.RUNNING:
			throw_main()
		Step.MATCH:
			try_breaker()


func _process(delta: float) -> void:
	if not PlantKit.is_near(self, 30.0):
		return
	var speed := _works.speed
	_speed.follow(speed * 0.8, delta, 0.003)
	_volts.follow(speed * 0.82, delta, 0.003)
	_prime.show_value(1.0 if step == Step.RUNNING or step == Step.LIGHTING or step == Step.MATCH or step == Step.SPIN else primed)
	_own_light.light_energy = lerpf(_own_light.light_energy, 0.5 if _basement.power() else 1.9, 1.0 - exp(-2.0 * delta))
	_show_sync(delta)
	if not _station.in_use():
		return
	_move_view(delta)
	match step:
		Step.PRIME:
			_do_prime(delta)
		Step.SPIN:
			_do_spin(delta)
		Step.MATCH:
			_do_match(delta)


## The needle turns at the difference in speed. The two lamps are brightest when it points down.
func _show_sync(delta: float) -> void:
	if step == Step.MATCH:
		phase = wrapf(phase + _rate() * delta, -PI, PI)
	elif step in [Step.RUNNING, Step.LIGHTING]:
		phase = lerp_angle(phase, 0.0, 1.0 - exp(-6.0 * delta))
	elif _works.speed > 0.05:
		phase = wrapf(phase - minf((1.0 - _works.speed) * 9.0, 9.0) * delta, -PI, PI)
	_needle.rotation.z = -phase
	var bright := absf(sin(phase / 2.0)) if step in [Step.SPIN, Step.MATCH] and _works.speed > 0.6 else 0.0
	for bulb: MeshInstance3D in _lamps:
		_light(bulb, bright > 0.45, "#fff0c0")


func _move_view(delta: float) -> void:
	_out = move_toward(_out, 1.0 if _look_out else 0.0, delta / 1.5)
	var part_way := smoothstep(0.0, 1.0, _out)
	var board := Basis.looking_at(Vector3(0, 1.62, 0) - EYE)
	var turn := lerpf(0.0, PI, part_way)
	var tilt := lerpf(board.get_euler().x, -0.13, part_way)
	_station.view.transform = Transform3D(Basis.from_euler(Vector3(tilt, turn, 0)), EYE.lerp(RAIL, part_way) - _station.position)


func _do_prime(delta: float) -> void:
	if _works.busy or _look_out:
		return
	var held := _station.is_held()
	_steam_sound.volume_db = -14.0
	if held != _steam_sound.playing:
		_steam_sound.playing = held
	if held:
		primed = minf(primed + delta / PRIMING, 1.0)
		_valve.rotation.y -= delta * 4.0
		if primed >= 1.0:
			step = Step.SPIN
			_in_green = 0.0
			_works.drive = _works.speed
			_station._armed = false # Let go before the next step counts.
			sound("plant_detent", _valve.position, -4.0)
			_describe()


func _do_spin(delta: float) -> void:
	var held := _station.is_held()
	if held != _steam_sound.playing:
		_steam_sound.playing = held
	_governor.rotation.x = lerpf(_governor.rotation.x, -0.6 if held else 0.35, 1.0 - exp(-8.0 * delta))
	_works.drive = clampf(_works.drive + delta * (0.3 if held else -0.055), 0.0, 1.3)
	if _works.drive >= 1.29: # The governor will not have it.
		sound("plant_hiss", _governor.position, -4.0)
		_works.drive = 0.6
		_station._armed = false
	_in_green = _in_green + delta if _works.speed > GREEN.x and _works.speed < GREEN.y else 0.0
	if _in_green > HOLD_GREEN:
		step = Step.MATCH
		_steam_sound.stop()
		phase = 2.4
		_works.drive = 1.05 if _works.speed > 1.0 else 0.95
		sound("plant_detent", _governor.position, -4.0, 1.2)
		_describe()


func _do_match(delta: float) -> void:
	var way := Input.get_axis(&"left", &"right")
	if way != 0.0:
		_works.drive = clampf(_works.drive + way * delta * 0.045, 0.9, 1.1)
		_tick += 1
		if _tick % 12 == 0:
			sound("plant_tick", Vector3(0.8, 0.9, 1.25), -12.0)
