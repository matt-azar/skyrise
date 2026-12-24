extends PenthouseKitchenProp
## A row of hanging lamps and the brass switch on the wall that works them.

@export var spots := "-1.1 0|0 0|1.1 0"
@export var drop := 1.35
## Where the switch is, as "x y z" from the prop's origin.
@export var switch_place := "2 1.25 2"
@export var switch_yaw := 0.0
@export var energy := 1.5
@export var reach := 8.0
## Larger and with more steps, for over the dining table.
@export var grand := false

var level := 2

var _shades: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _switch: Interactable
var _plate: Node3D
var _toggle: Node3D


func _ready() -> void:
	remember()
	var place := switch_place.split_floats(" ")
	var switch_at := Vector3(place[0], place[1], place[2])
	for spot: String in spots.split("|"):
		var at := Vector3(spot.get_slice(" ", 0).to_float(), 0, spot.get_slice(" ", 1).to_float())
		show_mesh(PenthouseLarder.cached("lamp metal %s %s" % [grand, drop], _metal), at)
		_shades.append(show_mesh(PenthouseLarder.cached("lamp shade %s %s" % [grand, drop], _glass), at))
	_light = lamp(Vector3(0, -drop - 0.25, 0), Color("ffc07a"), energy, reach)
	_plate = pivot(switch_at)
	_plate.rotation.y = deg_to_rad(switch_yaw)
	show_mesh(PenthouseLarder.cached("switch", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.09, 0.15, 0.008), 0.003, "pent_brass"), Vector3(0, 0, 0.004)], [PenthouseLarder.slab(Vector3(0.066, 0.12, 0.012), 0.003, "pent_brass"), Vector3(0, 0, 0.008)],
		[PenthouseLarder.disc(0.018, 0.012, "#22160e r0.35"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, 0, 0.018))]])), Vector3.ZERO, _plate)
	_toggle = pivot(Vector3(0, 0, 0.022), _plate)
	show_mesh(PenthouseLarder.cached("toggle", func() -> Mesh: return PenthouseLarder.gather([[PenthouseLarder.disc(0.0055, 0.03, "pent_brass"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, 0, 0.012))], [PenthouseLarder.orb(Vector3.ONE * 0.016, "pent_brass", 10), Vector3(0, 0, 0.028)]])), Vector3.ZERO, _toggle)
	_switch = handle("", Vector3(0.13, 0.19, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		level = (level + 2) % 3
		sound("button", _plate.position, -10.0, 1.3)
		_show(), _plate)
	_show()


func capture() -> Variant:
	return level


func restore(state: Variant) -> void:
	level = int(state)
	_show()


func _show() -> void:
	_switch.prompt = ["Turn on the lamps", "Turn off the lamps", "Dim the lamps"][level]
	_toggle.rotation.x = [0.5, 0.0, -0.5][level]
	_light.visible = level > 0
	_light.light_energy = energy * (0.4 if level == 1 else 1.0)
	var paint: String = ["#d8cdb0 r0.4", "#ffd9a0 r0.5 g0.7", "#ffd9a0 r0.5 g1.9"][level]
	for shade: MeshInstance3D in _shades:
		shade.material_override = Blocks.material(paint)


func _metal() -> Mesh:
	var size := 1.0 if not grand else 1.5
	var parts: Array = [
		[PenthouseLarder.turned([Vector2(0, -0.045), Vector2(0.03, -0.045), Vector2(0.03, -0.03), Vector2(0.055, -0.03), Vector2(0.055, -0.015), Vector2(0.075, -0.015), Vector2(0.075, 0), Vector2(0, 0)], "pent_brass"), Vector3.ZERO],
		[PenthouseLarder.disc(0.008, drop, "pent_brass"), Vector3(0, -drop / 2.0, 0)],
		[PenthouseLarder.disc(0.04 * size, 0.05, "pent_brass"), Vector3(0, -drop, 0)], [PenthouseLarder.disc(0.075 * size, 0.018, "pent_brass"), Vector3(0, -drop - 0.03, 0)]]
	var y := -drop - 0.04
	for step: Vector2 in _steps():
		parts.append([PenthouseLarder.disc(step.x + 0.006, 0.008, "pent_brass"), Vector3(0, y - step.y, 0)])
		y -= step.y
	parts.append([PenthouseLarder.orb(Vector3(0.03, 0.05, 0.03) * size, "pent_brass", 12), Vector3(0, y - 0.02, 0)])
	return PenthouseLarder.gather(parts)


## Three opal drums, one under another.
func _glass() -> Mesh:
	var parts: Array = []
	var y := -drop - 0.04
	for step: Vector2 in _steps():
		parts.append([PenthouseLarder.disc(step.x, step.y, "#ffffff"), Vector3(0, y - step.y / 2.0, 0)])
		y -= step.y
	return PenthouseLarder.gather(parts)


func _steps() -> Array[Vector2]:
	return [Vector2(0.3, 0.1), Vector2(0.22, 0.09), Vector2(0.14, 0.08)] if grand else [Vector2(0.16, 0.09), Vector2(0.115, 0.07), Vector2(0.07, 0.055)]
