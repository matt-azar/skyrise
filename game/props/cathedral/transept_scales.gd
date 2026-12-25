class_name CathedralTranseptScales
extends Prop
## The guild's scales. The brass weight is twelve honest loaves, and it takes thirteen.

const TOP := 0.86
const BEAM := 0.52 ## How far the beam is above the table.
const ARM := 0.3
const DOZEN := 13

var loaves := 5

var _beam: Node3D
var _pans: Array[Node3D] = []
var _bread: MultiMesh
var _basket: MultiMesh
var _tilt := 0.0
var _speed := 0.0


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.09, 0.02), Vector2(0.02, 0.05), Vector2(0.013, 0.1), Vector2(0.013, BEAM - 0.04), Vector2(0.024, BEAM - 0.02), Vector2(0.012, BEAM + 0.05), Vector2(0, BEAM + 0.07)], Vector3(0, TOP, 0), CathedralTransept.BRASS)
	_beam = pivot(Vector3(0, TOP + BEAM, 0.02))
	part(Shapes.prism(PackedVector2Array([Vector2(-ARM, -0.006), Vector2(0, -0.018), Vector2(ARM, -0.006), Vector2(ARM, 0.006), Vector2(0, 0.024), Vector2(-ARM, 0.006)]), 0.012, Blocks.material(CathedralTransept.BRASS)), Vector3.ZERO, _beam)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.006, 0), Vector2(0.006, 0), Vector2(0, 0.12)]), 0.004, Blocks.material(CathedralTransept.IRON)), Vector3(0, 0.01, 0.01), _beam)
	for side: float in [-1.0, 1.0]:
		var pan := pivot(Vector3.ZERO)
		_pans.append(pan)
		for i: int in 3:
			tube([Vector3.ZERO, Vector3(cos(TAU * i / 3.0 + 0.5) * 0.12, -0.36, sin(TAU * i / 3.0 + 0.5) * 0.12)], 0.0015, CathedralTransept.BRASS, pan)
		lathe([Vector2(0, -0.385), Vector2(0.07, -0.382), Vector2(0.125, -0.36), Vector2(0.127, -0.355), Vector2(0.07, -0.374), Vector2(0, -0.377)], Vector3.ZERO, CathedralTransept.BRASS, pan)
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.06, 0.07), Vector2(0.05, 0.085), Vector2(0.018, 0.09), Vector2(0.016, 0.105), Vector2(0.026, 0.12), Vector2(0.018, 0.135), Vector2(0, 0.138)], Vector3(0, -0.376, 0), CathedralTransept.BRASS, _pans[0])
	var small := CathedralTranseptDole.loaf()
	_bread = CathedralTransept.many(small, DOZEN, _pans[1])
	_basket = CathedralTransept.many(small, DOZEN, self)
	handle("Put a loaf in the pan", Vector3(0.3, 0.2, 0.3), Vector3(0.62, TOP + 0.1, 0.08), func(_player: Player) -> void: weigh(1))
	handle("Take a loaf off", Vector3(0.26, 0.2, 0.26), Vector3(ARM, TOP + 0.2, 0.02), func(_player: Player) -> void: weigh(-1))
	_tilt = _goal()
	_show()
	set_process(false)


func weigh(by: int) -> void:
	var now := clampi(loaves + by, 0, DOZEN)
	if now == loaves:
		return
	loaves = now
	sound("cathedral_transept_dough", Vector3(ARM, TOP + 0.2, 0), -10.0, 1.4)
	set_process(true)
	_show()
	if loaves == DOZEN - 1 and by > 0:
		Captions.say(self, "Twelve loaves are not enough.", 4.0)
	elif loaves == DOZEN:
		sound("cathedral_transept_glass_tap", Vector3(0, TOP + BEAM, 0), -8.0, 0.7)
		Captions.say(self, "Thirteen loaves balance the weight.", 4.0)
		fact("cathedral_dozen")


## The beam's angle: level at thirteen.
func _goal() -> float:
	return 0.24 * clampf((DOZEN - loaves) / 7.0, 0.0, 1.0) + (0.02 if loaves < DOZEN else 0.0)


func _process(delta: float) -> void:
	_speed += ((_goal() - _tilt) * 26.0 - _speed * 2.2) * delta
	_tilt += _speed * delta
	if absf(_speed) < 0.002 and absf(_goal() - _tilt) < 0.001:
		_tilt = _goal()
		_speed = 0.0
		set_process(false)
	_hang()


func _hang() -> void:
	_beam.rotation.z = _tilt
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_pans[i].position = _beam.position + Vector3(cos(_tilt), sin(_tilt), 0) * ARM * side


func _show() -> void:
	for i: int in DOZEN:
		var layer := 0 if i < 6 else 1 if i < 11 else 2
		var k: int = i - [0, 6, 11][layer]
		var count: int = [6, 5, 2][layer]
		var radius: float = [0.066, 0.045, 0.022][layer]
		var heap := Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * 0.52), Vector3(cos(TAU * k / count + layer) * radius, -0.372 + 0.036 * layer, sin(TAU * k / count + layer) * radius))
		_bread.set_instance_transform(i, heap if i < loaves else CathedralTransept.gone())
		var row := i % 5
		var home := Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3.ONE * 0.52), Vector3(0.62 + (cos(TAU * row / 5.0) * 0.075), TOP + 0.03 + 0.034 * (i / 5), 0.08 + sin(TAU * row / 5.0) * 0.075))
		_basket.set_instance_transform(i, home if i < DOZEN - loaves else CathedralTransept.gone())
	_hang()


func capture() -> Dictionary:
	return {"loaves": loaves}


func restore(state: Dictionary) -> void:
	loaves = clampi(int(state.get("loaves", loaves)), 0, DOZEN)
	_tilt = _goal()
	_show()
