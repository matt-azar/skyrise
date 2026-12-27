class_name LabHangarRacks
extends Prop
## The cabinets behind the consoles. Their relays follow the desks, and the middle
## one opens on the rectifier tubes.

var is_open := false

var _needles: Array[Node3D] = []
var _relays: Array[MeshInstance3D] = []
var _door: Node3D
var _handle: Interactable
var _tubes: MeshInstance3D
var _console: LabHangarConsole
var _wait := 0.0
var _lit := 0


func _ready() -> void:
	remember()
	LabHangarKit.faces(self, [["rack_0", Vector2(0.52, 0.2), Vector3(-0.7, 1.62, 0.291)], ["rack_1", Vector2(0.52, 0.2), Vector3(0.7, 1.62, 0.291)], ["rack_1", Vector2(0.52, 0.2), Vector3(0.7, 1.36, 0.291)]])
	var face := pivot(Vector3(-0.7, 1.62, 0.29))
	for x: float in [-0.16, 0.0, 0.16]:
		_needles.append(LabHangarKit.needle(face, Vector2(x, 0), 0.068))
	for i: int in 20:
		_relays.append(LabHangarKit.bead(self, self, Vector3(0.7 - 0.21 + i % 5 * 0.105, 1.66 - i / 5 % 2 * 0.08 - i / 10 * 0.26, 0.293), 0.009))
	_tubes = LabHangarKit.model(self, "rectifier_tubes")[0]
	_door = pivot(Vector3(-0.31, 1.02, 0.285))
	LabHangarKit.model(_door, "rack_door")
	_handle = handle("", Vector3(0.62, 1.7, 0.07), Vector3(0.31, 0, 0), func(_player: Player) -> void:
		_swing(not is_open)
		sound("cupboard_open" if is_open else "cupboard_close", Vector3(0, 1, 0.3), -8.0), _door)
	_swing(false, true)
	FloorManager.when_complete(func() -> void: _console = LabHangarConsole.on(self))


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "%s the rectifier" % ("Close" if now else "Open")
	var turn := deg_to_rad(-112.0) if now else 0.0
	if instant:
		_door.rotation.y = turn
	else:
		create_tween().tween_property(_door, "rotation:y", turn, 0.5).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_wait -= delta
	if _console == null or _wait > 0.0 or not LabHangarKit.is_near(self, 9.0):
		return
	_wait = 0.12
	var on := 1.0 if _console.breaker else 0.0
	LabHangarKit.point(_needles[0], on * (0.15 + _console.exciter * 0.4 + _console.power * 0.3))
	LabHangarKit.point(_needles[1], on * 0.62)
	LabHangarKit.point(_needles[2], 0.3 + on * 0.2 + _console.power * 0.15)
	_tubes.material_override = Blocks.material("#ff9a4a g1.6") if _console.is_powered() else null
	var wanted := 0
	if _console.breaker:
		wanted = 3 + _console.coils.count(true) + (3 if _console.is_tuned else 0) + int(_console.power * 6.0)
	if wanted != _lit: # One at a time, each with its click.
		_lit += signi(wanted - _lit)
		sound("plant_relay", Vector3(0.7, 1.5, 0.3), -20.0, randf_range(0.9, 1.2))
		for i: int in 20:
			LabHangarKit.light(_relays[i], (i * 7) % 20 < _lit)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
