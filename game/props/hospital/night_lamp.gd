class_name HospitalNightLamp
extends Prop
## A lamp with a pull chain, lit live so that it can be put out.

@export var bulb := [0.0, 0.45, 0.0]
@export var size := 0.05
@export var energy := 0.9
@export var reach := 4.0
@export var on := true

var _light: OmniLight3D
var _glow: MeshInstance3D
var _handle: Interactable
var _chain: Node3D


func _ready() -> void:
	remember()
	var at := Vector3(bulb[0], bulb[1], bulb[2])
	_light = lamp(at + Vector3(0, -0.05, 0), Color("ffd9a0"), energy, reach)
	_glow = ball(size, at, "#fff0d0 r0.3 g2.4")
	_chain = pivot(at + Vector3(0.07, -0.02, 0.03))
	cylinder(0.0014, 0.09, Vector3(0, -0.045, 0), "#b58a3e r0.3 m0.85", _chain)
	ball(0.006, Vector3(0, -0.092, 0), "#17307f r0.22", _chain)
	_handle = handle("", Vector3(0.3, 0.3, 0.3), at, func(_player: Player) -> void:
		sound("switch", at, -16.0, 1.3)
		var tug := create_tween()
		tug.tween_property(_chain, "position:y", at.y - 0.045, 0.07)
		tug.tween_property(_chain, "position:y", at.y - 0.02, 0.12)
		_show(not on))
	_show(on)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))


func _show(now: bool) -> void:
	on = now
	_light.visible = now
	_glow.visible = now
	_handle.prompt = "Turn off the lamp" if now else "Turn on the lamp"
