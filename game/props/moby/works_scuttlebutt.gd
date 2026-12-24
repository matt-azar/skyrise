class_name MobyWorksScuttlebutt
extends Prop
## The scuttle-butt near the taffrail: a cask with a square hole in its head and a tin
## dipper on a hook. The water is good. Very seldom, there is more in it than water.

const WATER := 0.84
const HOLE := Vector3(0, 1.0, 0.0)
const CHANCE := 5 ## About one visit in this many, once the first two are over.

var visits := 0
var seen := 0
var desk: PropStation

var _dipper: Node3D
var _full: MeshInstance3D
var _water: ShaderMaterial
var _clock := 0.0
var _passing := -1.0
var _due := -1.0
var _busy := false


func _ready() -> void:
	remember()
	_water = ShaderMaterial.new()
	_water.shader = load("res://game/props/moby/works_water.gdshader") as Shader
	var top := part(Shapes.lathe(PackedVector2Array([Vector2(0.29, 0), Vector2(0, 0.0001)]), null, 24), Vector3(0, WATER, 0))
	top.material_override = _water
	_dipper = pivot(_home().origin)
	_dipper.transform = _home()
	var cup := MobyWorksMold.new()
	cup.lathe([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.05, 0.065), Vector2(0.047, 0.065), Vector2(0.039, 0.004), Vector2(0, 0.004)], Vector3.ZERO, "#7d7f80 r0.45 m0.8", Vector3.ZERO, 16)
	cup.tube([Vector3(0.048, 0.055, 0), Vector3(0.1, 0.075, 0), Vector3(0.27, 0.1, 0), Vector3(0.29, 0.09, 0)], 0.006, "#6f7172 r0.5 m0.8", 6)
	part(cup.mesh(), Vector3.ZERO, _dipper)
	_full = part(Shapes.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0, 0.0001)]), Blocks.material("#10201f r0.05"), 14), Vector3(0, 0.055, 0), _dipper)
	_full.hide()
	desk = station("Drink from the scuttle-butt", "[Space]  Dip and drink     [Esc]  Leave", Vector3(0.66, 0.35, 0.66), Vector3(0, 1.02, 0), Vector3(0, 1.52, 0.27), Vector3(0, 0.84, 0.01))
	desk.began.connect(_begin)
	desk.finished.connect(func() -> void: _passing = -1.0)
	desk.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			drink())


func _home() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD), Vector3(0.375, 0.705, 0)) # On its hook, over the side.


func _begin() -> void:
	visits += 1
	_due = randf_range(2.5, 5.0) if visits > 2 and (seen == 0 and visits > 6 or randi() % CHANCE == 0) else -1.0


func drink() -> void:
	if _busy:
		return
	_busy = true
	var over := Transform3D(Basis.IDENTITY, Vector3(0, 1.12, 0.02))
	var sip := create_tween()
	sip.tween_property(_dipper, "transform", over, 0.35).set_trans(Tween.TRANS_SINE)
	sip.tween_property(_dipper, "transform:origin:y", WATER - 0.05, 0.25).set_trans(Tween.TRANS_SINE)
	sip.tween_callback(func() -> void:
		sound("moby_works_dip", HOLE, -4.0)
		_water.set_shader_parameter(&"dipped", _clock)
		_full.show())
	sip.tween_property(_dipper, "transform", over, 0.35).set_trans(Tween.TRANS_SINE)
	sip.tween_property(_dipper, "transform", Transform3D(Basis.from_euler(Vector3(0.35, 0, 0)), Vector3(0.0, 1.36, 0.2)), 0.45).set_trans(Tween.TRANS_SINE)
	sip.tween_callback(sound.bind("moby_works_drink", Vector3(0, 1.45, 0.3), -5.0, 1.0))
	sip.tween_property(_dipper, "transform", Transform3D(Basis.from_euler(Vector3(1.15, 0, 0)), Vector3(0.0, 1.38, 0.24)), 1.3)
	sip.tween_callback(func() -> void:
		_full.hide()
		if visits == 1:
			Captions.say(self, "Croton water, and a little of the cask."))
	sip.tween_property(_dipper, "transform", _home(), 0.5).set_trans(Tween.TRANS_SINE)
	sip.tween_callback(func() -> void: _busy = false)


func _process(delta: float) -> void:
	if not desk.in_use():
		return
	_clock += delta
	_water.set_shader_parameter(&"now", _clock)
	if _due > 0.0:
		_due -= delta
		if _due <= 0.0:
			_passing = 0.0
			seen += 1
	if _passing >= 0.0:
		_passing += delta / 6.5
		if _passing > 1.0:
			_passing = -1.0
	_water.set_shader_parameter(&"passing", _passing)


func capture() -> Dictionary:
	return {"visits": visits, "seen": seen}


func restore(state: Dictionary) -> void:
	visits = int(state.get("visits", visits))
	seen = int(state.get("seen", seen))
