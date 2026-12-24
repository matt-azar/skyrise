class_name RomeCampQuarrel
extends Prop
## Scene 4.3, the first half: Brutus and Cassius quarrel across a table. The player takes
## one side and chooses how hard to say it. Whatever they choose, it ends in wine.

const LINES := "rome_camp_quarrel/"
const TENT := "rome_camp_tent/"
const START := "[1]  Speak for Brutus      [2]  Speak for Cassius      [Esc]  Leave them to it"
const TALK := "[1] [2]  Answer      [Space]  Go on      [Esc]  Leave them to it"
const POUR := "[Space]  Hold to pour the wine      [Esc]  Leave it"
const ROUNDS := 5
const BRIM := 1.0
const OVER := 1.22 # "Till the wine o'erswell the cup."
const TABLE := 0.74

## How it stands: "side", "talk", "pour", "drink" or "over".
var stage := "side"
## True while the player has to choose an answer.
var asking := false
var as_brutus := true
var heat := 0.35
var wine := 0.0
var made_up := 0 # How often they have.

var _station: PropStation
var _voices: Dictionary[bool, Voice] = {}
var _far: Voice
var _flame: MeshInstance3D
var _light: OmniLight3D
var _jug: Node3D
var _cup: Node3D
var _surface: MeshInstance3D
var _spill: MeshInstance3D
var _dagger: Node3D
var _pour: AudioStreamPlayer3D
var _stream: MeshInstance3D
var _run := 0
var _urged := false
var _camera: Tween

signal answered(which: int)
signal went_on


func _ready() -> void:
	var gold := "#a8823c r0.32 m0.9"
	var bowl: Array[Vector2] = [Vector2(0, 0), Vector2(0.042, 0), Vector2(0.04, 0.008), Vector2(0.012, 0.018), Vector2(0.011, 0.05), Vector2(0.03, 0.062), Vector2(0.052, 0.088), Vector2(0.056, 0.13), Vector2(0.052, 0.13), Vector2(0.047, 0.09), Vector2(0.0, 0.07)]
	var other := lathe(bowl, Vector3(0.16, TABLE, -0.17), gold)
	other.rotation.y = 0.4
	_cup = pivot(Vector3(0.1, TABLE, 0.14))
	lathe(bowl, Vector3.ZERO, gold, _cup)
	_surface = cylinder(0.046, 0.003, Vector3(0, 0.075, 0), "#3d0a10 r0.08", _cup)
	part(_surface.mesh, Vector3(0.16, TABLE + 0.122, -0.17))
	_spill = cylinder(0.11, 0.002, Vector3(0.1, TABLE + 0.001, 0.14), "#3d0a10 r0.08")
	_jug = pivot(Vector3(0.33, TABLE, 0.02))
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.075, 0.05), Vector2(0.078, 0.1), Vector2(0.045, 0.17), Vector2(0.032, 0.2), Vector2(0.044, 0.235), Vector2(0.038, 0.235), Vector2(0.026, 0.2), Vector2(0, 0.19)], Vector3.ZERO, "#8f5236 r0.6", _jug)
	tube([Vector3(0.034, 0.215, 0), Vector3(0.085, 0.215, 0), Vector3(0.1, 0.16, 0), Vector3(0.076, 0.1, 0)], 0.008, "#8f5236 r0.6", _jug)
	_stream = cylinder(0.004, 1.0, Vector3.ZERO, "#4a0c14 r0.1")
	_stream.visible = false
	# The taper between them
	lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.05, 0.012), Vector2(0.012, 0.02), Vector2(0.012, 0.05), Vector2(0.02, 0.06), Vector2(0, 0.055)], Vector3(-0.27, TABLE, -0.1), RomeCampKit.BRONZE)
	cylinder(0.011, 0.15, Vector3(-0.27, TABLE + 0.13, -0.1), "#d8caa2 r0.6")
	_flame = RomeFlame.add(self, Vector3(-0.27, TABLE + 0.2, -0.1), 0.075)
	_light = lamp(Vector3(-0.27, TABLE + 0.34, -0.1), Color("ffb066"), 0.5, 3.0)
	_dagger = pivot(Vector3(0.0, TABLE + 0.012, -0.12))
	var blade := (load("res://art/models/ornate_medieval_dagger/ornate_medieval_dagger.gltf") as PackedScene).instantiate() as Node3D
	_dagger.add_child(blade)
	Blocks.light_from_probes(blade)
	_dagger.rotation.y = 0.5
	_dagger.visible = false
	_pour = loop("loop_rome_camp_pour", Vector3(0.1, TABLE, 0.14), -6.0)
	_voices[true] = Voice.add_to(self, Vector3(0, 1.25, 0.75))
	_voices[false] = Voice.add_to(self, Vector3(0, 1.25, -0.75))
	_far = Voice.add_to(self, Vector3(1.6, 1.5, 3.4))
	_station = station("Sit down to the quarrel", START, Vector3(1.2, 0.35, 0.8), Vector3(0, 0.86, 0), Vector3(0, 1.3, 1.02), Vector3(0, 0.98, -0.7))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_stop)
	set_process(false)
	remember()
	_show_wine()


