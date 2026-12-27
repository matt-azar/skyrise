extends Prop
## The electric cooker in the corner of the galley: two burners, and a kettle that whistles.
## The oven's door is a prop of its own. The cooker stands in the gap of the corner counter.

const LEFT := -0.86 ## Where the cooker's own left side is.
const TOP := 0.926
const BOIL := 14.0

var _coils: Array[StandardMaterial3D] = []
var _lit: Array[bool] = [false, false]
var _uses: Array[Interactable] = []
var _heat := 0.0
var _whistle: AudioStreamPlayer3D
var _kettle: Node3D


func _ready() -> void:
	for i: int in 2:
		var x := LEFT + 0.14 + 0.32 * i
		var coil := StandardMaterial3D.new()
		coil.albedo_color = Color("#2a2826")
		coil.roughness = 0.5
		coil.emission_enabled = true
		coil.emission = Color("#ff4a18")
		coil.emission_energy_multiplier = 0.0
		var spiral: Array[Vector3] = []
		for k: int in 64:
			spiral.append(Vector3(cos(k * 0.45), 0, sin(k * 0.45)) * (0.014 + 0.0013 * k) + Vector3(x, TOP, 0.12))
		tube(spiral, 0.0055, "#2a2826").material_override = coil
		_coils.append(coil)
		var knob := pivot(Vector3(x, 0.8, 0.308))
		part(SuburbKit.mesh("kitchen/things", "knob"), Vector3.ZERO, knob)
		_uses.append(handle("Turn on the burner", Vector3(0.1, 0.09, 0.08), Vector3(0, 0, 0.02), func(_player: Player) -> void:
			_lit[i] = not _lit[i]
			sound("click", knob.position, -9.0, 0.8)
			create_tween().tween_property(knob, "rotation:z", -2.2 if _lit[i] else 0.0, 0.15)
			_uses[i].prompt = "Turn off the burner" if _lit[i] else "Turn on the burner"
			set_process(true), knob))
	_kettle = pivot(Vector3(LEFT + 0.46, TOP + 0.004, 0.12))
	part(MoonLivingKit.piece("parts_galley", "kettle"), Vector3.ZERO, _kettle)
	_kettle.rotation.y = 0.6
	_whistle = loop("loop_suburb_tone", _kettle.position + Vector3(0, 0.15, 0), -30.0, 9.0)
	_whistle.pitch_scale = 2.35
	set_process(false)


func _process(delta: float) -> void:
	var still := true
	for i: int in 2:
		var goal := 2.4 if _lit[i] else 0.0
		_coils[i].emission_energy_multiplier = move_toward(_coils[i].emission_energy_multiplier, goal, delta * 0.5)
		still = still and is_equal_approx(_coils[i].emission_energy_multiplier, goal)
	_heat = move_toward(_heat, 1.0 if _lit[1] else 0.0, delta / (BOIL if _lit[1] else 5.0))
	if (_heat >= 1.0) != _whistle.playing:
		_whistle.playing = _heat >= 1.0
	_kettle.position.y = TOP + 0.004 + (randf() * 0.0012 if _heat >= 1.0 else 0.0) # The lid jumps, and the kettle with it.
	if still and _heat <= 0.0:
		set_process(false)
