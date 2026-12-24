extends PenthouseTerraceProp
## A lamp with a switch. Its still parts are the prop's boxes; the lit glass and
## the light are here.

## The glowing part's size and place, and the switch's. Lists, so floor data can set them.
@export var glass_size: Array = [0.36, 0.26, 0.36]
@export var glass_at: Array = [0, 1.5, 0]
@export var press_at: Array = [0, 1.3, 0.05]
@export var press_size: Array = [0.3, 0.4, 0.3]
@export var title := "lamp"
@export var strength := 1.4
@export var reach := 6.0
@export var is_on := true
## A wall switch is a plate of its own. Otherwise there is a pull chain.
@export var plate := false
@export var square := false
@export var light_drop := 0.0

var switch_at := Vector3.ZERO

var _glass: StandardMaterial3D
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var shade := _vector(glass_size)
	var shade_at := _vector(glass_at)
	switch_at = _vector(press_at)
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color(0.9, 0.82, 0.68)
	_glass.emission = Color(1.0, 0.7, 0.4)
	_glass.emission_energy_multiplier = 1.5
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	if square:
		box(shade, shade_at, "pent_cream").material_override = _glass
	else: # A stepped shade, in three rings.
		var wide := shade.x / 2.0
		var low := -shade.y / 2.0
		lathe([Vector2(wide, low), Vector2(wide * 0.97, low + shade.y * 0.36), Vector2(wide * 0.8, low + shade.y * 0.38), Vector2(wide * 0.77, low + shade.y * 0.68),
				Vector2(wide * 0.58, low + shade.y * 0.7), Vector2(wide * 0.55, low + shade.y)], shade_at, "pent_cream").material_override = _glass
	_light = lamp(shade_at + Vector3.DOWN * light_drop, Color("ffc07a"), strength, reach)
	if plate:
		rounded(Vector3(0.09, 0.13, 0.012), 0.005, switch_at, "pent_brass")
		rounded(Vector3(0.014, 0.034, 0.022), 0.005, switch_at + Vector3(0, 0, 0.014), "#efe6d0 r0.4")
	else:
		tube([shade_at + Vector3(0.05, -shade.y / 2.0, 0.05), shade_at + Vector3(0.05, -shade.y / 2.0 - 0.13, 0.05)], 0.0018, "pent_brass")
		ball(0.008, shade_at + Vector3(0.05, -shade.y / 2.0 - 0.135, 0.05), "pent_brass")
	_handle = handle("", _vector(press_size), switch_at, func(_player: Player) -> void:
		_turn(not is_on)
		sound("click", switch_at, -8.0))
	_turn(is_on)


static func _vector(list: Array) -> Vector3:
	return Vector3(list[0], list[1], list[2])


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	_turn(bool(state))


func _turn(now: bool) -> void:
	is_on = now
	_glass.emission_enabled = now
	_light.visible = now
	_handle.prompt = ("Turn off the " if now else "Turn on the ") + title
