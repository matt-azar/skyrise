extends Prop
## A hot plate with a kettle on it. It whistles when it boils, makes tea, and
## turns itself off, as the rules say it must.

const BOILS := 9.0 # Seconds.
const TIMER := 75.0
const COIL := Vector3(0, 0.103, -0.01)

var on := false
var heat := 0.0 # 1 boils.

var _left := 0.0
var _coil := StandardMaterial3D.new()
var _knob: Node3D
var _switch: Interactable
var _kettle: Interactable
var _boil: AudioStreamPlayer3D
var _whistle: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_coil.albedo_color = Color("2a2624")
	_coil.emission_enabled = true
	_coil.emission = Color("ff4a18")
	_coil.emission_energy_multiplier = 0.0
	for i: int in 3:
		var ring := TorusMesh.new()
		ring.outer_radius = 0.108 - i * 0.03
		ring.inner_radius = ring.outer_radius - 0.012
		ring.material = _coil
		part(ring, COIL)
	_knob = pivot(Vector3(0.09, 0.045, 0.164))
	cylinder(0.018, 0.02, Vector3(0, 0, 0.008), "#1b1e1d r0.4", _knob).rotation.x = PI / 2.0
	box(Vector3(0.004, 0.016, 0.003), Vector3(0, 0.008, 0.019), "#e8e2cc r0.5", _knob)
	var pot := pivot(Vector3(0, 0.11, -0.01))
	lathe([Vector2(0, 0), Vector2(0.088, 0), Vector2(0.095, 0.02), Vector2(0.088, 0.07), Vector2(0.055, 0.11), Vector2(0.03, 0.118), Vector2(0, 0.12)], Vector3.ZERO, "#2f5a4c r0.3", pot)
	ball(0.012, Vector3(0, 0.128, 0), "#1b1e1d r0.4", pot)
	tube([Vector3(0.07, 0.04, 0), Vector3(0.115, 0.07, 0), Vector3(0.135, 0.105, 0)], 0.012, "#2f5a4c r0.3", pot)
	tube([Vector3(-0.06, 0.1, 0), Vector3(-0.055, 0.17, 0), Vector3(0, 0.195, 0), Vector3(0.055, 0.17, 0), Vector3(0.06, 0.1, 0)], 0.007, "#1b1e1d r0.4", pot)
	_switch = handle("Turn on the hot plate", Vector3(0.34, 0.09, 0.08), Vector3(0, 0.045, 0.17), func(_player: Player) -> void: _turn(not on))
	_switch.name = "Knob"
	_kettle = handle("Pour some tea", Vector3(0.28, 0.24, 0.24), Vector3(0, 0.22, -0.02), _pour)
	_kettle.name = "Kettle"
	_boil = loop("loop_security_watch_boil", COIL, -24.0, 8.0)
	_whistle = loop("loop_security_watch_whistle", COIL + Vector3(0, 0.1, 0), -22.0, 12.0)
	set_process(false)


func _turn(now: bool) -> void:
	on = now
	_left = TIMER
	_switch.prompt = "Turn off the hot plate" if on else "Turn on the hot plate"
	sound("click", _knob.position, -8.0, 0.8)
	create_tween().tween_property(_knob, "rotation:z", -2.2 if on else 0.0, 0.2)
	set_process(true)


func _process(delta: float) -> void:
	heat = move_toward(heat, 1.0 if on else 0.0, delta / (BOILS if on else 60.0))
	var glow := _coil.emission_energy_multiplier
	_coil.emission_energy_multiplier = move_toward(glow, 1.8 if on else 0.0, delta * 0.6)
	if on:
		_left -= delta
		if _left <= 0.0:
			_turn(false)
	_run(_boil, on and heat > 0.55)
	_run(_whistle, on and heat >= 1.0)
	if not on and heat <= 0.0 and glow <= 0.0:
		set_process(false)


func _run(speaker: AudioStreamPlayer3D, now: bool) -> void:
	if now and not speaker.playing:
		speaker.play()
	elif not now and speaker.playing:
		speaker.stop()


func _pour(player: Player) -> void:
	if heat < 0.9:
		Captions.say(self, "It isn't hot yet." if on else "Stone cold. The knob is on the front.")
		return
	sound("security_watch_pour", COIL, -8.0)
	heat = 0.55
	var mug := Held.new(&"mug", "Mug of tea", Vector3(0.09, 0.09, 0.09))
	mug.verb = "Drink"
	mug.data = {"sips": 3}
	mug.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.24, -0.45))
	var cup := MeshInstance3D.new()
	cup.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.04, 0.01), Vector2(0.04, 0.09), Vector2(0.036, 0.09), Vector2(0.034, 0.012), Vector2(0, 0.012)]), Blocks.material("#e8e2cc r0.35"))
	mug.add_child(cup)
	var tea := MeshInstance3D.new()
	tea.mesh = Blocks.cylinder_mesh(Vector3(0.07, 0.002, 0.07), "#6b3a1c r0.15")
	tea.position.y = 0.078
	mug.add_child(tea)
	mug.on_use = func(drinker: Player) -> void:
		var left := int(mug.data.sips) - 1
		if left < 0:
			return
		mug.data["sips"] = left
		Sounds.play(drinker, "security_watch_sip", Vector3(0, 1.5, 0), -8.0)
		tea.position.y -= 0.02
		if left == 0:
			tea.hide()
			mug.title = "Empty mug"
			mug.verb = ""
			Hands.of(drinker).describe()
			Captions.say(drinker, "Strong enough to stand a spoon in. Somebody has: the spoon mark is still there.")
	Hands.of(player).take(mug)


func capture() -> Dictionary:
	return {"heat": heat}


func restore(state: Dictionary) -> void:
	heat = clampf(float(state.get("heat", 0.0)), 0.0, 1.0)
	set_process(true)