## The words an answer stands for: "c1_hot".
func line(brutus: bool, number: int, hot: bool) -> String:
	return "%s%s%d_%s" % [LINES, "b" if brutus else "c", number, "hot" if hot else "cool"]


func _begin() -> void:
	_run += 1
	stage = "side"
	heat = 0.35
	asking = false
	_dagger.visible = false
	_station.say_hint(START)
	set_process(true)
	Captions.offer(self, ["Brutus. You are in the right, and tired of it.", "Cassius. You are owed an answer, and loved."])


func _stop() -> void:
	_run += 1
	set_process(false)
	asking = false
	for voice: Voice in [_voices[true], _voices[false], _far]:
		if voice.is_speaking():
			voice.quiet()
	Captions.hush(self)
	_pour.stop()
	_stream.visible = false
	_jug.transform = Transform3D(Basis.IDENTITY, Vector3(0.33, TABLE, 0.02))
	_cup.position = Vector3(0.1, TABLE, 0.14)
	_dagger.visible = false
	_flame.scale = Vector3.ONE
	_light.light_energy = 0.5
	_station.hint = START
	answered.emit(-1)
	went_on.emit()


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if stage == "side" and picked in [0, 1]:
		_quarrel(picked == 0)
	elif asking and picked in [0, 1]:
		answered.emit(picked)
	elif RomeCampKit.fire(event) and stage in ["talk", "over"]:
		went_on.emit()
	elif RomeCampKit.fire(event) and stage == "drink":
		went_on.emit()


func _process(delta: float) -> void:
	var high := lerpf(0.8, 2.1, heat) * (1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.013))
	_flame.scale = Vector3.ONE * move_toward(_flame.scale.x, high, delta * 1.6)
	_light.light_energy = lerpf(_light.light_energy, 0.3 + heat * 0.7, 1.0 - exp(-4.0 * delta))
	if stage == "pour":
		_pouring(delta)


## One side of the quarrel is the player's.
func _quarrel(brutus: bool) -> void:
	var mine := _run
	as_brutus = brutus
	stage = "talk"
	Captions.offer(self, [])
	_station.say_hint(TALK)
	var near := 1.02 if brutus else -1.02
	_move_camera(Vector3(0, 1.3, near), Vector3(0, 0.98, -0.7 if brutus else 0.7))
	for number: int in range(1, ROUNDS + 1):
		for side: bool in [false, true]: # Cassius begins.
			var hot := heat > randf_range(0.35, 0.6)
			if side == brutus:
				var first := number % 2 == 1 # The harder answer is not always the first.
				var answers := [line(side, number, first), line(side, number, not first)]
				Captions.offer(self, answers.map(func(id: String) -> String: return RomeCampKit.one_line(Voice.text_of(id))))
				asking = true
				var picked: int = await answered
				asking = false
				if mine != _run:
					return
				Captions.offer(self, [])
				hot = (picked == 0) == first
			await _speak(line(side, number, hot), side)
			if mine != _run:
				return
			heat = clampf(heat + (0.18 if hot else -0.14), 0.0, 1.0)
			if number == 5 and not side and hot:
				_dagger.visible = true
				sound("rome_camp_slice", _dagger.position, -10.0)
			elif number == 5 and side:
				_dagger.visible = false
		if number == 4: # Somebody outside has heard.
			_far.speak(TENT + "poet")
			await _wait_for(_far)
			if mine != _run:
				return
			await _speak(TENT + "poet_out", true)
			if mine != _run:
				return
	for last: Array in [["b6", true], ["c6", false], ["b7", true], ["c7", false]]:
		heat = maxf(heat - 0.25, 0.1)
		await _speak(LINES + String(last[0]), last[1])
		if mine != _run:
			return
	await _speak(TENT + "bowl", true)
	if mine != _run:
		return
	wine = 0.0
	_urged = false
	_show_wine()
	stage = "pour"
	_station.say_hint(POUR)


func _speak(id: String, brutus: bool) -> void:
	_voices[brutus].speak(id)
	await _wait_for(_voices[brutus])


func _wait_for(voice: Voice) -> void:
	var mine := _run
	var skipped := [false] # A press of Space goes on.
	var skip := func() -> void: skipped[0] = true
	went_on.connect(skip)
	while mine == _run and voice.is_speaking() and not skipped[0]:
		await get_tree().process_frame
	went_on.disconnect(skip)
	if mine == _run and voice.is_speaking():
		voice.quiet()


