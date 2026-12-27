class_name MoonSuitsBoard
extends MoonSuitsWorks
## The breaker board, and what everything in the works depends on: the fuel cell, its valves,
## its coolant and the main switch. Opening the main puts the station on batteries, and
## five numbered steps bring it back. Nothing ever fails by itself.

signal changed

enum {AIR, WATER, HEAT, LIGHTS, LAB, GALLEY}

const NAMES: Array[String] = ["AIR", "WATER", "HEAT", "LIGHTS", "LAB", "GALLEY"]
const COOLANT := 40.0 # Pounds that the cell needs.
const BREAKER_GAP := 0.228 # As in tools/floors/moon_suits.py
const LOST := 12.0 # What is left in the pipes when it stops.
const STEPS: Array[String] = ["", "Step 1: Open both valves on the fuel cell.", "Step 2: Pump the coolant to 40 pounds.", "Step 3: Start the fuel cell.", "Step 4: Close the main switch.", "Step 5: Switch on all six breakers."]

var oxygen := true
var hydrogen := true
var coolant := 55.0
var cell := true
var main := true
var breakers: Array[bool] = [true, true, true, true, true, true]

var _blade: Node3D
var _main_handle: Interactable
var _toggles: Array[Node3D] = []
var _beads: Array[StandardMaterial3D] = []
var _hands: Array[Node3D] = []
var _shares: Array[float] = [0.0, 0.0, 0.0]
var _lamps: Array[OmniLight3D] = []
var _red: OmniLight3D
var _panel: StandardMaterial3D
var _red_look: StandardMaterial3D
var _told := true


func _ready() -> void:
	add_to_group(&"moon_suits_board")
	sign_words("STATION POWER", 0.07, Vector3(-0.42, 2.15, 0.171), PALE)
	for i: int in 3:
		_hands.append(needle(Vector3(0.36 * i, 1.76, 0.172), 0.13, ["VOLTS", "AMPS", "HOURS"][i]))
	step_plate(4, Vector3(-0.86, 1.78, 0.172))
	step_plate(5, Vector3(-0.26, 1.42, 0.172))
	tape("MAIN", 0.04, Vector3(-0.66, 1.78, 0.172))
	tape("BREAKERS", 0.03, Vector3(-0.07, 1.42, 0.172))
	# The knife switch
	_blade = pivot(Vector3(-0.68, 1.02, 0.205))
	for x: float in [-0.09, 0.09]:
		box(Vector3(0.022, 0.40, 0.010), Vector3(x, 0.20, 0), "#c08a4a r0.3 m0.8", _blade)
	rounded(Vector3(0.24, 0.045, 0.03), 0.01, Vector3(0, 0.41, 0.006), BLACK, _blade)
	rounded(Vector3(0.05, 0.05, 0.13), 0.02, Vector3(0, 0.41, 0.08), ORANGE, _blade)
	_main_handle = handle("", Vector3(0.46, 0.8, 0.26), Vector3(-0.68, 1.27, 0.22), func(_player: Player) -> void: throw_main(not main))
	for i: int in 6:
		var x := -0.26 + BREAKER_GAP * i
		sign_words(NAMES[i], 0.03, Vector3(x, 0.92, 0.175))
		_beads.append(bead(Vector3(x, 1.24, 0.197), 0.011))
		var toggle := pivot(Vector3(x, 1.13, 0.193))
		rounded(Vector3(0.05, 0.03, 0.07), 0.008, Vector3(0, 0, 0.035), PANEL, toggle)
		_toggles.append(toggle)
		handle("Switch the %s breaker" % NAMES[i].to_lower(), Vector3(0.16, 0.34, 0.14), Vector3(x, 1.12, 0.23), func(_player: Player) -> void: throw_breaker(i, not breakers[i]))
	# The room's own light, which goes with its breaker. From the board, +Z is west and +X south.
	_panel = StandardMaterial3D.new()
	_panel.emission_enabled = true
	_panel.emission = Color("f0f5ee")
	_red_look = StandardMaterial3D.new()
	_red_look.emission_enabled = true
	_red_look.emission = Color("ff5a20")
	for z: float in [1.52, 4.32]:
		rounded(Vector3(1.3, 0.06, 0.36), 0.02, Vector3(2.85, 2.87, z), ALUMINUM)
		box(Vector3(1.22, 0.012, 0.30), Vector3(2.85, 2.836, z), PANEL).material_override = _panel
		var light := lamp(Vector3(2.85, 2.5, z), Color("f0f5ee"), 1.5, 7.0)
		_lamps.append(light)
	rounded(Vector3(0.2, 0.1, 0.12), 0.03, Vector3(-1.2, 2.3, 0.06), ALUMINUM)
	ball(0.055, Vector3(-1.2, 2.25, 0.12), PANEL).material_override = _red_look
	_red = lamp(Vector3(1.2, 2.3, 2.0), Color("ff7a3a"), 0.75, 8.0)
	remember()
	_show(true)
	join()


