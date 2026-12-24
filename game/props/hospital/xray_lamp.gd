extends HospitalXrayProp
## A warning lamp over a door or a window. It `follows` the rays, or the dark.

@export var says := "X-RAYS"
@export var follows := "beam"

var _glass: StandardMaterial3D
var _label: Label3D


func _ready() -> void:
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color("5a120c")
	_glass.roughness = 0.2
	_glass.emission_enabled = true
	_glass.emission = Color("ff2410")
	_glass.emission_energy_multiplier = 0.0
	var pane := rounded(Vector3(0.42, 0.125, 0.012), 0.005, Vector3(0, 0.002, 0.092), "#5a120c r0.2")
	pane.material_override = _glass
	_label = words(says, 0.040 if "\n" in says else 0.062, Vector3(0, 0.002, 0.0995), Color("8a6a60"), "sign")
	_label.line_spacing = -6.0
	FloorManager.when_complete(func() -> void:
		var machine := HospitalXrayMachine.near(self)
		var dark := get_tree().get_first_node_in_group(&"hospital_xray_dark")
		if follows == "beam" and machine != null:
			machine.began.connect(light.bind(true))
			machine.ended.connect(func(_subject: String) -> void: light(false))
		elif follows == "dark" and dark != null:
			dark.connect(&"switched", func(white: bool) -> void: light(not white))
			light(not bool(dark.get(&"is_white"))))


func light(now: bool) -> void:
	_label.modulate = Color("fff0e0") if now else Color("8a6a60")
	create_tween().tween_property(_glass, "emission_energy_multiplier", 1.5 if now else 0.0, 0.12)
