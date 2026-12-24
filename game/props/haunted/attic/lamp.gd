extends HauntedAtticProp
## An oil lamp on a chain, or a bare bulb on a cord. The origin is where it
## hangs from the ceiling.

@export_enum("oil", "bulb") var sort := "oil"
@export var drop := 1.0 ## How far down the light is.
@export var lit := true
@export var shines := false
@export var energy := 0.8

var _flame: HauntedFlame
var _bulb: StandardMaterial3D
var _glow: OmniLight3D
var _tap: Interactable


func _ready() -> void:
	remember()
	if sort == "bulb":
		cylinder(0.05, 0.02, Vector3(0, -0.01, 0), "#3a2a1e r0.5")
		cylinder(0.004, drop - 0.09, Vector3(0, -(drop - 0.09) / 2.0, 0), "#2a1e16 r0.9")
		lathe([Vector2(0, 0.0), Vector2(0.018, 0.0), Vector2(0.02, 0.04), Vector2(0.012, 0.06), Vector2(0, 0.06)], Vector3(0, -drop + 0.03, 0), "haunted_brass")
		_bulb = Blocks.paint("#ffcf8a r0.2").duplicate() as StandardMaterial3D
		_bulb.emission_enabled = true
		_bulb.emission = Color("ffb45a")
		ball(0.032, Vector3(0, -drop, 0), "#ffffff").material_override = _bulb
		cylinder(0.0018, 0.32, Vector3(0.03, -drop - 0.12, 0), "haunted_brass")
		ball(0.008, Vector3(0.03, -drop - 0.28, 0), "haunted_brass")
		if shines:
			_glow = lamp(Vector3(0, -drop, 0), Color("ffb469"), energy, 5.5)
	else:
		for side: float in [-1.0, 1.0]:
			tube([Vector3(0, -drop + 0.46, 0), Vector3(side * 0.1, -drop + 0.2, 0), Vector3(side * 0.11, -drop - 0.06, 0)], 0.004, "haunted_iron")
		cylinder(0.005, drop - 0.46, Vector3(0, -(drop - 0.46) / 2.0, 0), "haunted_iron")
		lathe([Vector2(0, -0.13), Vector2(0.03, -0.13), Vector2(0.09, -0.09), Vector2(0.112, -0.05), Vector2(0.1, -0.02), Vector2(0.03, -0.005), Vector2(0.026, 0.02), Vector2(0, 0.02)], Vector3(0, -drop, 0), "haunted_brass")
		lathe([Vector2(0.024, 0.015), Vector2(0.044, 0.07), Vector2(0.03, 0.13), Vector2(0.022, 0.24)], Vector3(0, -drop, 0), "#e8dcc0 r0.1 a0.18")
		lathe([Vector2(0.19, 0.2), Vector2(0.05, 0.31), Vector2(0.045, 0.31), Vector2(0.185, 0.195)], Vector3(0, -drop, 0), "#26382e r0.4 m0.4")
		_flame = HauntedFlame.add_to(self, Vector3(0, -drop + 0.03, 0), 1.7, energy if shines else 0.0, 5.0)
	_tap = handle("", Vector3(0.3, 0.5, 0.3), Vector3(0, -drop, 0), func(_by: Player) -> void:
		set_lit(not lit)
		sound("switch" if sort == "bulb" else ("hotel_match" if lit else "hotel_snuff"), Vector3(0, -drop, 0), -12.0))
	set_lit(lit)


func set_lit(now: bool) -> void:
	lit = now
	if _flame != null:
		_flame.lit = now
	if _bulb != null:
		_bulb.emission_energy_multiplier = 3.0 if now else 0.0
	if _glow != null:
		_glow.visible = now
	_tap.prompt = "Pull the chain" if sort == "bulb" else ("Turn down the lamp" if now else "Light the lamp")


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
