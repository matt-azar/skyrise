class_name MobyWorksGrindstone
extends Prop
## The grindstone. Hold to work the treadle, and whatever the player carries that has an
## edge goes to the stone. Otherwise it is the jack-knife that lies on the frame.
## The stone turns about Z.

const AXLE := Vector3(0, 0.74, 0)
const RADIUS := 0.27
const TOUCH := Vector3(0.0, 1.0, 0.035)
const KEEN := 5.0 # Seconds.

var desk: PropStation
var keen := 0.0

var _stone: Node3D
var _treadle: Node3D
var _spin := 0.0
var _sparks: CPUParticles3D
var _turning: AudioStreamPlayer3D
var _biting: AudioStreamPlayer3D
var _knife: Node3D
var _guest: Node3D
var _light: OmniLight3D
var _done := false


func _ready() -> void:
	_stone = pivot(AXLE)
	var stone := MobyWorksMold.new()
	stone.lathe([Vector2(0.02, -0.045), Vector2(RADIUS - 0.006, -0.045), Vector2(RADIUS, -0.036), Vector2(RADIUS - 0.004, 0.0), Vector2(RADIUS, 0.036), Vector2(RADIUS - 0.006, 0.045), Vector2(0.02, 0.045)], Vector3.ZERO, "#6a604f r0.95", Vector3(90, 0, 0), 36)
	stone.box(Vector3(0.09, 0.09, 0.11), Vector3.ZERO, "#4a3524 r0.75")
	stone.rod(0.014, 0.44, Vector3.ZERO, MobyWorksThings.IRON, Vector3(90, 0, 0), 8)
	for i: int in 5: # Stains and a chip, or nobody could see it turn.
		stone.box(Vector3(0.045, 0.008 + 0.006 * (i % 3), 0.002), Vector3(sin(i * 1.3) * 0.17, cos(i * 1.3) * 0.17, 0.0455), "#4d463b r0.95", Vector3(0, 0, i * 40))
	stone.tube([Vector3(0, 0, -0.2), Vector3(0, 0, -0.22), Vector3(0.06, 0, -0.22), Vector3(0.06, 0, -0.27)], 0.012, MobyWorksThings.IRON, 6)
	part(stone.mesh(), Vector3.ZERO, _stone)
	_treadle = pivot(Vector3(-0.32, 0.12, 0.1))
	part(MobyWorksMold.new().box(Vector3(0.62, 0.025, 0.11), Vector3(0.3, 0, 0), "moby_beam_loose").mesh(), Vector3.ZERO, _treadle)
	_knife = pivot(Vector3(0.34, 0.64, 0.17))
	part(jack_knife(), Vector3.ZERO, _knife)
	_guest = pivot(TOUCH)
	_sparks = CPUParticles3D.new()
	_sparks.amount = 46
	_sparks.lifetime = 0.55
	_sparks.emitting = false
	_sparks.local_coords = false
	_sparks.direction = Vector3(1, 0.5, 0.25)
	_sparks.spread = 20.0
	_sparks.initial_velocity_min = 1.6
	_sparks.initial_velocity_max = 3.6
	_sparks.gravity = Vector3(0, -6.5, 0)
	_sparks.scale_amount_min = 0.5
	_sparks.particle_flag_align_y = true
	var streak := BoxMesh.new()
	streak.size = Vector3(0.0025, 0.03, 0.0025)
	streak.material = Blocks.material("#ffb04a g4")
	_sparks.mesh = streak
	_sparks.position = TOUCH
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)
	_light = lamp(TOUCH + Vector3(0.15, 0.15, 0.2), Color(1.0, 0.6, 0.25), 0.0, 1.8)
	_light.hide()
	_turning = loop("loop_moby_works_stone", AXLE, -9.0, 9.0)
	_biting = loop("loop_moby_works_grind", TOUCH, -7.0, 12.0)
	desk = station("Work the grindstone", "Hold [Space]  Treadle     [Esc]  Leave", Vector3(0.7, 0.75, 0.4), Vector3(0, 0.75, 0), Vector3(-0.32, 1.52, 0.62), Vector3(0.05, 0.92, 0))
	desk.began.connect(_begin)
	desk.finished.connect(_stop)


static func jack_knife() -> ArrayMesh:
	var mold := MobyWorksMold.new()
	mold.prism([Vector2(-0.01, 0), Vector2(0.095, 0.002), Vector2(0.102, 0.012), Vector2(0.085, 0.02), Vector2(-0.01, 0.02)], 0.0022, Vector3(0.02, -0.01, 0), MobyWorksThings.EDGE)
	mold.rounded(Vector3(0.105, 0.024, 0.014), 0.006, Vector3(-0.04, 0, 0), "#6b4a2b r0.5")
	return mold.mesh()


func _begin() -> void:
	keen = 0.0
	_done = false
	for old: Node in _guest.get_children():
		old.queue_free()
	var held := Hands.carried(self)
	var mesh: Mesh = null
	if held != null:
		match held.id:
			&"harpoon":
				mesh = MobyWorksThings.harpoon_mesh()
			&"lance":
				mesh = MobyWorksThings.lance_mesh()
	_knife.visible = mesh != null
	if mesh != null:
		var node := part(mesh, Vector3(1.05, 0.012, 0.24), _guest) # The head on the stone, the pole out to one side.
		node.rotation = Vector3(0, 1.36, 0.0)
	else:
		var node := part(jack_knife(), Vector3(-0.045, 0.014, 0), _guest)
		node.rotation = Vector3(PI / 2.0 - 0.3, 0, 0)
		Captions.say(self, "“My jack-knife here needs the grindstone.”")
	_guest.show()


func _stop() -> void:
	_guest.hide()
	_knife.show()


func _process(delta: float) -> void:
	var pushing := desk.is_held()
	if not pushing and _spin <= 0.01:
		return
	_spin = move_toward(_spin, 11.0 if pushing else 0.0, delta * (9.0 if pushing else 3.5))
	_stone.rotation.z = wrapf(_stone.rotation.z - _spin * delta, -PI, PI)
	_treadle.rotation.z = 0.08 + 0.1 * sin(_stone.rotation.z)
	var biting := pushing and _spin > 5.0
	_sparks.emitting = biting
	_light.visible = biting
	_light.light_energy = randf_range(0.5, 1.1)
	_sound(_turning, _spin > 0.6)
	_sound(_biting, biting)
	_turning.pitch_scale = clampf(_spin / 9.0, 0.4, 1.2)
	if biting:
		keen += delta
		if keen > KEEN and not _done:
			_done = true
			var held := Hands.carried(self)
			if held != null and held.id in [&"harpoon", &"lance"]:
				held.data["sharp"] = true
				Captions.say(self, "You could shave with it, and Queequeg does.")
			else:
				Captions.say(self, "It will mend a pen now, or open one oyster.")
	if _spin <= 0.01:
		_sound(_turning, false)


func _sound(speaker: AudioStreamPlayer3D, on: bool) -> void:
	if on and not speaker.playing:
		speaker.play()
	elif not on and speaker.playing:
		speaker.stop()
