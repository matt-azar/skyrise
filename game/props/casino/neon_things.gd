class_name CasinoNeonThings
extends Prop
## Small things in Hob Pickett's workshop. `thing` says which one this is.

@export var thing := "radio" ## radio, coffee, apron, tape, gases, patterns or cactus

const TUNES: Array[String] = ["loop_hotel_radio_music", "loop_radio_lonely", "loop_radio_between"]
const TUNE_WORDS: Array[String] = ["A dance band, from a very long way off.", "Somebody's guitar, out past the last streetlight.", "Nothing now but the desert between stations."]
const TAPES := 7

var state := 0

var _speaker: AudioStreamPlayer3D
var _voice: Voice
var _moving: Array[Node3D] = []
var _handle: Interactable
var _samples: Array[CasinoNeonLook.Glass] = []


func _ready() -> void:
	set_process(false)
	match thing:
		"radio":
			_radio()
		"coffee":
			handle("Pour a coffee", Vector3(0.3, 0.32, 0.3), Vector3(0, 0.15, 0), func(player: Player) -> void:
				var mug := BreakMug.new("HOB", "#2fa39b")
				mug.pour()
				Hands.of(player).take(mug)
				sound("radio_pour")
				Captions.say(self, "Still hot. It's always still hot.", 3.0))
		"apron":
			_apron()
		"tape":
			_tape()
		"gases":
			_gases()
		"patterns":
			_patterns()


func _process(delta: float) -> void: # Only while the tape runs.
	for reel: Node3D in _moving:
		reel.rotation.z -= delta * 3.0
	if not _voice.playing:
		set_process(false)


func _radio() -> void:
	_speaker = loop(TUNES[0], Vector3(0, 0.12, 0.05), -10.0, 9.0)
	var knob := pivot(Vector3(0.13, 0.1, 0.085))
	cylinder(0.022, 0.014, Vector3.ZERO, "#ecdcb6 r0.4", knob).rotation.x = PI / 2.0
	box(Vector3(0.004, 0.02, 0.003), Vector3(0, 0.008, 0.008), "#7c1e26", knob)
	_moving.append(knob)
	_handle = handle("Turn on the radio", Vector3(0.42, 0.28, 0.22), Vector3(0, 0.13, 0.02), func(_player: Player) -> void:
		state = (state + 1) % (TUNES.size() + 1)
		sound("casino_neon_tick", Vector3(0, 0.1, 0.1))
		if state > 0:
			Captions.say(self, TUNE_WORDS[state - 1], 3.5)
		_show_radio())
	remember()
	_show_radio()


func _show_radio() -> void:
	_moving[0].rotation.z = -state * 0.9
	_speaker.stop()
	if state > 0:
		_speaker.stream = Sounds.stream(TUNES[state - 1])
		_speaker.play()
	_handle.prompt = "Turn on the radio" if state == 0 else "Turn the dial" if state < TUNES.size() else "Turn off the radio"


func _apron() -> void:
	var cloth := pivot(Vector3(0, -0.02, 0.05))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.17, -0.26), Vector2(0.31, -0.36), Vector2(0.33, -0.98), Vector2(0.14, -1.0), Vector2(-0.12, -0.99), Vector2(-0.33, -0.97), Vector2(-0.3, -0.36), Vector2(-0.17, -0.26)]), 0.03, Blocks.material("#8a5a34 r0.85")), Vector3.ZERO, cloth)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.17, -0.5), Vector2(0.17, -0.5), Vector2(0.16, -0.72), Vector2(-0.16, -0.72)]), 0.012, Blocks.material("#74482a r0.85")), Vector3(0, 0, 0.02), cloth)
	tube([Vector3(-0.12, 0, 0), Vector3(-0.05, 0.1, 0), Vector3(0.05, 0.1, 0), Vector3(0.12, 0, 0)], 0.009, "#5b3820 r0.8", cloth)
	for spot: Vector2 in [Vector2(0.1, -0.4), Vector2(-0.08, -0.82), Vector2(0.18, -0.86)]:
		part(Shapes.sphere(Vector3(0.05, 0.04, 0.008), Blocks.material("#2a1a10 r0.95"), 10), Vector3(spot.x, spot.y, 0.0165), cloth)
	_moving.append(cloth)
	_handle = handle("Put on the apron", Vector3(0.6, 1.0, 0.16), Vector3(0, -0.5, 0.06), func(_player: Player) -> void:
		state = 1 - state
		sound("casino_neon_cloth")
		Captions.say(self, "It ties twice around. The burns are all in places you'd expect." if state == 1 else "Back on its nail.", 3.5)
		_show_apron())
	remember()


func _show_apron() -> void:
	_moving[0].visible = state == 0
	_handle.prompt = "Put on the apron" if state == 0 else "Hang up the apron"


