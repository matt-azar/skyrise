extends Prop
## HALFLIGHT 108.3, as a sun going down behind its own radio waves. The waves
## move outward with whatever the station is playing.

const SUN := Vector3(0, 1.66, 0.09)
const RINGS := 6
const TINTS: Array[String] = ["ffb648", "f8963a", "ea7a30", "d4602a", "b04a26", "84382a"]
const STEP := 0.07
const IDLE := 0.42

var _rings: Array[StandardMaterial3D] = []
var _sun: StandardMaterial3D
var _letters: StandardMaterial3D
var _number: Label3D
var _levels: PackedFloat32Array = []
var _since := 0.0
var _lit := true


func _ready() -> void:
	_levels.resize(RINGS + 1)
	_sun = _glow("ffc868", 1.0)
	part(Shapes.prism(_arc(0.0, 0.5), 0.05, _sun), SUN)
	for i: int in RINGS:
		var inner := 0.57 + i * 0.165
		_rings.append(_glow(TINTS[i], IDLE))
		part(Shapes.prism(_arc(inner, inner + 0.1), 0.05 - i * 0.004, _rings[i]), SUN)
	_number = words("108.3", 0.34, SUN + Vector3(0, 0.24, 0.03), Color("5a2210"), "round")
	_letters = _glow("ffdca8", 0.95)
	_letters.albedo_color = Color("e8dcc0")
	var mesh := TextMesh.new()
	mesh.text = "HALFLIGHT"
	mesh.font = Lettering.font("neon")
	mesh.font_size = 64
	mesh.pixel_size = 0.0112
	mesh.depth = 0.05
	mesh.material = _letters
	part(mesh, Vector3(0, 1.25, 0.15))
	words("JUST  PAST  THE  END  OF  THE  DIAL", 0.085, Vector3(0, 0.755, 0.108), Color("e8c890"), "sign_light")
	FloorManager.when_complete(_connect)


func _connect() -> void:
	var air := RadioAir.on(self)
	if air != null:
		air.carrier_changed.connect(_switch)
		_switch(air.carrier)


func _switch(now: bool) -> void:
	_lit = now
	set_process(now)
	_sun.emission_energy_multiplier = 1.0 if now else 0.0
	_letters.emission_energy_multiplier = 0.95 if now else 0.0
	if not now:
		for ring: StandardMaterial3D in _rings:
			ring.emission_energy_multiplier = 0.0


func _process(delta: float) -> void:
	_since += delta
	if _since < STEP:
		return
	_since = 0.0
	var air := RadioAir.on(self)
	var now := air.program_level() if air != null else 0.0
	for i: int in range(RINGS, 0, -1):
		_levels[i] = _levels[i - 1]
	_levels[0] = lerpf(_levels[0], now, 0.6)
	for i: int in RINGS:
		_rings[i].emission_energy_multiplier = IDLE + _levels[i + 1] * (1.5 - i * 0.12)


func _glow(tint: String, energy: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = Color(tint).darkened(0.25)
	made.roughness = 0.45
	made.emission_enabled = true
	made.emission = Color(tint)
	made.emission_energy_multiplier = energy
	return made


## The upper half of a ring, or of a disc if `inner` is 0.
func _arc(inner: float, outer: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i: int in 37:
		outline.append(Vector2.from_angle(PI * i / 36.0) * outer)
	if inner > 0.0:
		for i: int in range(36, -1, -1):
			outline.append(Vector2.from_angle(PI * i / 36.0) * inner)
	return outline
