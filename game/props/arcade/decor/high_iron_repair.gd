class_name HighIronRepair
extends Prop
## High Iron, open for repair: its circuit board lies on a cart beside it, still
## wired up, so every change shows on the screen at once.
##
## Each of the four game chips draws a quarter of the picture. They are in the wrong
## sockets, one is dead, and the spare is in the tray. Two knobs stop the picture from
## rolling and leaning. When all of it is right the machine can be played.

const SOCKETS := 4
const SEATS := 9 ## The four sockets, then five places in the tray.
const CHIPS := 5
const DEAD := 4
const NONE := -1
const AS_LEFT: Array[int] = [2, DEAD, 0, 1, NONE, NONE, 3, NONE, NONE]
const DOTS: Array[String] = ["#17181a", "#e8b04a", "#2f6fc0", "#3f8a4a", "#c22b2f"]
const COLORS: Array[String] = ["black", "yellow", "blue", "green", "red"]
const KNOBS: Array[String] = ["Hold to stop the rolling", "Hold to straighten the picture"]
const RIGHT: Array[float] = [0.66, 0.3] ## Where the knobs have to stand, from 0 to 1.
const SLACK := 0.035
const TURNS := 0.16 ## How much a knob moves in a second.
const SWEEP := deg_to_rad(290.0)
const CART := Vector3(0.74, 0, 0.2)
const TOP := 0.86
const LEAN := deg_to_rad(24.0) # The board stands up a little toward the player.
const NEAR := 9.0

## The chip in each seat, or NONE.
var seats: Array[int] = AS_LEFT.duplicate()
## Where the two knobs stand.
var knobs: Array[float] = [0.2, 0.82]
var is_fixed := false
var machine: ArcadeMachine

var _chips: Array[MeshInstance3D] = []
var _places: Array[Transform3D] = []
var _dials: Array[Node3D] = []
var _dial_handles: Array[Interactable] = []
var _turning := -1
var _way: Array[float] = [1.0, -1.0]
var _faults: ShaderMaterial
var _roll := 0.0
var _now := 0.0


func _ready() -> void:
	remember()
	machine = ArcadeMachine.new()
	machine.name = "Machine"
	machine.machine = "high_iron"
	add_child(machine)
	for id: String in ["Door", "Slot"]:
		for node: Node in machine.find_children(id + "*", "MeshInstance3D", false, false):
			(node as MeshInstance3D).hide()
	await FloorManager.breathe(self)
	var kit := ModelKit.new()
	_open_door(kit)
	_cart(kit)
	await FloorManager.breathe(self)
	_board(kit)
	kit.finish(self)
	await FloorManager.breathe(self)
	for chip: int in CHIPS:
		_chips.append(part(_chip_mesh(chip), Vector3.ZERO))
	for i: int in SEATS:
		GymOffer.add(self, Vector3(0.074, 0.07, 0.066) if i < SOCKETS else Vector3(0.05, 0.05, 0.07), _places[i] * Vector3(0, 0.02, 0), _ask.bind(i), _use_seat.bind(i))
	for i: int in 2:
		_dial_handles.append(handle(KNOBS[i], Vector3(0.07, 0.07, 0.07), _dials[i].position, func(_player: Player) -> void:
			_way[i] = -_way[i]
			_turning = i
			set_process(true)))
	var slip := Document.new()
	slip.name = "Slip"
	slip.text = "arcade_decor/high_iron_slip"
	slip.position = CART + Vector3(0.2, TOP + 0.004, 0.13)
	slip.rotation.y = deg_to_rad(-7)
	add_child(slip)
	var station := machine.station
	_faults = ShaderMaterial.new()
	_faults.shader = preload("res://game/props/arcade/decor/repair_screen.gdshader")
	_faults.set_shader_parameter(&"picture", station.viewport.get_texture())
	_faults.set_shader_parameter(&"dots", Vector2(station.game.size))
	var guard := Timer.new() # The picture only moves while somebody can see it.
	guard.wait_time = 0.4
	guard.timeout.connect(func() -> void:
		if not is_fixed and not is_processing() and _is_near():
			set_process(true))
	add_child(guard)
	guard.start()
	_show()


