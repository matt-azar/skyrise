class_name RestBarGlass
extends Node3D
## A glass for absinthe, with a small well at the bottom for the dose. It draws how full it
## is and how far the drink has clouded.

const SHELL: Array[Vector2] = [Vector2(0, 0), Vector2(0.035, 0), Vector2(0.036, 0.003), Vector2(0.008, 0.01), Vector2(0.006, 0.05), Vector2(0.015, 0.058), Vector2(0.021, 0.074), Vector2(0.0155, 0.09), Vector2(0.027, 0.102), Vector2(0.036, 0.145), Vector2(0.0395, 0.18)]
const INSIDE: Array[Vector2] = [Vector2(0, 0.061), Vector2(0.0135, 0.062), Vector2(0.0185, 0.074), Vector2(0.0135, 0.09), Vector2(0.025, 0.103), Vector2(0.034, 0.145), Vector2(0.0372, 0.176)]
const LOW := 0.061
const LINE := 0.09 # The neck of the well. A dose comes up to here.
const FULL := 0.158
const TALL := 0.18

var dose := 0.0 ## 0 to 1, up to the line.
var water := 0.0 ## 0 to 1 is a drink as it should be, up to 1.25.
var haste := 0.0 ## 0 is patient, 1 is not.
var left := 1.0 ## How much of it has not been drunk.

var _liquid: MeshInstance3D
var _top: MeshInstance3D
var _look: ShaderMaterial


func _init() -> void:
	var shell := MeshInstance3D.new()
	shell.mesh = Shapes.lathe(PackedVector2Array(SHELL), HotelGlass.clear_glass(), 20)
	add_child(shell)
	_look = ShaderMaterial.new()
	_look.shader = preload("res://game/props/restaurant/bar/louche.gdshader")
	_look.render_priority = -1 # Behind the glass that holds it.
	_look.set_shader_parameter(&"low", LOW)
	_liquid = MeshInstance3D.new()
	_liquid.mesh = Shapes.lathe(PackedVector2Array(INSIDE), _look, 20)
	add_child(_liquid)
	_top = MeshInstance3D.new()
	_top.mesh = Shapes.lathe(PackedVector2Array([Vector2(1, 0), Vector2(0, 0.0)]), _look, 20)
	add_child(_top)
	draw()


## Where the drink's surface is, above the foot.
func surface() -> float:
	var full := lerpf(LOW, LINE, minf(dose, 1.0)) + (FULL - LINE) * water * (1.0 if dose > 0.0 else 1.4)
	return lerpf(LOW, full, left)


## How far it has clouded: not at the first drops, and wholly before the glass is full.
func cloud() -> float:
	return smoothstep(0.06, 0.72, water) if dose > 0.0 else 0.0


func is_empty() -> bool:
	return left <= 0.01 or dose + water <= 0.01


func draw() -> void:
	var at := minf(surface(), 0.175)
	_liquid.visible = not is_empty()
	_top.visible = _liquid.visible
	if not _liquid.visible:
		return
	for i: int in range(1, INSIDE.size()):
		if INSIDE[i].y >= at:
			var wide := lerpf(INSIDE[i - 1].x, INSIDE[i].x, clampf(inverse_lerp(INSIDE[i - 1].y, INSIDE[i].y, at), 0.0, 1.0))
			_top.scale = Vector3(wide, 1, wide)
			break
	_top.position.y = at
	_top.set_instance_shader_parameter(&"disc", Vector2(_top.scale.x, at))
	_look.set_shader_parameter(&"level", at)
	_look.set_shader_parameter(&"strength", minf(dose * 4.0, 1.0))
	_look.set_shader_parameter(&"cloud", cloud())
	_look.set_shader_parameter(&"haste", haste)
	_look.set_shader_parameter(&"thin", clampf(water, 0.0, 1.0))


func empty() -> void:
	dose = 0.0
	water = 0.0
	haste = 0.0
	left = 1.0
	draw()


func state() -> Dictionary:
	return {"dose": dose, "water": water, "haste": haste, "left": left}


func set_state(from: Dictionary) -> void:
	dose = float(from.get("dose", 0.0))
	water = float(from.get("water", 0.0))
	haste = float(from.get("haste", 0.0))
	left = float(from.get("left", 1.0))
	draw()
