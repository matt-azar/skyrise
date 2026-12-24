extends Prop
## A salon chair under a hood that hums. Lower it, sit, and wait.

var lowered := false
var running := false

var _hood: Node3D
var _lift: Interactable
var _dial: Interactable
var _knob: Node3D
var _hum: AudioStreamPlayer3D
var _glow: OmniLight3D
var _coil := StandardMaterial3D.new()
var _left := 0.0


func _ready() -> void:
	remember()
	_hood = pivot(Vector3(0, 1.74, 0.0))
	lathe([Vector2(0.17, 0), Vector2(0.215, 0.0), Vector2(0.235, 0.05), Vector2(0.232, 0.16), Vector2(0.19, 0.27), Vector2(0.1, 0.325), Vector2(0, 0.335)], Vector3.ZERO, "#2f6f73 r0.25", _hood)
	var inside := lathe([Vector2(0.214, 0.001), Vector2(0.205, 0.15), Vector2(0.15, 0.26), Vector2(0, 0.3)], Vector3.ZERO, "#e2d8c2 r0.4", _hood)
	inside.rotation.x = 0.0
	(inside.mesh as ArrayMesh).surface_set_material(0, _lining())
	lathe([Vector2(0.236, 0.05), Vector2(0.239, 0.06), Vector2(0.236, 0.07)], Vector3.ZERO, "chrome", _hood)
	_coil.albedo_color = Color("#3a1a10")
	_coil.emission = Color("#ff7a30")
	_coil.emission_energy_multiplier = 1.6
	var ring := TorusMesh.new()
	ring.inner_radius = 0.1
	ring.outer_radius = 0.116
	ring.material = _coil
	part(ring, Vector3(0, 0.235, 0), _hood)
	tube([Vector3(0, 0.3, 0), Vector3(0, 0.36, -0.06), Vector3(0, 0.33, -0.2), Vector3(0, 0.2, -0.36), Vector3(0, -0.2, -0.38)], 0.018, "chrome", _hood)
	TvWeld.all(_hood)
	_glow = lamp(Vector3(0, -0.05, 0), Color("#ff9a50"), 0.5, 1.1, _hood)
	_hum = loop("loop_tv_makeup_hood", Vector3.ZERO, -13.0, 10.0, _hood)
	_lift = handle("", Vector3(0.5, 0.36, 0.5), Vector3(0, 0.17, 0), func(_player: Player) -> void: _lower(not lowered), _hood)
	_knob = pivot(Vector3(0.0, 0.12, 0.24), _hood)
	var face := cylinder(0.024, 0.02, Vector3.ZERO, "#e2d8c2 r0.3", _knob)
	face.rotation.x = PI / 2.0
	box(Vector3(0.004, 0.02, 0.004), Vector3(0, 0.01, 0.011), "#c9652a r0.4", _knob)
	_dial = handle("", Vector3(0.12, 0.12, 0.08), Vector3(0, 0.12, 0.27), func(_player: Player) -> void: _run(not running), _hood)
	_lower(false, true)
	_run(false)


static func _lining() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#d9cfb8")
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.5
	return paint


func capture() -> Variant:
	return lowered


func restore(state: Variant) -> void:
	_lower(bool(state), true)


func _lower(now: bool, instant := false) -> void:
	lowered = now
	_lift.prompt = "Raise the hood" if now else "Lower the hood"
	var high := 1.34 if now else 1.74
	if instant:
		_hood.position.y = high
		return
	sound("tv_makeup_ratchet", _hood.position, -14.0, 0.7)
	create_tween().tween_property(_hood, "position:y", high, 0.8).set_trans(Tween.TRANS_SINE)


func _run(now: bool) -> void:
	running = now
	_left = 90.0
	_dial.prompt = "Stop the dryer" if now else "Set the dryer"
	_glow.visible = now
	_coil.emission_enabled = now
	if now:
		sound("tv_makeup_ratchet", _hood.position, -12.0, 1.4)
		_hum.play()
	else:
		_hum.stop()


func _process(delta: float) -> void:
	if not running:
		return
	_left -= delta
	_knob.rotation.z = -_left / 90.0 * TAU * 0.8
	if _left <= 0.0:
		_run(false)
		sound("order_bell", _hood.position, -12.0, 1.2)
