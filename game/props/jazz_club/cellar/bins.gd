class_name LullCellarBins
extends Prop
## Private bins, for members who kept their own. Each has a name on a brass plate, and the
## door is only on the latch.

const WIDE := 0.56
const TALL := 0.5
const COLUMNS := 4
const BASE := 0.28

var opened: Array = []

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _bins: Array = []


func _ready() -> void:
	remember()
	_bins = Building.read_json("res://data/jazz_club/cellar.json").bins
	for i: int in _bins.size():
		var bin: Dictionary = _bins[i]
		var at := Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * WIDE, BASE + (1 - i / COLUMNS) * (TALL + 0.04) + TALL / 2.0, 0.0)
		_fill(bin, at)
		var door := pivot(at + Vector3(-WIDE / 2.0 + 0.02, 0, 0.2))
		var weld := BowlingAssembly.new()
		var wide := WIDE - 0.045
		var tall := TALL - 0.02
		for side: float in [-1.0, 1.0]:
			weld.box(Vector3(wide, 0.05, 0.022), Vector3(wide / 2.0, side * (tall / 2.0 - 0.025), 0), "jazz_wood_loose")
			weld.box(Vector3(0.05, tall, 0.022), Vector3(wide / 2.0 + side * (wide / 2.0 - 0.025), 0, 0), "jazz_wood_loose")
		for j: int in 9: # Wire, so that everyone could see and nobody could reach.
			weld.box(Vector3(0.0026, tall - 0.08, 0.0026), Vector3(0.05 + (j + 0.5) * (wide - 0.1) / 9.0, 0, 0), "#8d9296 r0.4 m0.8")
		for j: int in 6:
			weld.box(Vector3(wide - 0.08, 0.0026, 0.0026), Vector3(wide / 2.0, (j - 2.5) * 0.06, 0.002), "#8d9296 r0.4 m0.8")
		weld.box(Vector3(0.3, 0.036, 0.004), Vector3(wide / 2.0, tall / 2.0 - 0.025, 0.013), "#b8924e r0.35 m0.85")
		weld.cylinder(0.011, 0.03, Vector3(wide - 0.025, 0, 0.02), "#b8924e r0.3 m0.9", Vector3(90, 0, 0), 12)
		part(weld.build(), Vector3.ZERO, door)
		var plate := RomeStreet.paint(words(String(bin.name).to_upper(), 0.0165, Vector3(wide / 2.0, tall / 2.0 - 0.025, 0.0158), Color("221608"), "serif_bold", door))
		plate.visibility_range_end = 7.0
		_doors.append(door)
		_handles.append(handle("", Vector3(wide, tall, 0.06), Vector3(wide / 2.0, 0, 0.01), func(_by: Player) -> void: _use(i), door))
		opened.append(false)
	_show(true)


func _use(which: int) -> void:
	opened[which] = not opened[which]
	sound("door_open" if opened[which] else "door_close", _doors[which].position, -16.0, 1.5)
	if opened[which]:
		Captions.say(self, _bins[which].inside, 5.5)
	_show()


func _show(instant := false) -> void:
	for i: int in _doors.size():
		_handles[i].prompt = ("Close " if opened[i] else "Open ") + String(_bins[i].name)
		var turn := -1.75 if opened[i] else 0.0
		if instant:
			_doors[i].rotation.y = turn
		elif not is_equal_approx(_doors[i].rotation.y, turn):
			create_tween().tween_property(_doors[i], ^"rotation:y", turn, 0.45).set_trans(Tween.TRANS_SINE)