func _pouring(delta: float) -> void:
	var held := _station.is_held()
	var lifted := Transform3D(Basis(Vector3.BACK, 1.25), Vector3(0.33, TABLE + 0.25, 0.12))
	var home := Transform3D(Basis.IDENTITY, Vector3(0.33, TABLE, 0.02))
	_jug.transform = _jug.transform.interpolate_with(lifted if held else home, 1.0 - exp(-9.0 * delta))
	var pours := held and _jug.position.y > TABLE + 0.2
	_stream.visible = pours
	if pours:
		var from := _jug.transform * Vector3(-0.03, 0.235, 0)
		var to := Vector3(0.1, TABLE + 0.075 + minf(wine, BRIM) * 0.05, 0.14)
		var along := to - from
		_stream.transform = Transform3D(Basis(Quaternion(Vector3.UP, along.normalized())).scaled_local(Vector3(1, along.length(), 1)), (from + to) / 2.0)
		if not _pour.playing:
			_pour.play()
		_pour.pitch_scale = 0.9 + wine * 0.35
		wine += delta * 0.3
		_show_wine()
	else:
		_pour.stop()
	if wine > 0.3 and not held and wine < OVER and not _urged:
		_urged = true
		_voices[false].speak(TENT + "thirsty")
	if wine >= OVER:
		_stream.visible = false
		_pour.stop()
		_jug.transform = home
		_drink()


func _show_wine() -> void:
	var full := minf(wine, BRIM)
	_surface.visible = wine > 0.01
	_surface.position.y = 0.072 + full * 0.055
	_surface.scale = Vector3(lerpf(0.5, 1.13, sqrt(full)), 1, lerpf(0.5, 1.13, sqrt(full)))
	var over := clampf((wine - BRIM) / (OVER - BRIM), 0.0, 1.0)
	_spill.visible = over > 0.0
	_spill.scale = Vector3(over, 1, over * 1.3)


func _drink() -> void:
	var mine := _run
	stage = "drink"
	if not _urged:
		await _speak(TENT + "thirsty", false)
		if mine != _run:
			return
	Captions.say(self, "Over the brim, and onto the case of Lucius Pella.")
	_station.say_hint("[Space]  Drink it      [Esc]  Leave it")
	await went_on
	if mine != _run:
		return
	stage = "over"
	_station.say_hint("[Space]  Go on      [Esc]  Leave the table")
	await _speak(TENT + "bury", true)
	if mine != _run:
		return
	var up := to_local(_station.view.global_position) + (Vector3(0, 0.95, 0) - to_local(_station.view.global_position)).normalized() * 0.28
	var lift := create_tween().set_trans(Tween.TRANS_SINE)
	lift.tween_property(_cup, ^"position", up - Vector3(0, 0.14, 0), 0.7)
	lift.tween_callback(func() -> void:
		sound("rome_camp_gulp", up)
		wine = 0.12
		_show_wine())
	lift.tween_interval(1.0)
	lift.tween_property(_cup, ^"position", Vector3(0.1, TABLE, 0.14), 0.6)
	lift.tween_callback(func() -> void: sound("rome_camp_goblet", _cup.position, -4.0))
	await lift.finished
	if mine != _run:
		return
	made_up += 1
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["quarrel"] = made_up
		rome.tell(&"quarrel", {"side": "brutus" if as_brutus else "cassius"})
	# The news of Portia, quietly.
	for last: Array in [["angry", false, 0.6], ["griefs", true, 0.8], ["portia", true, 1.4], ["ha", false, 0.7], ["dead", true, 1.6], ["killing", false, 0.0]]:
		if String(last[0]) == "portia":
			create_tween().tween_property(self, ^"heat", 0.0, 3.0)
		await _speak(TENT + String(last[0]), last[1])
		if mine != _run:
			return
		await get_tree().create_timer(float(last[2]) + 0.05, false).timeout
		if mine != _run:
			return
	_station.say_hint("[Esc]  Say good night")


func _move_camera(eye: Vector3, focus: Vector3) -> void:
	if _camera != null:
		_camera.kill()
	var to := global_transform * Transform3D(Basis.looking_at(focus - eye), eye)
	var from := _station.view.global_transform
	if from.is_equal_approx(to):
		return
	_camera = create_tween().set_trans(Tween.TRANS_SINE)
	_camera.tween_method(func(done: float) -> void: _station.aim(from.interpolate_with(to, done)), 0.0, 1.0, 0.9)


func capture() -> Dictionary:
	return {"made_up": made_up, "wine": wine}


func restore(state: Dictionary) -> void:
	made_up = int(state.get("made_up", 0))
	wine = float(state.get("wine", 0.0))
	_show_wine()