func capture() -> Dictionary:
	return {"seats": seats, "knobs": knobs}


func restore(state: Dictionary) -> void:
	seats.fill(NONE)
	var kept: Array = state.get("seats", AS_LEFT)
	for i: int in mini(kept.size(), SEATS):
		seats[i] = clampi(int(kept[i]), NONE, CHIPS - 1)
	for chip: int in CHIPS: # One that was carried away is back in the tray.
		if not seats.has(chip):
			seats[seats.find(NONE, SOCKETS)] = chip
	var set_to: Array = state.get("knobs", knobs)
	for i: int in 2:
		knobs[i] = clampf(float(set_to[i]), 0.0, 1.0)
	is_fixed = false
	_show()


func is_right(knob: int) -> bool:
	return absf(knobs[knob] - RIGHT[knob]) < SLACK


# --- Hands


func _held() -> int:
	var item := Hands.carried(self)
	return int(item.data.get("chip", NONE)) if item != null and item.id == &"high_iron_chip" else NONE


func _ask(seat: int) -> String:
	var has_one := seats[seat] != NONE
	if _held() != NONE:
		return "Swap the chips" if has_one else "Push in the chip" if seat < SOCKETS else "Put the chip in the tray"
	return "" if not has_one else "Pull out the chip" if seat < SOCKETS else "Take the chip"


func _use_seat(player: Player, seat: int) -> void:
	var mine := _held()
	var there := seats[seat]
	if mine == NONE and there == NONE:
		return
	seats[seat] = mine
	if mine != NONE:
		Hands.of(player).discard()
	if there != NONE:
		var held := Held.new(&"high_iron_chip", "Game chip, %s dot" % COLORS[there], Vector3(0.062, 0.02, 0.034))
		held.data = {"chip": there}
		held.made_of = &"plain"
		held.precious = true
		held.pose = Transform3D(Basis.from_euler(Vector3(0.75, 0.3, 0.0)), Vector3(0.13, -0.15, -0.34))
		var look := MeshInstance3D.new()
		look.mesh = _chips[there].mesh
		held.add_child(look)
		Hands.of(player).take(held)
	sound("switch", _places[seat].origin, -9.0, 1.5 if mine == NONE else 1.15)
	_show()


# --- The picture


func _is_near() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(global_position) < NEAR


func _process(delta: float) -> void:
	if _turning >= 0:
		_turn(delta)
	if is_fixed and _turning < 0 or not _is_near():
		set_process(false)
		return
	_now = fmod(_now + delta, 600.0)
	_roll = fposmod(_roll + (knobs[0] - RIGHT[0]) * 2.2 * delta, 1.0) if not is_right(0) else move_toward(_roll, 0.0 if _roll < 0.5 else 1.0, delta * 1.5)
	if is_right(0) and _roll == 1.0:
		_roll = 0.0
	_faults.set_shader_parameter(&"roll", _roll)
	_faults.set_shader_parameter(&"lean", _lean())
	_faults.set_shader_parameter(&"now", _now)


func _lean() -> float:
	return 0.0 if is_right(1) else (knobs[1] - RIGHT[1]) * 5.0


## A knob turns while the key is held. It goes the other way each time.
func _turn(delta: float) -> void:
	var i := _turning
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.target != _dial_handles[i] or not Input.is_action_pressed(&"interact"):
		_turning = -1
		_show()
		return
	var was := is_right(i)
	var step := floori(knobs[i] * 24.0)
	knobs[i] += _way[i] * TURNS * delta
	if knobs[i] <= 0.0 or knobs[i] >= 1.0:
		knobs[i] = clampf(knobs[i], 0.0, 1.0)
		_way[i] = -_way[i]
	if floori(knobs[i] * 24.0) != step:
		sound("click", _dials[i].position, -20.0, 1.6)
	if is_right(i) and not was:
		sound("click", _dials[i].position, -8.0, 0.9)
	_dials[i].basis = _dial_basis(i)


func _dial_basis(i: int) -> Basis:
	return Basis(Vector3.RIGHT, LEAN) * Basis(Vector3.UP, SWEEP * (0.5 - knobs[i]))


