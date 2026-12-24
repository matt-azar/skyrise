extends Prop
## The booth's reel-to-reel recorder. Its reels turn whenever the stage runs, and
## it can play the last take back.

var running := false

var _reels: Array[Node3D] = []
var _needles: Array[Node3D] = []
var _hiss: AudioStreamPlayer3D
var _button: Interactable
var _red := StandardMaterial3D.new()
var _speed := 0.0
var _faders: Array[Node3D] = []


func _ready() -> void:
	# A sloping console: the deck leans back over the desk.
	var deck := pivot(Vector3(0, 1.17, -0.12))
	deck.rotation.x = -0.22
	rounded(Vector3(0.74, 0.62, 0.12), 0.02, Vector3.ZERO, "wood", deck)
	rounded(Vector3(0.7, 0.58, 0.02), 0.008, Vector3(0, 0, 0.056), "#b9b6ac r0.35 m0.6", deck)
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(side * 0.17, 0.12, 0.078), deck)
		var tape := cylinder(0.082 if side < 0.0 else 0.105, 0.012, Vector3.ZERO, "#2a1a14 r0.3", reel)
		tape.rotation.x = PI / 2.0
		var rim := TorusMesh.new()
		rim.inner_radius = 0.134
		rim.outer_radius = 0.144
		rim.material = Blocks.material("chrome")
		var hoop := part(rim, Vector3(0, 0, 0.009), reel)
		hoop.rotation.x = PI / 2.0
		for i: int in 3:
			var arm := pivot(Vector3(0, 0, 0.01), reel)
			arm.rotation.z = TAU * i / 3.0
			part(Shapes.prism(PackedVector2Array([Vector2(-0.02, 0.02), Vector2(0.02, 0.02), Vector2(0.036, 0.137), Vector2(-0.036, 0.137)]), 0.003, Blocks.material("chrome")), Vector3.ZERO, arm)
		cylinder(0.03, 0.02, Vector3(0, 0, 0.012), "#c9652a r0.3", reel).rotation.x = PI / 2.0
		_reels.append(reel)
	rounded(Vector3(0.2, 0.07, 0.04), 0.01, Vector3(0, -0.1, 0.08), "#14213d r0.3", deck)
	for side: float in [-1.0, 1.0]:
		cylinder(0.012, 0.03, Vector3(side * 0.13, -0.09, 0.08), "chrome", deck).rotation.x = PI / 2.0
	tube([Vector3(-0.27, 0.02, 0.085), Vector3(-0.13, -0.102, 0.085), Vector3(0.13, -0.102, 0.085), Vector3(0.275, 0.03, 0.085)], 0.0022, "#2a1a14 r0.3", deck)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.13, 0.08, 0.012), 0.006, Vector3(side * 0.22, -0.215, 0.068), "#14213d r0.3", deck)
		box(Vector3(0.11, 0.062, 0.004), Vector3(side * 0.22, -0.215, 0.074), "#f0dca8 r0.4 g0.5", deck)
		box(Vector3(0.03, 0.004, 0.002), Vector3(side * 0.22 + 0.035, -0.198, 0.077), "#b3202c r0.4", deck)
		var needle := pivot(Vector3(side * 0.22, -0.24, 0.078), deck)
		box(Vector3(0.0016, 0.048, 0.001), Vector3(0, 0.024, 0), "#121316 r0.4", needle)
		needle.rotation.z = 0.8
		_needles.append(needle)
	for i: int in 4:
		rounded(Vector3(0.032, 0.022, 0.018), 0.005, Vector3(-0.06 + i * 0.04, -0.215, 0.074), ["#c9652a r0.3", "#e2d8c2 r0.3", "#e2d8c2 r0.3", "#2f6f73 r0.3"][i], deck)
	_red.albedo_color = Color("#4a1410")
	_red.emission = Color("#ff3a24")
	_red.emission_energy_multiplier = 3.0
	part(Shapes.sphere(Vector3.ONE * 0.016, _red, 10), Vector3(0, -0.17, 0.07), deck)
	TvWeld.all(self)
	_button = handle("Play back the last take", Vector3(0.74, 0.62, 0.2), Vector3(0, 0, 0.03), _on_used, deck)
	_hiss = loop("loop_tv_foley_reel", Vector3(0, 1.2, 0), -22.0, 8.0)
	for i: int in 6: # Faders on the desk in front.
		var x := (i - 2.5) * 0.09
		box(Vector3(0.006, 0.002, 0.13), Vector3(x, 0.8135, 0.22), "#121316 r0.6")
		var cap := pivot(Vector3(x, 0.82, 0.22 + sin(i * 2.3) * 0.04))
		rounded(Vector3(0.022, 0.018, 0.032), 0.005, Vector3.ZERO, ["#c9652a r0.3", "#c79a3a r0.3", "#2f6f73 r0.3"][i % 3], cap)
		_faders.append(cap)
		handle("Slide the fader", Vector3(0.07, 0.07, 0.18), Vector3(x, 0.84, 0.22), func(_player: Player) -> void:
			var up := cap.position.z > 0.22
			sound("tv_star_card", cap.position, -22.0, 1.6)
			create_tween().tween_property(cap, "position:z", 0.17 if up else 0.27, 0.22).set_trans(Tween.TRANS_SINE))


func _stage() -> Node:
	return get_tree().get_first_node_in_group(&"tv_foley_stage")


func _on_used(player: Player) -> void:
	sound("tv_star_key", Vector3(0, 1, 0), -5.0, 0.85)
	var stage := _stage()
	if stage == null:
		return
	if int(stage.get(&"state")) != 0:
		stage.call(&"stop")
	elif not stage.call(&"play_back"):
		Captions.say(player, "Blank tape. The table by the screen is ready for you.")


func _process(delta: float) -> void:
	var stage := _stage()
	var state := int(stage.get(&"state")) if stage != null else 0
	running = state != 0
	_button.prompt = "Stop the tape" if running else "Play back the last take"
	_red.emission_enabled = state == 1
	_speed = move_toward(_speed, 1.0 if running else 0.0, delta * 1.5)
	if running and not _hiss.playing:
		_hiss.play()
	elif not running and _hiss.playing:
		_hiss.stop()
	for i: int in 2:
		_reels[i].rotation.z -= delta * _speed * (3.2 if i == 0 else 2.5)
		var level := 0.8
		if running:
			level = 0.55 - 0.9 * absf(sin(Time.get_ticks_msec() / 1000.0 * (5.0 + i)) * sin(Time.get_ticks_msec() / 1000.0 * 2.3 + i))
		_needles[i].rotation.z = lerpf(_needles[i].rotation.z, level, 1.0 - exp(-9.0 * delta))
