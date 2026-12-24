class_name MoonSuitsCell
extends MoonSuitsWorks
## The fuel cells: two valves and a start button. They make the station's water by the way.

const VALVE_Y := 1.50

var _wheels: Array[Node3D] = [] # Oxygen, hydrogen
var _valves: Array[Interactable] = []
var _hands: Array[Node3D] = []
var _button: Node3D
var _hum: AudioStreamPlayer3D
var _drop: MeshInstance3D
var _water: MeshInstance3D
var _run := -1.0 # 0 stopped, 1 at speed
var _time := 0.0


func _ready() -> void:
	for i: int in 3:
		_hands.append(needle(Vector3(-0.24 + 0.24 * i, 1.60, 0.657), 0.085, ["TEMP", "VOLTS", "GAS"][i]))
	step_plate(1, Vector3(-0.9, 1.66, 0.657))
	step_plate(3, Vector3(0.40, 1.45, 0.657))
	for i: int in 2:
		var x := -0.72 + 0.27 * i
		_wheels.append(wheel(Vector3(x, VALVE_Y, 0.72), 0.075, SAGE_DARK if i == 0 else ORANGE))
		cylinder(0.014, 0.08, Vector3(x, VALVE_Y, 0.68), STEEL).rotation.x = PI / 2.0
		tape(["OXYGEN", "HYDROGEN"][i], 0.02, Vector3(x, 1.395, 0.658))
		_valves.append(handle("", Vector3(0.22, 0.24, 0.2), Vector3(x, VALVE_Y, 0.72), func(_player: Player) -> void: _turn(i)))
	_button = pivot(Vector3(0.52, 1.47, 0.665))
	cylinder(0.042, 0.03, Vector3(0, 0, 0.012), ORANGE, _button).rotation.x = PI / 2.0
	tape("START", 0.026, Vector3(0.52, 1.395, 0.658))
	handle("Start the fuel cell", Vector3(0.2, 0.2, 0.14), Vector3(0.52, 1.47, 0.69), func(_player: Player) -> void: _start())
	tape("TWO GASES IN. POWER AND WATER OUT.", 0.024, Vector3(-0.3, 1.265, 0.612))
	tape("THIS IS WHERE THE COFFEE STARTS", 0.013, Vector3(0.75, 0.375, 0.668))
	_drop = ball(0.008, Vector3(0.75, 0.25, 0.655), "#e4efec r0.05 a0.7")
	_water = cylinder(0.04, 0.11, Vector3(0.75, 0.19, 0.62), "#dcebe6 r0.05 a0.45")
	_hum = loop("loop_moon_suits_air", Vector3(0, 0.8, 0.3), -14.0, 9.0)
	_hum.pitch_scale = 1.5
	join()


func _turn(which: int) -> void:
	if board == null:
		return
	var open := not (board.oxygen if which == 0 else board.hydrogen)
	if not open and board.cell: # It holds them open while it runs.
		sound("moon_suits_click", _wheels[which].position, -8.0, 0.7)
		Captions.say(self, "It won't close while the cell is running. Sensible.")
		return
	sound("moon_suits_valve", _wheels[which].position, -5.0, 1.0 if which == 0 else 1.12)
	board.set_valve(which == 0, open)


func _start() -> void:
	var tween := create_tween()
	tween.tween_property(_button, "position:z", 0.655, 0.06)
	tween.tween_property(_button, "position:z", 0.665, 0.12)
	if board == null or board.cell:
		sound("moon_suits_click", _button.position, -8.0)
		if board != null:
			Captions.say(self, "It's running. Listen.")
		return
	var next := board.next_step()
	if board.start_cell():
		sound("moon_suits_catch", Vector3(0, 0.9, 0.5), -2.0)
	else:
		sound("moon_suits_stall", Vector3(0, 0.9, 0.5), -4.0)
		Captions.say(self, "It coughs. " + MoonSuitsBoard.STEPS[next])


func _on_power() -> void:
	if board == null:
		return
	var open: Array[bool] = [board.oxygen, board.hydrogen]
	for i: int in 2:
		var turned := 0.0 if open[i] else TAU * 0.75
		if _run < 0.0:
			_wheels[i].rotation.z = turned
		elif not is_equal_approx(_wheels[i].rotation.z, turned):
			turn_to(_wheels[i], "rotation:z", turned, 0.7)
		_valves[i].prompt = ("Close the %s" if open[i] else "Open the %s") % ["oxygen", "hydrogen"][i]
	if _run < 0.0:
		_run = 1.0 if board.cell else 0.0
	set_process(true)


func _process(delta: float) -> void:
	if board == null:
		return
	_time += delta
	var goal := 1.0 if board.cell else 0.0
	_run = move_toward(_run, goal, delta / 2.4)
	if _run > 0.02 and not _hum.playing and is_near(12.0):
		_hum.play()
	elif _hum.playing and (_run <= 0.02 or not is_near(14.0)):
		_hum.stop()
	_hum.pitch_scale = lerpf(0.4, 1.5, _run)
	_hum.volume_db = -14.0 + linear_to_db(maxf(_run, 0.01))
	var shiver := 0.004 * sin(_time * 21.0) * _run
	point(_hands[0], 0.12 + 0.5 * _run + shiver)
	point(_hands[1], 0.58 * _run + shiver)
	point(_hands[2], (0.36 if board.oxygen else 0.0) + (0.36 if board.hydrogen else 0.0) + shiver)
	var t := fposmod(_time, 1.9) # The drops fall slowly here.
	_drop.visible = _run > 0.9 and t < 0.32
	_drop.position.y = 0.25 - 0.5 * MoonBase.GRAVITY * t * t
	if _run == goal and not is_near(8.0):
		set_process(false)
		_idle()


## Asleep until somebody comes near again.
func _idle() -> void:
	while is_inside_tree() and not is_processing():
		await get_tree().create_timer(0.5, false).timeout
		if is_inside_tree() and is_near(8.0):
			set_process(true)
