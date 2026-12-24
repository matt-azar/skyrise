extends Prop
## The colonel's model of the Article, whittled over fifteen years. It knows about the big one:
## it hums when the field is on, and while the Article is out, it is out too.

const HOME := Vector3(0, 0.905, -0.02)

var is_away := false
var is_lifted := false
var _craft: Node3D
var _glow: StandardMaterial3D
var _hum: AudioStreamPlayer3D
var _touched := 0.0
var _spin := 0.0


func _ready() -> void:
	var stand := LabFilesArt.new()
	for i: int in 3:
		var a := TAU * i / 3 + 0.5
		stand.tube([Vector3(cos(a) * 0.07, 0.83, sin(a) * 0.07 - 0.02), Vector3(cos(a) * 0.03, 0.89, sin(a) * 0.03 - 0.02)], 0.003, "#b08d4a r0.3 m0.85", 6)
	# A little field, for size: a fence, a truck and a person with a hat
	stand.rounded(Vector3(0.62, 0.012, 0.36), 0.004, Vector3(0, 0.834, -0.02), "#6c6a42 r0.95")
	for i: int in 9:
		stand.box(Vector3(0.004, 0.02, 0.004), Vector3(-0.28 + i * 0.07, 0.848, -0.17), "#7a6040 r0.9")
	stand.box(Vector3(0.58, 0.002, 0.002), Vector3(0, 0.853, -0.17), "#7a6040 r0.9")
	stand.box(Vector3(0.036, 0.016, 0.02), Vector3(-0.24, 0.853, 0.07), "#5c6a4a r0.6")
	stand.box(Vector3(0.014, 0.012, 0.019), Vector3(-0.227, 0.866, 0.07), "#5c6a4a r0.6")
	stand.box(Vector3(0.004, 0.017, 0.004), Vector3(-0.19, 0.849, 0.1), "#8a7a58 r0.8")
	stand.cylinder(0.005, 0.001, Vector3(-0.19, 0.858, 0.1), "#8a7a58 r0.8", Vector3.ZERO, 8)
	part(stand.build(), Vector3.ZERO)
	_craft = pivot(HOME)
	var art := LabFilesArt.new()
	art.lathe([Vector2(0.0, -0.018), Vector2(0.06, -0.016), Vector2(0.17, 0.0), Vector2(0.18, 0.005), Vector2(0.17, 0.01), Vector2(0.09, 0.027), Vector2(0.05, 0.043), Vector2(0.0, 0.048)], Vector3.ZERO, "#a9a89e r0.3 m0.75", Vector3.ZERO, 48)
	art.lathe([Vector2(0.092, 0.0275), Vector2(0.095, 0.0275), Vector2(0.095, 0.0265)], Vector3.ZERO, "#4a4a48 r0.4 m0.6", Vector3.ZERO, 40)
	art.lathe([Vector2(0.062, 0.0395), Vector2(0.05, 0.0455), Vector2(0.03, 0.05), Vector2(0.0, 0.052)], Vector3.ZERO, "#d6d3c4 r0.2 m0.6", Vector3.ZERO, 32)
	for i: int in 12: # Seams, scored with a pocket knife
		var a := TAU * i / 12
		art.box(Vector3(0.0012, 0.0012, 0.076), Vector3(sin(a) * 0.133, 0.0192, cos(a) * 0.133), "#5a5a56 r0.5 m0.5", Vector3(12.5, rad_to_deg(a), 0))
	part(art.build(), Vector3.ZERO, _craft)
	var ring := part(Shapes.lathe(PackedVector2Array([Vector2(0.105, -0.0125), Vector2(0.117, -0.0105), Vector2(0.1165, -0.0085), Vector2(0.105, -0.0105)]), Blocks.material("#b9a2ff r0.4"), 40), Vector3(0, -0.0012, 0), _craft)
	_glow = LabFilesKit.own_paint(ring, Color("b9a2ff"), 0.25)
	_hum = loop("lab_files_model_hum", HOME, -8.0, 7.0)
	var plate := LabFilesKit.document("model_plate", Vector3(0, 0.862, 0.19), self)
	plate.lying = false
	handle("Touch the model", Vector3(0.4, 0.12, 0.38), HOME + Vector3(0, 0.02, 0), func(_player: Player) -> void:
		if is_away:
			Captions.say(self, "Only the stand. It will be back.")
			return
		_touched = 5.0
		set_process(true)
		if not _hum.playing:
			_hum.play()
		Captions.say(self, "It lets go of the stand. It is only wood.")).name = "Craft"
	set_process(false)
	var lab := SecretLab.of(self)
	if lab != null:
		lab.news.connect(_hear)
	Blocks.light_from_probes(self)


func _hear(what: StringName, about: Dictionary) -> void:
	if what == &"flight":
		is_away = bool(about.get("away", false))
		_craft.visible = not is_away
	elif what == &"field":
		is_lifted = bool(about.get("on", false))
		set_process(true)


func _process(delta: float) -> void:
	_touched = maxf(_touched - delta, 0.0)
	var up := (is_lifted or _touched > 0.0) and not is_away
	var near := LabFilesKit.is_near(self, 9.0)
	if up and near and not _hum.playing:
		_hum.play()
	elif (not up or not near) and _hum.playing and _craft.position.y < HOME.y + 0.02:
		_hum.stop()
	var wanted := HOME.y + (0.1 + 0.008 * sin(Time.get_ticks_msec() * 0.0021) if up else 0.0)
	_craft.position.y = lerpf(_craft.position.y, wanted, 1.0 - exp(-1.8 * delta))
	_spin = move_toward(_spin, 0.7 if up else 0.0, delta * 0.4)
	_craft.rotation.y += _spin * delta
	_craft.rotation.x = 0.05 * sin(Time.get_ticks_msec() * 0.0013) * _spin
	_glow.emission_energy_multiplier = move_toward(_glow.emission_energy_multiplier, 3.5 if up else 0.25, delta * 2.0)
	if not up and _spin <= 0.0 and absf(_craft.position.y - HOME.y) < 0.001:
		_craft.position.y = HOME.y
		_hum.stop()
		set_process(false)
