extends Prop
## A drill press with a steel plate to spoil, and a vise.

const HOLES := 18
const HEAD := Vector3(-0.42, 1.46, 0.08)
const PLATE := Vector3(-0.42, 1.053, 0.08)
const VISE := Vector3(0.45, 0.92, 0.2)

var holes := 0
var plates := 0
var is_tight := true
var is_running := false

var _spindle: Node3D
var _lever: Node3D
var _plate: Node3D
var _jaw: Node3D
var _screw: Node3D
var _vise: Interactable


func _ready() -> void:
	remember()
	_spindle = pivot(HEAD)
	cylinder(0.022, 0.16, Vector3(0, -0.04, 0), "chrome", _spindle)
	lathe([Vector2(0.012, -0.17), Vector2(0.026, -0.15), Vector2(0.03, -0.12), Vector2(0.024, -0.1), Vector2(0, -0.1)], Vector3.ZERO, "#3a3f3d r0.35 m0.7", _spindle)
	cylinder(0.005, 0.12, Vector3(0, -0.225, 0), "#8b8d88 r0.25 m0.9", _spindle)
	box(Vector3(0.013, 0.004, 0.003), Vector3(0, -0.2, 0), "#5a5d59 r0.4 m0.8", _spindle)
	_lever = pivot(HEAD + Vector3(0.115, 0.03, 0.02))
	for i: int in 3:
		var spoke := pivot(Vector3.ZERO, _lever)
		spoke.rotation.x = TAU * i / 3.0
		tube([Vector3(0.012, 0, 0), Vector3(0.03, 0.17, 0)], 0.006, "chrome", spoke)
		ball(0.017, Vector3(0.031, 0.18, 0), "#1a1c1b r0.3", spoke)
	_plate = pivot(PLATE)
	box(Vector3(0.24, 0.008, 0.16), Vector3(0, 0.004, 0), "#9aa09c r0.35 m0.7", _plate)
	handle("Drill a hole", Vector3(0.4, 0.75, 0.42), Vector3(-0.38, 1.35, 0.06), func(_player: Player) -> void: drill())
	_jaw = pivot(VISE)
	rounded(Vector3(0.17, 0.09, 0.045), 0.008, Vector3(0, 0.115, 0.06), "#3f6b5c r0.45", _jaw)
	box(Vector3(0.16, 0.05, 0.006), Vector3(0, 0.13, 0.034), "#9aa09c r0.4 m0.7", _jaw)
	_screw = pivot(Vector3(0, 0.095, 0.0), _jaw)
	cylinder(0.011, 0.16, Vector3(0, 0, 0.13), "chrome", _screw).rotation.x = PI / 2.0
	cylinder(0.006, 0.2, Vector3(0, 0, 0.2), "chrome", _screw)
	for end: float in [-1.0, 1.0]:
		ball(0.011, Vector3(0, end * 0.1, 0.2), "chrome", _screw)
	_vise = handle("", Vector3(0.26, 0.3, 0.42), VISE + Vector3(0, 0.12, 0.05), func(_player: Player) -> void:
		is_tight = not is_tight
		sound("security_workshop_latch", VISE, -8.0, 0.6)
		_show(0.6))
	_show()


func drill() -> void:
	if is_running:
		return
	is_running = true
	if holes == HOLES: # Under a fresh plate.
		holes = 0
		plates += 1
		_show()
	sound("security_workshop_drill", HEAD, -5.0)
	var spin := create_tween()
	spin.tween_property(_spindle, "rotation:y", TAU * 26.0, 1.7).from(0.0)
	var press := create_tween()
	press.tween_property(_spindle, "position:y", HEAD.y - 0.118, 0.45)
	press.parallel().tween_property(_lever, "rotation:x", 1.5, 0.45)
	press.tween_property(_spindle, "position:y", HEAD.y - 0.13, 0.7)
	press.tween_callback(func() -> void:
		holes += 1
		_show())
	press.tween_property(_spindle, "position:y", HEAD.y, 0.45)
	press.parallel().tween_property(_lever, "rotation:x", 0.0, 0.45)
	await spin.finished
	is_running = false
	if holes == HOLES:
		Captions.say(self, "Eighteen holes. The plate is now mostly a memory.")
	elif holes == 1 and plates == 0:
		Captions.say(self, "A hole. There was nothing there before, and now there is more of it.")


func _show(seconds := 0.0) -> void:
	for old: Node in _plate.get_children().slice(1):
		_plate.remove_child(old)
		old.queue_free()
	for i: int in holes: # The plate moves along so that the next one lands under the bit.
		var hole := cylinder(0.007, 0.001, _spot(i) + Vector3(0, 0.0086, 0), "#0c0f0e r0.9", _plate)
		hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var next := _spot(mini(holes, HOLES - 1))
	_plate.position = PLATE - Vector3(next.x, 0, next.z)
	_vise.prompt = "Open the vise" if is_tight else "Tighten the vise"
	var out := 0.0 if is_tight else 0.075
	if seconds <= 0.0:
		_jaw.position.z = VISE.z + out
		return
	var move := create_tween().set_parallel()
	move.tween_property(_jaw, "position:z", VISE.z + out, seconds)
	move.tween_property(_screw, "rotation:z", _screw.rotation.z + (-TAU if is_tight else TAU), seconds)


func _spot(which: int) -> Vector3:
	return Vector3((which % 6 - 2.5) * 0.034, 0, (which / 6 - 1) * 0.042)


func capture() -> Dictionary:
	return {"holes": holes, "plates": plates, "tight": is_tight}


func restore(state: Dictionary) -> void:
	holes = clampi(int(state.get("holes", 0)), 0, HOLES)
	plates = int(state.get("plates", 0))
	is_tight = bool(state.get("tight", true))
	_show()
