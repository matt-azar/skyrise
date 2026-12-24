class_name HauntedFrontMoonSwitch
extends Prop
## The knife switch for the moon, on the builders' panel.

const GROUP := &"haunted_front_moon_switch"

var _arm: Node3D
var _use: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	_arm = pivot(Vector3(0, -0.05, 0.03))
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.13, 0.006), Vector3(side * 0.03, 0.065, 0.0), "#a86a3a r0.35 m1", _arm)
	box(Vector3(0.075, 0.014, 0.01), Vector3(0, 0.125, 0), "#17120e r0.4", _arm)
	cylinder(0.011, 0.075, Vector3(0, 0.135, 0.036), "#17120e r0.4", _arm).rotation.x = PI / 2.0
	_use = handle("", Vector3(0.2, 0.32, 0.16), Vector3(0, 0, 0.06), func(_by: Player) -> void: _throw())
	show_lit(true)


func _throw() -> void:
	var moon := get_tree().get_first_node_in_group(HauntedFrontMoon.GROUP) as HauntedFrontMoon
	if moon == null:
		return
	moon.switch(not moon.lit)
	sound("breaker", Vector3.ZERO, -8.0)
	show_lit(moon.lit)
	if not moon.lit:
		Captions.say(self, "Upstairs, a window shuts.")
	fact("haunted_front_moon")


func show_lit(lit: bool) -> void:
	_use.prompt = "Turn off the moon" if lit else "Turn on the moon"
	create_tween().tween_property(_arm, ^"rotation:x", 0.0 if lit else 1.5, 0.15)
