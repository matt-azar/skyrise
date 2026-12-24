extends GymRingProp
## Hula hoops on two pegs. One comes down to spin, and stays up as long as the
## hips keep swinging: A and D, in turn, with the hoop.
##
## The origin is on the floor at the wall, and the room is at +Z.

const EYE := 1.67
const COLORS: Array[String] = ["#e4572e r0.4", "#f2b632 r0.4", "#7fb9e0 r0.4"]
const SIZE := 0.44

@export var stand := Vector3(0, 0, 1.3)

var turns := 0
var best := 0

var _energy := 0.0
var _phase := 0.0
var _last := -1
var _hips := 0.0
var _hoop: MeshInstance3D
var _hung: Array[MeshInstance3D] = []
var _station: PropStation


func _ready() -> void:
	remember()
	for i: int in COLORS.size():
		var hoop := part(_ring(COLORS[i]), Vector3(-0.05 + i * 0.05, 1.62 - SIZE, 0.05 + i * 0.03))
		hoop.rotation = Vector3(0, 0, 0.0)
		_hung.append(hoop)
	_hoop = part(_ring(COLORS[2]), stand + Vector3(0, 1.0, 0))
	_hoop.visible = false
	_station = station("Spin a hoop", "[A] [D]  Swing your hips, in turn, with the hoop      [Esc]  Hang it up", Vector3(1.0, 1.0, 0.16), Vector3(0, 1.62 - SIZE, 0.08),
			stand + Vector3(0, EYE, 0), stand + Vector3(0, 1.0, 1.4))
	_station.began.connect(func() -> void:
		_hung[2].visible = false
		_hoop.visible = true
		turns = 0
		_energy = 1.0
		_phase = 0.0
		_last = -1
		set_process(true))
	_station.finished.connect(func() -> void:
		_hung[2].visible = true
		_hoop.visible = false
		best = maxi(best, turns)
		set_process(false)
		fact("gym_ring_hoop"))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"left"):
			sway(0)
		elif event.is_action_pressed(&"right"):
			sway(1)
		elif event.is_action_pressed(&"fire") and _energy <= 0.0:
			_energy = 1.0
			turns = 0)
	set_process(false)


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = int(state)


## The hips go left (0) or right (1). It helps if the hoop is on that side.
func sway(side: int) -> void:
	if side == _last or _energy <= 0.0:
		return
	_last = side
	_hips = -0.09 if side == 0 else 0.09
	var hoop_side := -cos(_phase) if side == 0 else cos(_phase)
	_energy = clampf(_energy + 0.2 + 0.3 * hoop_side, 0.05, 1.6)


func _process(delta: float) -> void:
	if _energy > 0.0:
		var before := floori(_phase / TAU)
		_phase += delta * (4.4 + 2.4 * _energy)
		_energy -= delta * 0.36
		if floori(_phase / TAU) > before:
			turns += 1
			sound(S + "hoop", stand + Vector3(0, 1, 0), -12.0, 0.85 + _energy * 0.2)
			if turns % 20 == 0:
				tell("%d turns." % turns, 1.2)
		if _energy <= 0.0:
			_energy = 0.0
			sound(S + "trip", stand, -5.0, 1.5)
			tell("%d turns.%s  [Space] to pick it up." % [turns, " Your best so far." if turns > best else ""], 3.0)
			best = maxi(best, turns)
	var high := lerpf(0.02, 0.98, clampf(_energy * 1.6, 0.0, 1.0))
	var out := SIZE - 0.19 if _energy > 0.0 else 0.0
	var goal := stand + Vector3(cos(_phase) * out, high, sin(_phase) * out)
	_hoop.position = goal if _energy > 0.0 else _hoop.position.move_toward(goal, delta * 3.0)
	_hoop.basis = Basis(Vector3(-sin(_phase), 0, cos(_phase)), 0.16 if _energy > 0.0 else 0.0) * Basis(Vector3.RIGHT, PI / 2.0)
	_hips = lerpf(_hips, 0.0, 1.0 - exp(-4.0 * delta))
	_station.aim(global_transform * Transform3D(Basis.looking_at(Vector3(0, -0.62, 1.0).normalized()) * Basis(Vector3.BACK, _hips * 0.25), stand + Vector3(-_hips, EYE, 0)))


func _ring(color: String) -> ArrayMesh:
	var path := PackedVector3Array()
	for k: int in 49:
		path.append(Vector3(cos(TAU * k / 48.0), sin(TAU * k / 48.0), 0) * SIZE)
	return Shapes.tube(path, 0.011, Blocks.material(color), 8)
