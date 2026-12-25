extends Prop
## A spectroscope: a glowing tube of gas, a prism, and a screen with the gas's own
## colors on it, at their real wavelengths. The last tube holds nothing but a filing
## from the Article, and its one line is never quite in the same place.

const GASES: Array[String] = ["hydrogen", "helium", "neon", "sodium", "mercury", "sample 9"]
const GLOWS: Array[Color] = [Color("ff5a7a"), Color("ffcfa0"), Color("ff5a28"), Color("ffc53a"), Color("a8d0ff"), Color("b9a2ff")]
const SCREEN := Vector3(0.12, 0.25, 0.02)
const WIDE := 0.46

var gas := 0
var on := false

var _strips: Array[MeshInstance3D] = []
var _line: MeshInstance3D
var _glow := StandardMaterial3D.new()
var _name: Label3D
var _switch: Interactable
var _clock := 0.0


func _ready() -> void:
	remember()
	for i: int in 5:
		var strip := LabPhysicsKit.panel(self, GASES[i], WIDE, SCREEN)
		strip.scale.y = 2.6
		var bright := ((strip.mesh as ArrayMesh).surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		bright.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		strip.material_override = bright
		_strips.append(strip)
	_line = box(Vector3(0.003, 0.09, 0.001), SCREEN, "#b9a2ff g3")
	LabPhysicsKit.panel(self, "wavelengths", WIDE, SCREEN + Vector3(0, -0.066, 0.001))
	_glow.albedo_color = Color("dfe3dc")
	_glow.emission_enabled = true
	var tube_of := cylinder(0.009, 0.2, Vector3(-0.27, 0.22, 0.02), "#dfe3dc r0.2")
	tube_of.material_override = _glow
	_name = LabPhysicsKit.label(self, "", 0.026, Vector3(0.12, 0.085, 0.092))
	_switch = handle("Light the tube", Vector3(0.12, 0.3, 0.16), Vector3(-0.27, 0.2, 0.02), func(_by: Player) -> void:
		on = not on
		sound("lab_physics_switch", Vector3(-0.27, 0.1, 0.05), -10.0, 1.3)
		_show())
	_switch.name = "Switch"
	var next := handle("Change the tube", Vector3(0.5, 0.26, 0.14), Vector3(0.12, 0.2, 0.03), func(_by: Player) -> void:
		gas = (gas + 1) % GASES.size()
		on = true
		sound("lab_physics_clink", Vector3(-0.27, 0.2, 0), -10.0, 1.4)
		_show())
	next.name = "Next"
	_show()


func capture() -> Variant:
	return {"gas": gas, "on": on}


func restore(state: Variant) -> void:
	gas = clampi(int((state as Dictionary).get("gas", 0)), 0, GASES.size() - 1)
	on = bool((state as Dictionary).get("on", false))
	_show()


func _show() -> void:
	for i: int in _strips.size():
		_strips[i].visible = on and gas == i
	_line.visible = on and gas == 5
	_glow.emission = GLOWS[gas]
	_glow.emission_energy_multiplier = 1.6 if on else 0.0
	_name.text = GASES[gas].to_upper()
	_switch.prompt = "Switch the tube off" if on else "Light the tube"
	set_process(on and gas == 5)


func _process(delta: float) -> void:
	_clock += delta
	_line.position.x = SCREEN.x + WIDE * (0.34 * sin(_clock * 0.23) + 0.1 * sin(_clock * 0.61))