func _fill(bin: Dictionary, at: Vector3) -> void:
	var weld := BowlingAssembly.new()
	var floor_ := at + Vector3(0, -TALL / 2.0 + 0.012, 0)
	for i: int in int(bin.get("bottles", 0)): # Lying in a pile.
		var row := 0 if i < 5 else 1 if i < 9 else 2
		var along := i - [0, 5, 9][row] as int
		var spot := floor_ + Vector3(-0.16 + along * 0.08 + row * 0.04, 0.039 + row * 0.068, 0.12)
		weld.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.038, 0.008), Vector2(0.038, 0.17), Vector2(0.015, 0.225), Vector2(0.014, 0.285), Vector2(0.0165, 0.287), Vector2(0.0155, 0.297), Vector2(0, 0.298)], spot, ["#20342a r0.12", "#3a2a16 r0.12"][(i * 7 / 3) % 2], Vector3(-90 + (i % 3 - 1) * 1.5, 0, 0), 12)
	match String(bin.get("thing", "")):
		"bowler":
			weld.lathe([Vector2(0.0, 0.0), Vector2(0.13, 0.004), Vector2(0.148, 0.018), Vector2(0.128, 0.012), Vector2(0.094, 0.014), Vector2(0.092, 0.07), Vector2(0.075, 0.115), Vector2(0.03, 0.133), Vector2(0, 0.135)], floor_ + Vector3(0.05, 0, 0.0), "#161418 r0.7", Vector3.ZERO, 26)
			weld.lathe([Vector2(0.094, 0.016), Vector2(0.0955, 0.018), Vector2(0.0945, 0.045), Vector2(0.092, 0.047)], floor_ + Vector3(0.05, 0, 0), "#3a2f38 r0.5", Vector3.ZERO, 26)
		"mug":
			weld.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.054, 0.02), Vector2(0.048, 0.14), Vector2(0.05, 0.145), Vector2(0.046, 0.143), Vector2(0.046, 0.05), Vector2(0, 0.05)], floor_ + Vector3(0, 0, 0.04), "#a9abad r0.25 m0.95", Vector3.ZERO, 20)
			weld.tube([floor_ + Vector3(0.05, 0.12, 0.04), floor_ + Vector3(0.09, 0.11, 0.04), floor_ + Vector3(0.09, 0.05, 0.04), floor_ + Vector3(0.053, 0.035, 0.04)], 0.006, "#a9abad r0.25 m0.95")
		"tins":
			for i: int in 6:
				weld.cylinder(0.042, 0.1, floor_ + Vector3(-0.1 + (i % 3) * 0.092 + (0.046 if i > 2 and i < 5 else 0.0), 0.05 + (i / 3) * 0.101, 0.03), ["#8a2f24 r0.4 m0.3", "#d9c9a0 r0.5"][i % 2], Vector3.ZERO, 16)
		"shoes":
			for side: float in [-1.0, 1.0]:
				weld.ball(Vector3(0.075, 0.055, 0.13), floor_ + Vector3(side * 0.05, 0.028, 0.08), "#b9bcc4 r0.2 m0.6", Vector3.ZERO, 12)
				weld.ball(Vector3(0.062, 0.06, 0.1), floor_ + Vector3(side * 0.05, 0.05, -0.02), "#b9bcc4 r0.2 m0.6", Vector3(28, 0, 0), 12)
				weld.lathe([Vector2(0, 0), Vector2(0.01, 0), Vector2(0.022, 0.06), Vector2(0, 0.062)], floor_ + Vector3(side * 0.05, 0, -0.055), "#b9bcc4 r0.2 m0.6", Vector3.ZERO, 10)
		"cards":
			for i: int in 24:
				weld.box(Vector3(0.09, 0.005, 0.06), floor_ + Vector3(-0.02 + sin(i * 1.7) * 0.004, 0.004 + i * 0.0056, 0.04), "#ece2c8 r0.9" if i % 3 else "#d9694f r0.8", Vector3(0, sin(i * 2.9) * 5.0, 0))
	part(weld.build(), Vector3.ZERO)


func capture() -> Variant:
	return opened


func restore(state: Variant) -> void:
	for i: int in mini(opened.size(), (state as Array).size()):
		opened[i] = bool(state[i])
	_show(true)