func _tape() -> void:
	for x: float in [-0.095, 0.095]:
		var reel := pivot(Vector3(x, 0.2, 0.082))
		cylinder(0.08, 0.008, Vector3.ZERO, "#3a2418 r0.4", reel).rotation.x = PI / 2.0
		for i: int in 3:
			var hole := cylinder(0.018, 0.003, Vector3(cos(TAU * i / 3.0), sin(TAU * i / 3.0), 0) * 0.045 + Vector3(0, 0, 0.004), "#c9bfa6 r0.5", reel)
			hole.rotation.x = PI / 2.0
		_moving.append(reel)
	_voice = Voice.add_to(self, Vector3(0, 0.15, 0.1))
	handle("Play Hob's tape", Vector3(0.44, 0.34, 0.2), Vector3(0, 0.16, 0.03), func(_player: Player) -> void:
		sound("casino_neon_tick", Vector3(0, 0.05, 0.1), 0.0, 0.7)
		_voice.speak("casino_neon/tape_%d" % (state + 1))
		state = (state + 1) % TAPES
		set_process(true))
	remember()


func _gases() -> void:
	for i: int in CasinoNeonPiece.GASES.size():
		var gas := CasinoNeonPiece.GASES[i]
		var x := (i - 1.5) * 0.3
		var glass := CasinoNeonLook.Glass.new()
		var line := PackedVector2Array()
		for k: int in 23: # A little coil, to show the color.
			line.append(Vector2(x + sin(k * 1.1) * 0.055, 1.42 + k * 0.012))
		glass.add(line, 0.13, CasinoNeonPiece.color_of({"gas": gas, "glass": "clear"}), 1048575, 0.0, 0.03, 0.007, 0.1)
		glass.build(self)
		_samples.append(glass)
		var tag := words(["NEON", "ARGON", "HELIUM", "KRYPTON"][i], 0.036, Vector3(x, 1.33, 0.125), Color("ecdcb6"), "sign")
		tag.shaded = true
		handle("Try the " + gas, Vector3(0.24, 0.5, 0.12), Vector3(x, 1.5, 0.14), _try_gas.bind(i))


func _try_gas(_player: Player, i: int) -> void:
	const SAYS: Array[String] = ["Neon. Red-orange, and the only one that's really neon.", "Argon, with a drop of mercury. Blue. Give it coated glass and it's nearly anything.",
			"Helium. Peach, and it runs hot.", "Krypton. Pale, expensive, and a little sad."]
	sound("casino_neon_strike", Vector3((i - 1.5) * 0.3, 1.5, 0), -8.0)
	Captions.say(self, SAYS[i], 4.0)
	var fade := create_tween()
	fade.tween_method(_samples[i].power, 0.2, 1.0, 0.25)
	fade.tween_interval(5.0)
	fade.tween_method(_samples[i].power, 1.0, 0.0, 0.4)


func _patterns() -> void:
	# Papers on the wall, each with its pattern in blue pencil.
	var patterns: Array = CasinoNeonLook.data().patterns
	var paper := SurfaceTool.new()
	var ink := SurfaceTool.new()
	paper.begin(Mesh.PRIMITIVE_TRIANGLES)
	ink.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in patterns.size():
		var at := Vector3((i % 3 - 1) * 0.66, 1.95 - (i / 3) * 0.66, 0.012)
		var turn := Transform3D(Basis(Vector3.BACK, 0.05 * sin(i * 2.4)), at)
		paper.append_from(Shapes.loose(Blocks.box_mesh(Vector3(0.56, 0.58, 0.004), "#ffffff")), 0, turn)
		var path := PackedVector3Array()
		for point: Vector2 in CasinoNeonLook.centered(CasinoNeonLook.bent(CasinoNeonLook.trace(patterns[i].lengths, patterns[i].turns, patterns[i].start))):
			path.append(Vector3(point.x * 0.85, point.y * 0.85 + 0.03, 0.004))
		ink.append_from(Shapes.loose(Shapes.tube(path, 0.004, null, 4)), 0, turn)
		var name_tag := words(patterns[i].title, 0.036, turn * Vector3(0, -0.245, 0.005), Color("2c4f9a"), "hand")
		name_tag.shaded = true
		handle("Lay this on the bench", Vector3(0.54, 0.56, 0.06), at, func(_player: Player) -> void:
			var bench := get_tree().get_first_node_in_group(&"casino_neon_bench") as CasinoNeonBench
			var took := bench != null and bench.lay_out(patterns[i].id)
			sound("casino_neon_paper", at)
			Captions.say(self, "%s. It's on the bench." % String(patterns[i].title).get_slice(",", 0) if took else "Something is on the bench already. Finish that first.", 3.0))
	paper.set_material(Blocks.material("#d9cfb4 r0.95"))
	ink.set_material(Blocks.material("#2c4f9a r0.9"))
	part(paper.commit(), Vector3.ZERO)
	part(ink.commit(), Vector3.ZERO)


func capture() -> Dictionary:
	return {"state": state}


func restore(kept: Dictionary) -> void:
	state = int(kept.get("state", 0))
	match thing:
		"radio":
			state = clampi(state, 0, TUNES.size())
			_show_radio()
		"apron":
			state = clampi(state, 0, 1)
			_show_apron()
		"tape":
			state = posmod(state, TAPES)
