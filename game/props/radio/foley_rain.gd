extends RadioFoley
## A wide drum with lead shot on its skin. Tipped fast it is rain, and slowly
## it is the sea.

const SHOT := 110
const EDGE := 0.315
const HEIGHT := 0.98

var _drum: Node3D
var _beads: MultiMesh
var _at := PackedVector2Array()
var _speed := PackedVector2Array()
var _handle: Interactable
var _slow := false
var _left := 0.0
var _length := 1.0
var _sweep := 0.0


func effects() -> PackedStringArray:
	return ["rain:pour", "rain:surf"]


func _ready() -> void:
	_drum = pivot(Vector3(0, HEIGHT, 0))
	var hoop: Array[Vector2] = [Vector2(0.33, -0.06), Vector2(0.36, -0.06), Vector2(0.362, 0.045), Vector2(0.345, 0.055), Vector2(0.33, 0.045), Vector2(0.33, -0.06)]
	lathe(hoop, Vector3.ZERO, "radio_walnut", _drum)
	cylinder(0.332, 0.004, Vector3(0, -0.004, 0), "#e4d3ac r0.75", _drum)
	for height: float in [-0.045, 0.03]:
		var band: Array[Vector2] = [Vector2(0.361, 0), Vector2(0.367, 0), Vector2(0.367, 0.01), Vector2(0.361, 0.01)]
		lathe(band, Vector3(0, height, 0), "#b08a42 r0.3 m0.9", _drum)
	for i: int in 10:
		var turn := TAU * (i + 0.5) / 10.0
		rounded(Vector3(0.012, 0.075, 0.016), 0.004, Vector3(sin(turn) * 0.371, -0.008, cos(turn) * 0.371), "#b08a42 r0.3 m0.9", _drum).rotation.y = turn
	for end: float in [-1.0, 1.0]: # It rocks on these.
		cylinder(0.014, 0.1, Vector3(0, -0.01, end * 0.4), "steel", _drum).rotation.x = PI / 2.0
	fuse(_drum)
	_beads = MultiMesh.new()
	_beads.transform_format = MultiMesh.TRANSFORM_3D
	_beads.mesh = Shapes.sphere(Vector3.ONE * 0.011, Blocks.material("#35322d r0.4"), 8)
	_beads.instance_count = SHOT
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _beads
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_drum.add_child(shown)
	var dice := RandomNumberGenerator.new()
	dice.seed = 52
	for i: int in SHOT:
		_at.append(Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * EDGE * 0.8 + Vector2(0.05, 0))
		_speed.append(Vector2.ZERO)
	_place_beads()
	_handle = handle("", Vector3(0.85, 0.34, 0.85), Vector3(0, HEIGHT, 0), func(_player: Player) -> void:
		try_out("rain:surf" if _slow else "rain:pour")
		_slow = not _slow
		_describe())
	add_card(Vector3(0, 0.66, 0.475))
	_describe()
	set_process(false)


func perform(effect: String) -> void:
	super(effect)
	var sea := effect == "rain:surf"
	_length = 5.2 if sea else 4.4
	_left = _length
	_sweep = 2.6 if sea else 7.0
	sound("radio_surf" if sea else "radio_rain_drum", Vector3(0, HEIGHT, 0), 0.0, randf_range(0.96, 1.04))
	set_process(true)


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	var fade := clampf(_left / 0.8, 0.0, 1.0)
	var size := 0.34 if _sweep < 4.0 else 0.2
	_drum.rotation.z = sin((_length - _left) * _sweep) * size * fade
	_drum.rotation.x = cos((_length - _left) * _sweep * 0.7) * size * 0.4 * fade
	var pull := Vector2(-sin(_drum.rotation.z), sin(_drum.rotation.x)) * 9.0
	var step := minf(delta, 0.05)
	for i: int in SHOT:
		var speed := (_speed[i] + pull * step) * exp(-1.6 * step)
		speed += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 0.35 * fade * step * 8.0
		var at := _at[i] + speed * step
		if at.length() > EDGE:
			at = at.limit_length(EDGE)
			speed = speed.slide(at.normalized()) - at.normalized() * 0.1
		_at[i] = at
		_speed[i] = speed
	_place_beads()
	if _left <= 0.0:
		_speed.fill(Vector2.ZERO)
		set_process(false)


func _place_beads() -> void:
	for i: int in SHOT:
		_beads.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(_at[i].x, 0.004, _at[i].y)))


func _describe() -> void:
	_handle.prompt = "Tip the drum slowly" if _slow else "Tip the rain drum"