func is_live(circuit: int) -> bool:
	return main and breakers[circuit]


## The station's lights are on.
func is_on() -> bool:
	return is_live(LIGHTS)


## What comes next in the restart, from 1 to 5, or 0 when all is well.
func next_step() -> int:
	if not cell:
		return 1 if not (oxygen and hydrogen) else 2 if coolant < COOLANT else 3
	if not main:
		return 4
	return 5 if breakers.has(false) else 0


func throw_main(on: bool) -> void:
	if on == main:
		return
	if on and not cell:
		sound("moon_suits_click", Vector3(-0.68, 1.4, 0.3), -6.0, 0.7)
		Captions.say(self, STEPS[next_step()])
		return
	main = on
	sound("moon_suits_knife", Vector3(-0.68, 1.3, 0.3), -2.0)
	turn_to(_blade, "rotation:x", 0.0 if on else 1.15, 0.16)
	if not on: # Everything downstream lets go, and the cell shuts itself off.
		for i: int in 6:
			breakers[i] = false
		cell = false
		oxygen = false
		hydrogen = false
		coolant = LOST
		sound("moon_suits_relay", Vector3(0.2, 1.1, 0.3), -4.0, 0.9)
		sound("moon_suits_down", Vector3(-0.68, 1.3, 0.3), -5.0)
		Captions.say(self, "The station is running on batteries.")
	_show()


func throw_breaker(which: int, on: bool) -> void:
	if on and not main:
		sound("moon_suits_click", Vector3(0.1, 1.1, 0.3), -6.0, 0.7)
		Captions.say(self, STEPS[next_step()])
		return
	breakers[which] = on
	sound("moon_suits_breaker", Vector3(-0.26 + BREAKER_GAP * which, 1.1, 0.25), -5.0, 1.0 + 0.03 * which)
	_show()
	if on and next_step() == 0:
		MoonBase.enter(self, "suits_power")
		Captions.say(self, "The station is back on main power.")


## For the machines that hold a part of it.
func set_valve(is_oxygen: bool, open: bool) -> void:
	if is_oxygen:
		oxygen = open
	else:
		hydrogen = open
	_show()


func add_coolant(pounds: float) -> void:
	coolant = clampf(coolant + pounds, 0.0, 60.0)
	_show()


## The cell catches only with gas and coolant. Says whether it did.
func start_cell() -> bool:
	if cell:
		return true
	cell = oxygen and hydrogen and coolant >= COOLANT
	_show()
	return cell


func _show(instant := false) -> void:
	_main_handle.prompt = "Open the main switch" if main else "Close the main switch"
	if instant:
		_blade.rotation.x = 0.0 if main else 1.15
	for i: int in 6:
		var tilt := -0.45 if breakers[i] else 0.45
		if instant:
			_toggles[i].rotation.x = tilt
		else:
			turn_to(_toggles[i], "rotation:x", tilt, 0.08)
		light_up(_beads[i], DONE, 1.6 if breakers[i] and main else 0.05)
	var lit := is_on()
	for light: OmniLight3D in _lamps:
		light.visible = lit
	_panel.emission_energy_multiplier = 1.3 if lit else 0.02
	_red.visible = not lit
	_red_look.emission_energy_multiplier = 0.05 if lit else 3.0
	if lit != _told:
		_told = lit
		var base := MoonBase.of(self)
		if base != null:
			base.tell(&"power", {"on": lit})
	set_process(true)
	changed.emit()


## Needles take a moment to get where they are going.
func _process(delta: float) -> void:
	var load_now := 0.0
	for i: int in 6:
		load_now += 0.12 if is_live(i) else 0.0
	var goals: Array[float] = [0.54 if cell and main else 0.47 if cell else 0.30, load_now, 0.86 if cell else 0.80]
	var moving := false
	for i: int in 3:
		_shares[i] = lerpf(_shares[i], goals[i], 1.0 - exp(-3.5 * delta))
		point(_hands[i], _shares[i])
		moving = moving or absf(_shares[i] - goals[i]) > 0.002
	set_process(moving)


func capture() -> Dictionary:
	return {"oxygen": oxygen, "hydrogen": hydrogen, "coolant": coolant, "cell": cell, "main": main, "breakers": breakers}


func restore(state: Dictionary) -> void:
	oxygen = bool(state.get("oxygen", true))
	hydrogen = bool(state.get("hydrogen", true))
	coolant = float(state.get("coolant", 55.0))
	cell = bool(state.get("cell", true))
	main = bool(state.get("main", true))
	var saved: Array = state.get("breakers", [])
	for i: int in mini(saved.size(), 6):
		breakers[i] = bool(saved[i])
	_show(true)
