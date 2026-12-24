extends Prop
## A slow fan with blades like palm leaves, and a chain to pull. The origin is
## on the ceiling.

const SPEED := 2.4 # Radians a second.
const BLADES := 5

## From the ceiling to the blades.
@export var drop := 0.6
## From the blades down to the end of the chain. It should end at about 1.9 m.
@export var chain := 1.0
@export var running := true

var _hub: Node3D
var _chain: Node3D
var _handle: Interactable
var _air: AudioStreamPlayer3D
var _speed := 0.0


func _ready() -> void:
	remember()
	var still := pivot(Vector3.ZERO)
	lathe([Vector2(0, -0.07), Vector2(0.03, -0.07), Vector2(0.045, -0.04), Vector2(0.085, -0.015), Vector2(0.09, 0), Vector2(0, 0)], Vector3.ZERO, GreenhouseParts.IRON, still)
	tube([Vector3(0, -0.05, 0), Vector3(0, -drop + 0.12, 0)], 0.013, GreenhouseParts.BRASS, still)
	lathe([Vector2(0, -0.1), Vector2(0.03, -0.1), Vector2(0.05, -0.08), Vector2(0.1, -0.055), Vector2(0.105, -0.045), Vector2(0.105, 0.03),
			Vector2(0.09, 0.05), Vector2(0.09, 0.075), Vector2(0.06, 0.1), Vector2(0.025, 0.12), Vector2(0.02, 0.15), Vector2(0, 0.15)], Vector3(0, -drop, 0), GreenhouseParts.IRON, still)
	for high: float in [-0.043, 0.03]:
		var band := tube(GreenhouseParts.circle(0.106, 28), 0.004, GreenhouseParts.BRASS, still)
		band.position.y = -drop + high
		band.rotation.x = PI / 2.0
	GreenhouseParts.join(still, "fan body %.2f" % drop).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_hub = pivot(Vector3(0, -drop - 0.012, 0))
	_make_blades()
	_make_chain()
	_air = loop("loop_greenhouse_fan", Vector3(0, -drop, 0), -17.0, 9.0)
	_speed = SPEED if running else 0.0
	_describe()


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	running = bool(state)
	_speed = SPEED if running else 0.0
	_describe()


func _describe() -> void:
	_handle.prompt = "Stop the fan" if running else "Start the fan"
	if running:
		_air.play()
	set_process(true)


func _process(delta: float) -> void:
	_speed = move_toward(_speed, SPEED if running else 0.0, delta * (1.1 if running else 0.5))
	_hub.rotation.y = fmod(_hub.rotation.y - _speed * delta, TAU)
	_air.pitch_scale = maxf(0.45 + 0.55 * _speed / SPEED, 0.1)
	_air.volume_db = -17.0 + linear_to_db(maxf(_speed / SPEED, 0.01))
	if not running and _speed <= 0.0:
		_air.stop()
		set_process(false)


func _make_blades() -> void:
	# A palm leaf outline, woven inside a wooden edge.
	var outline := PackedVector2Array()
	var widths: Array[float] = [0.035, 0.07, 0.105, 0.125, 0.128, 0.11, 0.07]
	for i: int in widths.size():
		outline.append(Vector2(0.17 + 0.082 * i, -widths[i]))
	outline.append(Vector2(0.7, 0))
	for i: int in range(widths.size() - 1, -1, -1):
		outline.append(Vector2(0.17 + 0.082 * i, widths[i]))
	for i: int in BLADES:
		var arm := pivot(Vector3.ZERO, _hub)
		arm.rotation.y = TAU * i / BLADES
		tube([Vector3(0.08, 0, 0), Vector3(0.13, -0.006, 0), Vector3(0.22, 0, 0)], 0.009, GreenhouseParts.BRASS, arm)
		var blade := pivot(Vector3.ZERO, arm)
		blade.rotation = Vector3(-PI / 2.0 + 0.2, 0, 0)
		part(Shapes.prism(outline, 0.007, Blocks.material("#8a6a3e r0.75")), Vector3.ZERO, blade)
		var edge: Array[Vector3] = []
		for point: Vector2 in outline:
			edge.append(Vector3(point.x, point.y, 0))
		edge.append(edge[0])
		tube(edge, 0.006, GreenhouseParts.DARK_WOOD, blade)
		tube([Vector3(0.17, 0, 0), Vector3(0.7, 0, 0)], 0.006, GreenhouseParts.DARK_WOOD, blade)
		for j: int in 6:
			var x := 0.22 + 0.075 * j
			for side: float in [-1.0, 1.0]:
				tube([Vector3(x, 0, 0), Vector3(minf(x + 0.07, 0.66), side * widths[mini(j + 1, 6)] * 0.9, 0)], 0.003, GreenhouseParts.DARK_WOOD, blade)
	GreenhouseParts.join(_hub, "fan blades").gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


func _make_chain() -> void:
	_chain = pivot(Vector3(0.045, -drop - 0.07, 0.045))
	var links := pivot(Vector3.ZERO, _chain)
	var beads := maxi(floori(chain / 0.03), 2)
	var bead := Shapes.sphere(Vector3.ONE * 0.011, Blocks.material(GreenhouseParts.BRASS), 6)
	for i: int in beads:
		part(bead, Vector3(0, -0.03 * i, 0), links)
	tube([Vector3.ZERO, Vector3(0, -0.03 * beads, 0)], 0.0018, GreenhouseParts.BRASS, links)
	lathe([Vector2(0, -0.062), Vector2(0.008, -0.058), Vector2(0.014, -0.04), Vector2(0.012, -0.018), Vector2(0.005, 0), Vector2(0, 0.002)], Vector3(0, -0.03 * beads, 0), GreenhouseParts.LABEL, links)
	GreenhouseParts.join(links, "fan chain %d" % beads).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_handle = handle("", Vector3(0.16, 0.34, 0.16), Vector3(0, -0.03 * beads + 0.05, 0), func(_player: Player) -> void:
		running = not running
		sound("greenhouse_chain", _handle.position + _chain.position, -8.0)
		var tug := create_tween().set_trans(Tween.TRANS_SINE)
		tug.tween_property(_chain, ^"position:y", _chain.position.y - 0.035, 0.12)
		tug.tween_property(_chain, ^"position:y", -drop - 0.07, 0.25)
		_describe(), _chain)
