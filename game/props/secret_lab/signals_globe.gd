extends Prop
## The whole sky on a ball. It spins under a hand and has a lamp in it.

const HUB := Vector3(0, 0.92, 0)
const TILT := deg_to_rad(49.0) # The pole stands 41 degrees up, as it does over the roof.

var lit := false
var _ball: Node3D
var _speed := 0.0
var _skin: MeshInstance3D
var _dark: StandardMaterial3D
var _bright: StandardMaterial3D
var _chain: Node3D


func _ready() -> void:
	remember()
	_dark = LabSignalsKit.picture("globe", 0.06)
	_bright = _dark.duplicate() as StandardMaterial3D
	_bright.emission = Color("ffd9a0")
	_bright.emission_energy_multiplier = 1.1
	var tilt := pivot(HUB)
	tilt.rotation.x = TILT
	_ball = pivot(Vector3.ZERO, tilt)
	var sphere := SphereMesh.new()
	sphere.radius = 0.26
	sphere.height = 0.52
	sphere.radial_segments = 48
	sphere.rings = 24
	sphere.material = _dark
	_skin = part(sphere, Vector3.ZERO, _ball)
	for y: float in [-0.27, 0.27]:
		cylinder(0.02, 0.03, Vector3(0, y, 0), "brass", _ball)
	var ring: Array[Vector3] = []
	for i: int in 49:
		ring.append(Vector3(0, cos(TAU * i / 48.0), sin(TAU * i / 48.0)) * 0.285)
	tube(ring, 0.007, "brass", tilt)
	_chain = pivot(Vector3(0.335, 0.62, 0.1))
	tube([Vector3.ZERO, Vector3(0, -0.12, 0)], 0.0016, "brass", _chain)
	ball(0.008, Vector3(0, -0.125, 0), "brass", _chain)
	var spin := handle("Spin the globe", Vector3(0.52, 0.5, 0.52), HUB, func(_player: Player) -> void:
		_speed = minf(_speed + 3.2, 8.0)
		sound("lab_signals_globe", HUB, -8.0)
		set_process(true))
	spin.name = "Spin"
	var pull := handle("Pull the chain", Vector3(0.09, 0.16, 0.09), Vector3(0.335, 0.53, 0.1), func(_player: Player) -> void:
		sound("lab_signals_switch", _chain.position, -10.0, 1.4)
		lit = not lit
		_show()
		var tug := create_tween()
		tug.tween_property(_chain, "position:y", 0.6, 0.08)
		tug.tween_property(_chain, "position:y", 0.62, 0.15))
	pull.name = "Chain"
	set_process(false)
	_show()


func _show() -> void:
	_skin.set_surface_override_material(0, _bright if lit else _dark)


func _process(delta: float) -> void:
	_ball.rotation.y += _speed * delta
	_speed = move_toward(_speed * exp(-0.35 * delta), 0.0, delta * 0.15)
	if _speed == 0.0:
		set_process(false)


func capture() -> Variant:
	return {"lit": lit, "turn": _ball.rotation.y}


func restore(state: Variant) -> void:
	lit = bool(state.get("lit", false))
	_ball.rotation.y = float(state.get("turn", 0.0))
	_show()