func _show() -> void:
	for chip: int in CHIPS:
		var seat := seats.find(chip)
		_chips[chip].visible = seat >= 0
		if seat >= 0:
			_chips[chip].transform = _places[seat]
	for i: int in 2:
		_dials[i].basis = _dial_basis(i)
	var works := is_right(0) and is_right(1) and _turning < 0
	for i: int in SOCKETS:
		works = works and seats[i] == i
	var station := machine.station
	if works and not is_fixed and is_inside_tree() and _is_near():
		_celebrate.call_deferred()
	is_fixed = works
	_faults.set_shader_parameter(&"quarters", Vector4(seats[0], seats[1], seats[2], seats[3]))
	(station.get_node(^"Glass") as MeshInstance3D).material_override = null if works else _faults
	station.enabled = works
	station.collision_layer = Interactable.LAYER if works else 0
	if not works:
		_faults.set_shader_parameter(&"lean", _lean())
		set_process(true)


## The machine plays the notes it starts with.
func _celebrate() -> void:
	machine.station._play(ArcadeSound.tune([[392, 392, 0.09], [523, 523, 0.09], [659, 659, 0.09], [784, 784, 0.09], [1046, 1046, 0.3]], ArcadeSound.Wave.SQUARE, 0.4))
	fact("arcade_high_iron_fixed")


# --- What it looks like


## The coin door stands open, and the wires come out there.
func _open_door(kit: ModelKit) -> void:
	kit.box(Vector3(0.28, 0.36, 0.004), Vector3(0, 0.45, 0.304), "#08080a")
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.014, 0.37, 0.018), Vector3(side * 0.142, 0.45, 0.308), "#3a3d43", 0.003, Vector3.ZERO, ModelKit.Look.METAL)
		kit.box(Vector3(0.298, 0.014, 0.018), Vector3(0, 0.45 + side * 0.185, 0.308), "#3a3d43", 0.003, Vector3.ZERO, ModelKit.Look.METAL)
	kit.place = Transform3D(Basis(Vector3.UP, deg_to_rad(-108)), Vector3(-0.146, 0.45, 0.32))
	kit.box(Vector3(0.27, 0.35, 0.012), Vector3(0.135, 0, 0), "#2c2f34", 0.004, Vector3.ZERO, ModelKit.Look.METAL)
	for x: float in [0.08, 0.19]:
		kit.box(Vector3(0.05, 0.07, 0.01), Vector3(x, 0.09, 0.008), "#ff5a3c", 0.002, Vector3.ZERO, ModelKit.Look.GLOW)
		kit.box(Vector3(0.05, 0.1, 0.06), Vector3(x, 0.06, -0.035), "#9aa0a6", 0.003, Vector3.ZERO, ModelKit.Look.METAL)
	kit.place = Transform3D.IDENTITY


func _cart(kit: ModelKit) -> void:
	var gray := "#4a5058"
	for x: float in [-0.34, 0.34]:
		for z: float in [-0.23, 0.23]:
			kit.box(Vector3(0.026, TOP - 0.07, 0.026), CART + Vector3(x, 0.07 + (TOP - 0.07) / 2.0, z), gray, 0.004, Vector3.ZERO, ModelKit.Look.METAL)
			kit.rod(0.034, 0.024, CART + Vector3(x, 0.035, z), "#1b1c1f", Vector3(0, 0, 90))
			kit.box(Vector3(0.036, 0.034, 0.036), CART + Vector3(x, 0.066, z), "#9aa0a6", 0.004, Vector3.ZERO, ModelKit.Look.METAL)
	for y: float in [0.22, TOP - 0.012]:
		kit.box(Vector3(0.72, 0.022, 0.5), CART + Vector3(0, y, 0), gray, 0.006, Vector3.ZERO, ModelKit.Look.METAL)
	kit.box(Vector3(0.7, 0.004, 0.48), CART + Vector3(0, TOP + 0.0005, 0), "#2b2f33", 0.0015) # Rubber mat.
	# The power supply on the lower shelf.
	kit.box(Vector3(0.3, 0.13, 0.2), CART + Vector3(-0.12, 0.3, -0.05), "#8d949b", 0.005, Vector3.ZERO, ModelKit.Look.METAL)
	for i: int in 7:
		kit.box(Vector3(0.003, 0.08, 0.001), CART + Vector3(-0.2 + i * 0.018, 0.3, 0.051), "#17181a")
	kit.rod(0.012, 0.006, CART + Vector3(-0.02, 0.33, 0.053), "#c22b2f", Vector3(90, 0, 0), ModelKit.Look.GLOW)


