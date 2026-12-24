extends Prop
## The only diamond saw on the Moon. It takes one slice, thin enough to see through, and sends it
## to the box beside the microscope.

const BLADE := Vector3(0.02, 0.29, -0.02)
const CARRIAGE := Vector3(0.2, 0.135, 0.13)

var _rocks: MoonLabRocks
var _blade: Node3D
var _carriage: Node3D
var _on := ""
var _shown: Node3D
var _handle: Interactable
var _whine: AudioStreamPlayer3D
var _spray: CPUParticles3D
var _speed := 0.0
var _is_busy := false


func _ready() -> void:
	_blade = pivot(BLADE)
	cylinder(0.15, 0.004, Vector3.ZERO, "#c3c8ca r0.2 m0.9", _blade).rotation.z = PI / 2.0
	cylinder(0.04, 0.02, Vector3.ZERO, "#8b9194 r0.4 m0.7", _blade).rotation.z = PI / 2.0
	for i: int in 6: # Seen turning only by these.
		var hole := cylinder(0.012, 0.006, Vector3(0, cos(TAU * i / 6.0), sin(TAU * i / 6.0)) * 0.095, "#2a2d2e r0.7", _blade)
		hole.rotation.z = PI / 2.0
	tube([Vector3(-0.13, 0.29, -0.02), Vector3(0.05, 0.29, -0.02)], 0.014, "#8b9194 r0.4 m0.7")
	# The guard over the top of the blade.
	for side: float in [-1.0, 1.0]:
		var half := PackedVector2Array([Vector2(-0.175, 0.02), Vector2(-0.16, 0.09), Vector2(-0.11, 0.145), Vector2(0, 0.175), Vector2(0.11, 0.145), Vector2(0.16, 0.09), Vector2(0.175, 0.02)])
		var guard := part(Shapes.prism(half, 0.006, Blocks.material("#d2571e r0.5")), BLADE + Vector3(side * 0.022, 0, 0))
		guard.rotation.y = PI / 2.0
	_carriage = pivot(CARRIAGE)
	rounded(Vector3(0.26, 0.022, 0.2), 0.005, Vector3(0.0, 0, 0), "#8b9194 r0.4 m0.7", _carriage)
	rounded(Vector3(0.03, 0.09, 0.14), 0.006, Vector3(0.115, 0.05, 0), "#8b9194 r0.4 m0.7", _carriage)
	cylinder(0.009, 0.1, Vector3(0.15, 0.06, 0), "#b4b9bb r0.38 m0.75", _carriage).rotation.z = PI / 2.0
	cylinder(0.026, 0.018, Vector3(0.2, 0.06, 0), "#101112 r0.5", _carriage).rotation.z = PI / 2.0
	words("DIAMOND SAW", 0.028, Vector3(-0.22, 0.05, 0.262), Color("2a2d2e"), "sign")
	words("KEEP HANDS CLEAR", 0.013, Vector3(-0.22, 0.022, 0.262), Color("a8371f"), "typed")
	_spray = CPUParticles3D.new()
	_spray.emitting = false
	_spray.amount = 40
	_spray.lifetime = 0.7
	_spray.gravity = Vector3.DOWN * MoonBase.GRAVITY
	_spray.direction = Vector3(0, 0.5, 1)
	_spray.spread = 16.0
	_spray.initial_velocity_min = 0.5
	_spray.initial_velocity_max = 1.1
	var drop := QuadMesh.new()
	drop.size = Vector2.ONE * 0.006
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color("9a9890")
	wet.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	drop.material = wet
	_spray.mesh = drop
	_spray.position = BLADE + Vector3(0, -0.12, 0.06)
	add_child(_spray)
	_whine = loop("loop_moon_lab_saw", BLADE, -12.0, 16.0)
	_handle = handle("Diamond saw", Vector3(0.8, 0.5, 0.55), Vector3(0, 0.27, 0), _use)
	set_process(false)
	FloorManager.when_complete(func() -> void:
		_rocks = MoonLabRocks.of(self)
		if _rocks != null:
			_rocks.hands_changed.connect(_describe)
			_rocks.changed.connect(_check)
			_describe())


func _describe() -> void:
	var whole := _uncut()
	_handle.prompt = "Take the rock from the saw" if not _on.is_empty() else ("Use the diamond saw" if whole.is_empty() else "Cut a slice of the " + _rocks.title(whole).to_lower())


func _uncut() -> String:
	for id: String in _rocks.carried():
		if not _rocks.is_cut[id]:
			return id
	return ""


func _check() -> void:
	if not _on.is_empty() and _rocks.where[_on] != "saw" and not _is_busy:
		_set_on("")
	_describe()


func _set_on(id: String) -> void:
	_on = id
	if _shown != null:
		_shown.queue_free()
		_shown = null
	if not id.is_empty():
		_shown = _rocks.model(id)
		_shown.scale = Vector3.ONE * 0.75
		_shown.rotation.y = PI # The end that comes off is toward the blade.
		_shown.position = Vector3(-0.06, 0.011, 0)
		_carriage.add_child(_shown)


func _use(player: Player) -> void:
	if _rocks == null or _is_busy:
		return
	if not _on.is_empty():
		var id := _on
		if _rocks.give(player, id):
			_set_on("")
			_describe()
			sound("clink", CARRIAGE, -10.0, 0.8)
		return
	var whole := _uncut()
	if whole.is_empty():
		if _rocks.carried().is_empty():
			Captions.say(self, "Bring a rock to cut.")
		else:
			Captions.say(self, "This rock has already been cut.")
		return
	_rocks.take_from(player, whole)
	if (_rocks.kinds[whole].look as Dictionary).shape == "jar": # Dust needs no saw.
		_rocks.cut(whole)
		_rocks.give(player, whole)
		sound("moon_lab_slide", CARRIAGE, -8.0)
		Captions.say(self, "Soil does not need to be cut. The slide is in the box by the microscope.")
		return
	_rocks.put(whole, "saw")
	_set_on(whole)
	_run()


func _run() -> void:
	_is_busy = true
	_handle.prompt = "Cutting"
	set_process(true)
	sound("switch", BLADE, -8.0)
	_whine.play()
	var tween := create_tween()
	tween.tween_property(self, ^"_speed", 40.0, 0.8)
	tween.parallel().tween_property(_whine, ^"pitch_scale", 1.0, 0.8).from(0.4)
	tween.tween_property(_carriage, ^"position:z", CARRIAGE.z - 0.1, 0.6)
	tween.tween_callback(func() -> void:
		_spray.emitting = true
		create_tween().tween_property(_whine, ^"pitch_scale", 0.72, 0.3))
	tween.tween_property(_carriage, ^"position:z", CARRIAGE.z - 0.24, 2.6)
	tween.tween_callback(func() -> void:
		_spray.emitting = false
		_rocks.cut(_on)
		_set_on(_on)
		create_tween().tween_property(_whine, ^"pitch_scale", 1.0, 0.2))
	tween.tween_property(_carriage, ^"position:z", CARRIAGE.z, 0.9)
	tween.parallel().tween_property(self, ^"_speed", 0.0, 1.2)
	tween.parallel().tween_property(_whine, ^"pitch_scale", 0.3, 1.2)
	tween.tween_callback(func() -> void:
		_whine.stop()
		set_process(false)
		_is_busy = false
		sound("moon_lab_slide", CARRIAGE, -8.0)
		_describe()
		Captions.say(self, "The slide is in the box by the microscope."))


func _process(delta: float) -> void:
	_blade.rotation.x += _speed * delta
