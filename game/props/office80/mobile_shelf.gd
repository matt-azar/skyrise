extends Prop
## Compact shelving on rails. Turning the wheel on a unit rolls it across, with
## any units between, and opens the gap on its other side. The units never touch
## the player: they stop short, and turning the wheel again carries on.
##
## The units stand side by side along X, with their wheels at the front (+Z).

const UNIT := "res://game/props/generated/office80_stack.tscn"
const WIDE := 0.82
const DEEP := 3.0
const RAISED := 0.07
const SPEED := 0.42
const MARGIN := 0.07
const STEEL := "#8d8f88 r0.35 m0.8"
const OLIVE := "#6f7a66 r0.45"

@export var carriages := 4
@export var aisle := 8
@export var gap := 1.0
## The unit the gap is in front of, counted from the left. As many as there are
## units puts it at the right end.
@export var opening := 4

var _units: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _turning := -1
var _roll: AudioStreamPlayer3D
var _player: Player


func _ready() -> void:
	remember()
	opening = clampi(opening, 0, carriages)
	var wide := total_width()
	for z: float in [-1.2, 0.0, 1.2]:
		box(Vector3(wide, 0.008, 0.05), Vector3(0, 0.004, z), STEEL)
		for side: float in [-1.0, 1.0]:
			box(Vector3(wide, 0.012, 0.006), Vector3(0, 0.006, z + side * 0.022), "#4a4c48 r0.4 m0.7")
	Office80Goods.join(self)
	await FloorManager.breathe(self)
	for i: int in carriages:
		_units.append(_carriage(i))
		await FloorManager.breathe(self)
	_roll = loop("loop_office80_carriage_roll", Vector3(0, 0.1, 0), -4.0, 20.0)
	_settle()
	set_physics_process(false)


func total_width() -> float:
	return carriages * WIDE + gap


func capture() -> Variant:
	return opening


func restore(state: Variant) -> void:
	opening = clampi(int(state), 0, carriages)
	_settle()


## Where a unit stands when the gap is at `opening`.
func home(unit: int) -> float:
	return -total_width() / 2.0 + WIDE / 2.0 + unit * WIDE + (gap if unit >= opening else 0.0)


func moving() -> bool:
	return is_physics_processing()


## Turns the wheel of one unit, or stops it if they are rolling.
func turn(unit: int) -> void:
	if moving():
		_stop()
		return
	if settled():
		opening = unit + 1 if opening <= unit else unit
	elif _blocked(1.0 / 60.0): # Somebody stands in the way, so go back.
		opening = unit + 1 if opening <= unit else unit
	_turning = unit
	sound("office80_relay_clack", _units[unit].position + Vector3(0, 1.1, 1.6), -10.0, 0.7)
	_roll.play()
	set_physics_process(true)


func settled() -> bool:
	for i: int in carriages:
		if absf(_units[i].position.x - home(i)) > 0.001:
			return false
	return true


func _settle() -> void:
	for i: int in carriages:
		_units[i].position.x = home(i)


func _stop() -> void:
	set_physics_process(false)
	_roll.stop()
	sound("office80_carriage_stop", Vector3(0, 0.5, 1.0), -8.0)


## True if the next step would bring a unit too near the player.
func _blocked(delta: float) -> bool:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null:
		return false
	var who := to_local(_player.global_position)
	if absf(who.z) > DEEP / 2.0 + 0.12 + Player.RADIUS + MARGIN or absf(who.y) > 2.0:
		return false
	for i: int in carriages:
		var x := _units[i].position.x
		var next := move_toward(x, home(i), SPEED * delta)
		if next == x:
			continue
		var ahead := (who.x - x) * signf(next - x)
		if ahead > 0.0 and (who.x - next) * signf(next - x) < WIDE / 2.0 + Player.RADIUS + MARGIN:
			return true
	return false


func _physics_process(delta: float) -> void:
	if _blocked(delta):
		_stop()
		return
	var rolled := 0.0
	for i: int in carriages:
		var x := _units[i].position.x
		_units[i].position.x = move_toward(x, home(i), SPEED * delta)
		rolled = _units[i].position.x - x if absf(_units[i].position.x - x) > absf(rolled) else rolled
	if _turning >= 0:
		_wheels[_turning].rotation.z -= rolled * 7.0
	if settled():
		_stop()


