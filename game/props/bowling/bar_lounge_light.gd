class_name BarLight
extends Prop
## Base for the lounge's lamps. Each one switches by itself, and a wall switch can turn a whole group.

const GROUP := &"bowling_lounge_lights"
const WARM := Color("ffb469")

@export var on := true

var bulbs: Array[StandardMaterial3D] = []
var lights: Array[OmniLight3D] = []
var brightness: Array[float] = []


func set_up() -> void:
	add_to_group(GROUP)
	remember()
	for light: OmniLight3D in lights:
		brightness.append(light.light_energy)
	switch(on)


## A glowing material of this lamp's own.
func bulb(color: Color, glow: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.4
	paint.emission_enabled = true
	paint.emission = color
	paint.set_meta(&"glow", glow)
	bulbs.append(paint)
	return paint


func switch(now: bool) -> void:
	on = now
	for paint: StandardMaterial3D in bulbs:
		paint.emission_energy_multiplier = float(paint.get_meta(&"glow")) if now else 0.0
	for light: OmniLight3D in lights:
		light.visible = now


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	switch(bool(state))
