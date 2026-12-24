extends Prop
## A pendulum that shows the Earth turning. It swings in one line while the
## floor turns under it, and knocks down a ring of pegs. It keeps true time,
## so pegs go on falling while the player is away.

const LENGTH := 3.05
const HANG := Vector3(0, 3.72, 0)
const SWING := 0.66 # How far out the bob goes, in meters.
const RING := 0.64
const PEGS := 72 # On each half of the ring. Each swing reaches both sides.
const RATE := 9.79 # Degrees an hour at New York's latitude.

## When the pegs were last stood up, in seconds since 1970.
var stood := 0.0

var _bob: Node3D
var _pegs: MultiMesh
var _down := -1
var _clock := 0.0


func _ready() -> void:
	remember()
	stood = Time.get_unix_time_from_system() - 3600.0 * 5.05
	_bob = pivot(HANG)
	cylinder(0.003, LENGTH, Vector3(0, -LENGTH / 2.0, 0), "steel", _bob)
	lathe([Vector2(0.0, 0.0), Vector2(0.006, 0.05), Vector2(0.03, 0.06), Vector2(0.085, 0.1), Vector2(0.105, 0.16), Vector2(0.085, 0.22),
			Vector2(0.03, 0.26), Vector2(0.012, 0.29), Vector2(0.0, 0.29)], Vector3(0, -LENGTH - 0.27, 0), "museum_brass", _bob)
	var peg := CylinderMesh.new()
	peg.top_radius = 0.004
	peg.bottom_radius = 0.006
	peg.height = 0.09
	peg.radial_segments = 8
	peg.rings = 0
	peg.material = Blocks.material("museum_brass")
	_pegs = MultiMesh.new()
	_pegs.transform_format = MultiMesh.TRANSFORM_3D
	_pegs.mesh = peg
	_pegs.instance_count = PEGS * 2
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = _pegs
	holder.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(holder)
	handle("Stand the pegs up", Vector3(1.7, 0.5, 1.7), Vector3(0, 0.5, 0), func(_player: Player) -> void:
		stood = Time.get_unix_time_from_system()
		sound("museum_peg", Vector3(0, 0.4, 0), -4.0, 0.8)
		_set_pegs(fallen()))
	_set_pegs(fallen())


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, TAU / sqrt(9.81 / LENGTH))
	var line := deg_to_rad(turned())
	var out := asin(SWING / LENGTH) * sin(_clock * sqrt(9.81 / LENGTH))
	_bob.basis = Basis(Vector3(-sin(line), 0, cos(line)), out)
	var now := fallen()
	if now != _down:
		_set_pegs(now)
		sound("museum_peg", Vector3(cos(line) * RING, 0.4, sin(line) * RING), -2.0, randf_range(0.95, 1.05))


## Degrees the floor has turned under the swing since the pegs were stood up.
func turned() -> float:
	return clampf((Time.get_unix_time_from_system() - stood) / 3600.0 * RATE, 0.0, 180.0)


## How many pegs are down on each side.
func fallen() -> int:
	return clampi(floori(turned() / (180.0 / PEGS)), 0, PEGS)


func capture() -> Dictionary:
	return {"stood": stood}


func restore(state: Dictionary) -> void:
	stood = state.get("stood", stood)
	_set_pegs(fallen())


func _set_pegs(count: int) -> void:
	_down = count
	for i: int in PEGS * 2:
		var angle := PI * (i % PEGS + 0.5) / PEGS + (PI if i >= PEGS else 0.0)
		var out := Vector3(cos(angle), 0, sin(angle))
		var at := Transform3D(Basis.IDENTITY, out * RING + Vector3.UP * 0.395)
		if i % PEGS < count:
			var spin := Basis(Vector3.UP, sin(i * 7.3) * 0.7)
			var lying := spin * Basis(Vector3(out.z, 0, -out.x), PI / 2.0)
			at = Transform3D(lying, out * (RING + 0.06 + 0.012 * sin(i * 3.1)) + Vector3.UP * 0.357)
		_pegs.set_instance_transform(i, at)