func _carriage(number: int) -> Node3D:
	var unit := pivot(Vector3.ZERO)
	unit.name = "Unit%d" % (number + 1)
	box(Vector3(WIDE - 0.02, 0.05, DEEP + 0.02), Vector3(0, 0.045, 0), "#3c4038 r0.5", unit)
	for z: float in [-1.2, 0.0, 1.2]:
		for side: float in [-1.0, 1.0]:
			var roller := cylinder(0.024, 0.03, Vector3(side * 0.3, 0.026, z), STEEL, unit)
			roller.rotation.x = PI / 2.0
	# The end panel with the works behind it.
	rounded(Vector3(WIDE - 0.03, 2.38, 0.05), 0.008, Vector3(0, RAISED + 1.2, DEEP / 2.0 + 0.02), OLIVE, unit)
	rounded(Vector3(0.3, 0.34, 0.03), 0.008, Vector3(0, 1.1, DEEP / 2.0 + 0.055), "#59634f r0.4", unit)
	box(Vector3(0.34, 0.4, 0.006), Vector3(0, 1.79, DEEP / 2.0 + 0.047), "#d8cfb6 r0.9", unit)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.42, 0.012), Vector3(side * 0.176, 1.79, DEEP / 2.0 + 0.05), STEEL, unit)
		box(Vector3(0.36, 0.012, 0.012), Vector3(0, 1.79 + side * 0.206, DEEP / 2.0 + 0.05), STEEL, unit)
	Office80Goods.join(unit)
	var first := number * 6 % 24
	var letters := Office80Records.LETTERS
	for line: Array in [["AISLE", 0.055, 0.14, Color("7a2a22")], [str(aisle), 0.25, 0.0, Color("2a2622")], ["BAYS %s-%s" % [letters[first], letters[first + 5]], 0.05, -0.145, Color("2a2622")]]:
		var label := words(line[0], line[1], Vector3(0, 1.79 + line[2], DEEP / 2.0 + 0.0515), line[3], "bold", unit)
		label.shaded = true
	var shelves := (load(UNIT) as PackedScene).instantiate() as Node3D
	shelves.set(&"aisle", aisle)
	shelves.set(&"bay", letters[first])
	shelves.set(&"signs", "none")
	shelves.rotation.y = PI / 2.0
	shelves.position.y = RAISED
	unit.add_child(shelves)
	Blocks.light_from_probes(shelves)
	var wheel := pivot(Vector3(0, 1.1, DEEP / 2.0 + 0.13), unit)
	_wheels.append(wheel)
	var spokes := pivot(Vector3.ZERO, wheel)
	var shaft := cylinder(0.018, 0.09, Vector3(0, 0, -0.035), STEEL, spokes)
	shaft.rotation.x = PI / 2.0
	part(Shapes.lathe(PackedVector2Array([Vector2(0.034, -0.014), Vector2(0.038, 0.0), Vector2(0.034, 0.014), Vector2(0.016, 0.022), Vector2(0.0001, 0.024)]), Blocks.material("chrome")), Vector3.ZERO, spokes).rotation.x = PI / 2.0
	for arm: int in 3:
		var way := Vector3(sin(TAU * arm / 3.0), cos(TAU * arm / 3.0), 0)
		tube([way * 0.02, way * 0.1, way * 0.165 + Vector3(0, 0, 0.012)], 0.009, "chrome", spokes)
		ball(0.021, way * 0.175 + Vector3(0, 0, 0.016), "#1c1b1a r0.25", spokes)
		var grip := part(Shapes.lathe(PackedVector2Array([Vector2(0.0001, 0), Vector2(0.011, 0.002), Vector2(0.013, 0.03), Vector2(0.015, 0.05), Vector2(0.0001, 0.06)]), Blocks.material("#1c1b1a r0.25"), 12), way * 0.175 + Vector3(0, 0, 0.02), spokes)
		grip.rotation.x = PI / 2.0
	Office80Goods.join(spokes)
	handle("Turn the wheel", Vector3(0.44, 0.44, 0.14), Vector3(0, 1.1, DEEP / 2.0 + 0.12), func(_player_now: Player) -> void: turn(number), unit)
	return unit
