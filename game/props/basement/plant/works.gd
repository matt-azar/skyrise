class_name PlantWorks
extends Prop
## What the machine halls have in common: how fast the generators turn, the steam
## behind them, and the lights, which go out and come on hall by hall.
##
## Baked light can only be switched as a whole. So for the seconds it takes, plain
## lamps stand in for it, one to a hall.

## Someone finished a step: the switch was opened, or the lights are all back.
signal settled(on: bool)

## Which lamps belong together, by how their names begin, and where a lamp for all of them hangs.
const BANKS: Array[Array] = [
	[["Chill", "Coal", "Stores", "Unknown", "Pipe", "Walk", "Balcony", "Tunnel", "Cross", "Battery"], Vector3(-6, 3.2, -18), 13.0],
	[["Boiler"], Vector3(-30, 9, 14), 22.0],
	[["Valve", "Feed", "Shift", "Link", "Control"], Vector3(-15, 7, 12), 11.0],
	[["Shop", "Mess", "Bunk", "Hoist", "Chief"], Vector3(17, 3, 4), 11.0],
	[["GenLamps_1", "GenLamps_2"], Vector3(-5, 9, 23), 17.0],
	[["GenLamps_3", "GenLamps_4"], Vector3(7, 9, 23), 17.0],
	[["GenLamps_5", "GenLamps_6", "GenUnder"], Vector3(17, 9, 23), 17.0],
	[["Entry", "Landing", "Switch"], Vector3(21, 7.6, 22), 9.0],
]
const STEP := 0.62 # Seconds between banks.
const LOW_STEAM := 0.3

## 1 is the speed that suits the lamps.
var speed := 1.0
## Boiler pressure, from 0 to 1. Coal raises it. It never fails anybody.
var pressure := 0.74
## Speed wanted by whoever stands at the switchboard, or less than 0.
var drive := -1.0
var busy := false
var basement: Basement
## Times the switch for the level below the lowest was closed.
var below := false

var _lamps: Array[OmniLight3D] = []
var _banks: Array[Array] = []
var _whine: AudioStreamPlayer3D


static func of(node: Node) -> PlantWorks:
	return FloorManager.containing(node).floor_root.get_node_or_null(^"Generated/Props/Works") as PlantWorks


func _ready() -> void:
	remember()
	basement = Basement.of(self)
	speed = 1.0 if basement.power() else 0.0
	_whine = loop("loop_plant_whine", Vector3(6, 3, 21), -13.0, 70.0)
	_whine.unit_size = 9.0


func capture() -> Variant:
	return {"pressure": pressure, "below": below}


func restore(state: Variant) -> void:
	pressure = state.pressure
	below = state.below


func add_coal() -> void:
	pressure = minf(pressure + 0.045, 0.98)


## Opens the main switch: the generators wind down and the halls go dark in turn.
func cut() -> void:
	if busy or not basement.power():
		return
	busy = true
	drive = -1.0
	sound("plant_trip", Vector3(25, 5.5, 22.6), 0.0)
	basement.set_power(false)
	_find_banks()
	for i: int in BANKS.size():
		_show_bank(i, true)
	for i: int in BANKS.size():
		await get_tree().create_timer(STEP * (1.6 if i == 0 else 1.0), false).timeout
		_show_bank(i, false)
		sound("plant_bank", BANKS[i][1], 3.0, randf_range(0.88, 1.06))
	busy = false
	settled.emit(false)


## Closes it again. The generators should be near full speed by now.
func close() -> void:
	if busy or basement.power():
		return
	busy = true
	sound("plant_breaker", Vector3(25, 5.5, 22.6), 2.0)
	_find_banks()
	for i: int in range(BANKS.size() - 1, -1, -1):
		await get_tree().create_timer(STEP * 0.7, false).timeout
		_show_bank(i, true)
		sound("plant_bank", BANKS[i][1], 0.0, randf_range(1.15, 1.3))
	await get_tree().create_timer(0.35, false).timeout
	drive = -1.0
	basement.set_power(true)
	for lamp_now: OmniLight3D in _lamps:
		lamp_now.hide()
	busy = false
	settled.emit(true)


## Brings everything back without anybody's help.
func start_by_itself() -> void:
	if busy or basement.power():
		return
	busy = true
	sound("plant_hiss", Vector3(6, 3, 21), 2.0, 0.8)
	while speed < 0.99 and not basement.power():
		drive = move_toward(maxf(drive, speed), 1.0, get_process_delta_time() / 4.0)
		await get_tree().process_frame
	busy = false
	await close()


func _process(delta: float) -> void:
	var running := basement.power()
	if running:
		speed = move_toward(speed, 1.0, delta * 0.4)
	elif drive >= 0.0:
		speed = move_toward(speed, drive, delta * 1.5)
	else:
		speed = maxf(speed - delta * (0.03 + speed * 0.16), 0.0)
	pressure = move_toward(pressure, 0.6, delta * 0.0006)
	var heard := speed > 0.015
	if heard != _whine.playing:
		_whine.playing = heard
	if heard:
		_whine.pitch_scale = maxf(0.05, speed * 0.9)
		_whine.volume_db = lerpf(-34.0, -19.0, minf(speed * 2.0, 1.0)) if running else lerpf(-24.0, -7.0, minf(speed * 1.6, 1.0))


func _find_banks() -> void:
	if not _banks.is_empty():
		return
	var lights := FloorManager.containing(self).floor_root.get_node(^"Generated/Lights").get_children()
	for bank: Array in BANKS:
		_banks.append(lights.filter(func(light: Node) -> bool:
			return (bank[0] as Array).any(func(start: String) -> bool: return String(light.name).begins_with(start))))
		var stand_in := lamp(bank[1], Color("ffd9a6"), 3.4, bank[2])
		stand_in.distance_fade_enabled = false
		stand_in.omni_attenuation = 0.7
		stand_in.hide()
		_lamps.append(stand_in)


func _show_bank(i: int, on: bool) -> void:
	_lamps[i].visible = on
	for light: Node in _banks[i]:
		var panel := light.get_node_or_null(^"Panel") as MeshInstance3D
		if panel != null:
			panel.material_override = null if on else Blocks.material(Basement.DARK)
