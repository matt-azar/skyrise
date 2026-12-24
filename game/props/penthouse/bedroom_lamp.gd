extends PenthouseRoom
## A lamp that switches. Bedside ones dim by themselves when somebody dreams.

const BEDSIDE := &"penthouse_bedside_lamps"

## "table", "floor", "globes" for the vanity mirror, or "sconce" for a wall.
@export var style := "table"
@export var energy := 1.6
@export var reach := 5.0
@export var is_on := true
@export var bedside := false

var light: OmniLight3D

var _shades: Array[MeshInstance3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	if bedside:
		add_to_group(BEDSIDE)
	match style:
		"table":
			_shade([Vector2(0.17, 0.0), Vector2(0.17, 0.05), Vector2(0.135, 0.055), Vector2(0.135, 0.1), Vector2(0.1, 0.105), Vector2(0.1, 0.15), Vector2(0.03, 0.155)], Vector3(0, 0.34, 0))
			_handle = handle("", Vector3(0.36, 0.55, 0.36), Vector3(0, 0.275, 0), _press)
			light = lamp(Vector3(0, 0.42, 0), Color("ffc07a"), energy, reach)
		"floor":
			_shade([Vector2(0.27, 0.0), Vector2(0.27, 0.07), Vector2(0.21, 0.075), Vector2(0.21, 0.14), Vector2(0.15, 0.145), Vector2(0.15, 0.21), Vector2(0.03, 0.215)], Vector3(0, 1.45, 0))
			_handle = handle("", Vector3(0.4, 1.1, 0.4), Vector3(0, 1.15, 0), _press)
			light = lamp(Vector3(0, 1.5, 0), Color("ffc07a"), energy, reach)
		"globes":
			for side: float in [-1.0, 1.0]:
				for i: int in 3:
					_shades.append(ball(0.042, Vector3(side * 0.49, 0.2 + i * 0.22, 0.05), "lamp_glow"))
			_handle = handle("", Vector3(0.06, 0.06, 0.06), Vector3(0.49, 0.07, 0.06), _press)
			ball(0.012, Vector3(0.49, 0.07, 0.06), "pent_brass")
			light = lamp(Vector3(0, 0.55, 0.45), Color("ffc890"), energy, reach)
		"sconce":
			for i: int in 5: # A fan of glass blades.
				var blade := rounded(Vector3(0.05, 0.3 - 0.035 * absi(i - 2), 0.012), 0.005, Vector3((i - 2) * 0.052, 0.15 - 0.012 * absi(i - 2), 0.06), "lamp_glow")
				blade.rotation.z = -(i - 2) * 0.14
				_shades.append(blade)
			_handle = handle("", Vector3(0.3, 0.45, 0.14), Vector3(0, 0.1, 0.09), _press)
			light = lamp(Vector3(0, 0.2, 0.3), Color("ffc07a"), energy, reach)
	_show()


func more() -> Variant:
	return is_on


func restore_more(state: Variant) -> void:
	switch(bool(state))


## Changes at once, without a sound.
func switch(now: bool) -> void:
	is_on = now
	_show()


func _press(_player: Player) -> void:
	sound(S + "lamp_click", _handle.position, -12.0)
	switch(not is_on)


func _shade(outline: Array[Vector2], at: Vector3) -> void:
	_shades.append(lathe(outline, at, "lamp_glow"))
	for step: int in [1, 3, 5]: # Brass on each setback.
		lathe([Vector2(outline[step].x + 0.004, outline[step].y - 0.006), Vector2(outline[step].x + 0.004, outline[step].y + 0.004), Vector2(outline[step].x - 0.02, outline[step].y + 0.004)], at, "pent_brass")


func _show() -> void:
	light.light_energy = energy
	light.visible = is_on
	for shade: MeshInstance3D in _shades:
		shade.material_override = null if is_on else Blocks.material("#cbbd9c r0.7")
	_handle.prompt = "Turn off the lamp" if is_on else "Turn on the lamp"
