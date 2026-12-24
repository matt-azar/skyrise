extends Prop
## A blacksmith's hearth and anvil. The bellows bring up the fire, and a bar
## taken from it can be beaten while it is still bright.

var heat := 0.15

var _coals: MeshInstance3D
var _paint: StandardMaterial3D
var _light: OmniLight3D
var _arm: Node3D
var _bar: Node3D
var _iron: StandardMaterial3D
var _hammer: Node3D
var _sparks: CPUParticles3D
var _on_anvil := false
var _bright := 0.0
var _blows := 0
var _strike: Interactable


func _ready() -> void:
	var coals := BowlingAssembly.new()
	for i: int in 26:
		var a := i * 2.4
		coals.box(Vector3.ONE * (0.09 + 0.02 * sin(i * 3.0)), Vector3(cos(a), 0, sin(a) * 0.7) * 0.07 * sqrt(i) + Vector3(0, 0.88, 0), "#ffffff r0.9", Vector3(i * 31, i * 47, i * 13))
	_coals = part(coals.build(), Vector3.ZERO)
	_paint = StandardMaterial3D.new()
	_paint.albedo_color = Color("2a1a14")
	_paint.emission_enabled = true
	_coals.material_override = _paint
	_light = lamp(Vector3(0, 1.3, 0.3), Color("ff7a30"), 0.0, 4.5)
	_arm = pivot(Vector3(-0.85, 1.35, 0.35))
	var lever := BowlingAssembly.new()
	lever.cylinder(0.02, 0.9, Vector3(0, 0, 0.3), PlantKit.BLACK, Vector3(90, 0, 0))
	lever.cylinder(0.03, 0.16, Vector3(0, 0, 0.75), "#5b3a22 r0.6", Vector3(90, 0, 0))
	part(lever.build(), Vector3.ZERO, _arm)
	_iron = StandardMaterial3D.new()
	_iron.albedo_color = Color("3a3a3a")
	_iron.emission_enabled = true
	_bar = pivot(Vector3(0.2, 0.98, 0.35))
	var bar := part(Blocks.rounded_mesh(Vector3(0.035, 0.035, 0.7), 0.006, "#ffffff r0.6"), Vector3.ZERO, _bar)
	bar.material_override = _iron
	_hammer = pivot(Vector3(1.75, 0.8, 0.95))
	var maul := BowlingAssembly.new()
	maul.cylinder(0.014, 0.4, Vector3(0.2, 0, 0), "#5b3a22 r0.6", Vector3(0, 0, 90))
	maul.box(Vector3(0.05, 0.12, 0.05), Vector3.ZERO, "#4b4f50 r0.4 m0.7")
	part(maul.build(), Vector3.ZERO, _hammer)
	_sparks = PlantKit.sparks(self, Vector3(1.45, 0.86, 1.0), Vector3(0.2, 1, 0.4))
	handle("Pump the bellows", Vector3(0.3, 0.5, 0.9), Vector3(-0.85, 1.35, 0.7), _on_pumped)
	handle("Move the iron bar", Vector3(0.5, 0.25, 0.7), Vector3(0.2, 1.0, 0.35), _on_bar)
	_strike = handle("Strike the anvil", Vector3(0.7, 0.45, 0.6), Vector3(1.45, 0.75, 1.0), _on_struck)
	_glow()


func _glow() -> void:
	_paint.emission = Color("ff4a12").lerp(Color("ffb050"), heat)
	_paint.emission_energy_multiplier = 0.25 + heat * 3.0
	_light.light_energy = 0.15 + heat * 1.6
	_iron.emission = Color("d02808").lerp(Color("ffb050"), _bright)
	_iron.emission_energy_multiplier = _bright * 2.4


func _process(delta: float) -> void:
	if heat <= 0.15 and _bright <= 0.0 or not PlantKit.is_near(self, 25.0):
		return
	heat = move_toward(heat, 0.15, delta * 0.025)
	_bright = move_toward(_bright, 0.0 if _on_anvil else maxf(heat - 0.25, 0.0) * 1.33, delta * (0.05 if _on_anvil else 0.3))
	_glow()


func _on_pumped(_player: Player) -> void:
	heat = minf(heat + 0.22, 1.0)
	_glow()
	sound("plant_blow", Vector3(-0.5, 0.8, 0), -5.0, randf_range(0.75, 0.9))
	var tween := create_tween()
	tween.tween_property(_arm, "rotation:x", 0.35, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_arm, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	if heat >= 1.0:
		Captions.say(self, "White hot.")


func _on_bar(_player: Player) -> void:
	if not _on_anvil:
		if _bright < 0.3:
			Captions.say(self, "Not hot enough to work. Pump the bellows.")
			return
	_on_anvil = not _on_anvil
	_blows = 0
	var tween := create_tween()
	tween.tween_property(_bar, "position", Vector3(1.4, 0.875, 1.05) if _on_anvil else Vector3(0.2, 0.98, 0.35), 0.5).set_trans(Tween.TRANS_SINE)
	sound("plant_chain", _bar.position, -14.0, 1.3)
	_strike.prompt = "Strike the bar" if _on_anvil else "Strike the anvil"


func _on_struck(_player: Player) -> void:
	var tween := create_tween()
	_hammer.position = Vector3(1.4, 1.2, 1.05)
	tween.tween_property(_hammer, "position", Vector3(1.4, 0.94, 1.05), 0.07)
	tween.tween_property(_hammer, "position", Vector3(1.75, 0.8, 0.95), 0.4)
	sound("plant_hammer", Vector3(1.4, 0.9, 1.0), 0.0, randf_range(0.62, 0.7))
	if not _on_anvil:
		return
	if _bright < 0.15:
		Captions.say(self, "Gone cold. Put it back in the fire.")
		return
	_sparks.restart()
	_sparks.emitting = true
	get_tree().create_timer(0.15, false).timeout.connect(func() -> void: _sparks.emitting = false)
	_blows += 1
	if _blows == 5:
		fact("plant_forged")
		Captions.say(self, "It bends the way you want. The hall rings a sixth time after you stop.", 4.0)
		get_tree().create_timer(1.4, false).timeout.connect(func() -> void: sound("plant_clang", Vector3(0, 2, -20), -16.0, 0.7))