## The game's circuit board on its two rests, with the sockets, the knobs and the tray.
func _board(kit: ModelKit) -> void:
	var tilt := Basis(Vector3.RIGHT, LEAN)
	var middle := CART + Vector3(0.0, TOP + 0.09, -0.06)
	kit.place = Transform3D(tilt, middle)
	kit.box(Vector3(0.6, 0.004, 0.27), Vector3.ZERO, "#1d6b3f", 0.001)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.012, 0.02, 0.29), Vector3(side * 0.302, -0.008, 0), "#9aa0a6", 0.002, Vector3.ZERO, ModelKit.Look.METAL)
	var random := RandomNumberGenerator.new()
	random.seed = 40
	for i: int in 46: # Tracks.
		var is_long := i % 2 == 0
		kit.box(Vector3(random.randf_range(0.04, 0.14), 0.0008, 0.0018) if is_long else Vector3(0.0018, 0.0008, random.randf_range(0.02, 0.07)),
				Vector3(random.randf_range(-0.22, 0.22), 0.0024, random.randf_range(-0.095, 0.095)), "#7fc08a")
	for i: int in 13: # Small chips in rows at the back and at the front.
		var at := Vector3(-0.255 + i * 0.0425, 0.006, -0.105)
		kit.box(Vector3(0.017, 0.008, 0.04), at, "#141416", 0.001)
		kit.box(Vector3(0.022, 0.003, 0.037), at - Vector3(0, 0.002, 0), "#c9cdd2", 0.0, Vector3.ZERO, ModelKit.Look.METAL)
	for i: int in 6:
		kit.rod(0.009, 0.022, Vector3(-0.27 + i * 0.026, 0.013, 0.098), "#2f5fb0", Vector3.ZERO, ModelKit.Look.GLOSS, -1.0, 14)
		kit.rod(0.0085, 0.001, Vector3(-0.27 + i * 0.026, 0.0246, 0.098), "#c9cdd2", Vector3.ZERO, ModelKit.Look.METAL, -1.0, 14)
	kit.box(Vector3(0.05, 0.012, 0.05), Vector3(-0.075, 0.008, 0.1), "#17181a", 0.001) # The processor.
	for i: int in SOCKETS:
		var at := Vector3(-0.21 + i * 0.14, 0.005, -0.022)
		kit.box(Vector3(0.076, 0.008, 0.045), at, "#e9e4d6", 0.0015)
		kit.box(Vector3(0.054, 0.0085, 0.02), at + Vector3(0, 0.0006, 0), "#8a8474", 0.0)
		for row: float in [-1.0, 1.0]:
			for pin: int in 12:
				kit.box(Vector3(0.0028, 0.001, 0.0045), at + Vector3(-0.0303 + pin * 0.0055, 0.0042, row * 0.0158), "#3a3428")
		_places.append(kit.place * Transform3D(Basis.IDENTITY, at + Vector3(0, 0.005, 0)))
	# The two knobs have a bracket of their own at the right of the board.
	for i: int in 2:
		var at := Vector3(0.05 + i * 0.13, 0.0, 0.1)
		kit.box(Vector3(0.1, 0.014, 0.064), at + Vector3(0, 0.007, 0), "#c9b98f", 0.003)
		for mark: int in 11:
			var turn := SWEEP * (0.5 - mark / 10.0)
			kit.box(Vector3(0.0016, 0.001, 0.005), at + Vector3(-sin(turn) * 0.028, 0.0146, -cos(turn) * 0.028), "#2a2620", 0.0, Vector3(0, rad_to_deg(turn), 0))
		var dial := pivot(kit.place * (at + Vector3(0, 0.014, 0)))
		var knob := ModelKit.new()
		knob.lathe([Vector2(0.023, 0), Vector2(0.023, 0.004), Vector2(0.018, 0.007), Vector2(0.0165, 0.022), Vector2(0.014, 0.025), Vector2(0, 0.025)], Vector3.ZERO, "#17181a", Vector3.ZERO, ModelKit.Look.GLOSS, 24)
		knob.box(Vector3(0.0028, 0.002, 0.017), Vector3(0, 0.0252, -0.009), "#f1ece0")
		knob.finish(dial)
		_dials.append(dial)
	# Feet under the board.
	kit.place = Transform3D.IDENTITY
	for x: float in [-0.27, 0.27]:
		kit.box(Vector3(0.014, 0.14, 0.014), Vector3(middle.x + x, TOP + 0.07, middle.z - 0.115), "#9aa0a6", 0.002, Vector3.ZERO, ModelKit.Look.METAL)
		kit.box(Vector3(0.014, 0.034, 0.014), Vector3(middle.x + x, TOP + 0.017, middle.z + 0.115), "#9aa0a6", 0.002, Vector3.ZERO, ModelKit.Look.METAL)
	# A tray of black foam for loose chips.
	var tray := CART + Vector3(-0.12, TOP + 0.003, 0.17)
	kit.box(Vector3(0.4, 0.008, 0.1), tray + Vector3(0, 0.004, 0), "#c9b98f", 0.002)
	kit.box(Vector3(0.38, 0.01, 0.086), tray + Vector3(0, 0.009, 0), "#1c1c20", 0.002)
	for i: int in SEATS - SOCKETS:
		_places.append(Transform3D(Basis.IDENTITY, tray + Vector3(-0.148 + i * 0.074, 0.0155, 0)))
	# The ribbon from the cabinet, and the leads to the power supply.
	var plug := middle + tilt * Vector3(-0.31, 0.01, 0.02)
	for i: int in 9:
		var over := (i - 4) * 0.0048
		kit.cable([Vector3(0.02, 0.5 + over, 0.3), Vector3(0.16, 0.47 + over, 0.42), Vector3(0.3, 0.72, 0.4 - over), Vector3(0.37, 0.97, 0.27 - over), plug + Vector3(0.0, 0, -over)], 0.0023,
				["#b9b4a6", "#c22b2f", "#b9b4a6", "#b9b4a6", "#2f6fc0", "#b9b4a6", "#b9b4a6", "#b9b4a6", "#17181a"][i])
	kit.box(Vector3(0.016, 0.016, 0.056), plug, "#17181a", 0.002, Vector3(24, 0, 0))
	for i: int in 2:
		kit.cable([CART + Vector3(0.02, 0.32, -0.12), CART + Vector3(0.2, 0.4, -0.27), CART + Vector3(0.3, 0.75, -0.29), middle + tilt * Vector3(0.26, 0.006, -0.11 + i * 0.012)], 0.003, ["#c22b2f", "#17181a"][i])


## A game chip. The origin is under it.
static func _chip_mesh(chip: int) -> ArrayMesh:
	var kit := ModelKit.new()
	kit.box(Vector3(0.064, 0.0085, 0.026), Vector3(0, 0.0065, 0), "#19191c", 0.0015)
	for row: float in [-1.0, 1.0]:
		for pin: int in 12:
			kit.box(Vector3(0.0024, 0.007, 0.0014), Vector3(-0.0303 + pin * 0.0055, 0.0032, row * 0.0142), "#c9cdd2", 0.0, Vector3.ZERO, ModelKit.Look.METAL)
	kit.box(Vector3(0.042, 0.0008, 0.019), Vector3(-0.004, 0.0111, 0), "#ece6d4")
	kit.rod(0.0066, 0.0008, Vector3(-0.004, 0.0118, 0), DOTS[chip], Vector3.ZERO, ModelKit.Look.MATTE, -1.0, 16)
	kit.rod(0.003, 0.001, Vector3(0.0265, 0.0108, 0), "#3a3a40", Vector3.ZERO, ModelKit.Look.MATTE, -1.0, 10)
	return kit.mesh()
