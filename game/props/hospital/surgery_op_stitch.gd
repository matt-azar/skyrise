class_name HospitalSurgeryOpStitch
extends HospitalSurgeryOp
## Closing: four stitches across a seam in the canvas. Press below the seam, pull the
## thread across and let go above it. Straight and even ones are neat, and all of them hold.

const NEEDED := 4
const APART := 0.036
const LONG := 0.022

## Each is [from x, from y, to x, to y].
var stitches: Array[Array] = []

var _seam: MeshInstance3D
var _threads: Array[Node3D] = []
var _live: MeshInstance3D
var _tool: Node3D
var _from := Vector2.ZERO


func build(done: bool) -> void:
	var marks := Node3D.new()
	add_child(marks)
	for i: int in NEEDED:
		for side: float in [-1.0, 1.0]:
			var at := _mark(i, side)
			HospitalSurgery.add(marks, Blocks.cylinder_mesh(Vector3(0.0032, 0.0004, 0.0032), "#2f54b8 r0.9"), Vector3(at.x, at.y, 0.0034), Vector3(PI / 2, 0, 0))
	HospitalSurgery.weld(marks)
	_seam = HospitalSurgery.add(self, null)
	_live = HospitalSurgery.add(self, null)
	_tool = Node3D.new()
	add_child(_tool)
	var curve: Array[Vector3] = [] # A blunt sailmaker's needle in its holder.
	for i: int in 9:
		var angle := PI * i / 8.0
		curve.append(Vector3(0.011 - cos(angle) * 0.011, -0.002 * i / 8.0, 0.002 + sin(angle) * 0.011))
	HospitalSurgery.bar(_tool, curve, 0.0009, HospitalSurgery.STEEL, 6)
	HospitalSurgery.bar(_tool, [Vector3(0.014, -0.001, 0.012), Vector3(0.04, -0.045, 0.04), Vector3(0.075, -0.11, 0.07)], 0.0024, HospitalSurgery.STEEL, 8)
	HospitalSurgery.weld(_tool)
	_tool.hide()
	if done:
		for i: int in NEEDED:
			stitches.append(_even(i))
	_draw()


func start() -> void:
	super()
	stitches.clear()
	hand = _mark(0, -1.0) + Vector2(0, -0.012)
	_tool.show()
	_draw()


func stop() -> void:
	super()
	_tool.hide()
	_live.hide()


func move(by: Vector2) -> void:
	hand = (hand + by).clamp(Vector2(-0.1, -0.045), Vector2(0.1, 0.045))


func press() -> void:
	if is_done or holding:
		return
	var tip := _tip()
	if tip.distance_to(_mark(stitches.size(), -1.0)) > 0.011:
		said.emit("Begin at the next chalk mark below the seam.")
		return
	holding = true
	_from = tip
	note("hospital_surgery_grip", -18.0, 0.8)


func let_go() -> void:
	if not holding:
		return
	holding = false
	_live.hide()
	var tip := _tip()
	if tip.y < 0.002:
		said.emit("Across the seam, and let go above it.")
		return
	stitches.append([_from.x, _from.y, tip.x, tip.y])
	note("hospital_surgery_stitch", -8.0, randf_range(0.93, 1.07))
	_draw()
	if stitches.size() == NEEDED:
		_finish()
	else:
		said.emit(["", "One.", "Two. Breathe.", "Three. Last one."][stitches.size()])


func tick(_delta: float) -> void:
	var tip := _tip()
	_tool.position = Vector3(tip.x, tip.y, 0.006)
	_live.visible = holding
	if holding:
		_live.mesh = Shapes._mesh(Shapes._tube(PackedVector3Array([Vector3(_from.x, _from.y, 0.004), Vector3(tip.x + 0.0001, tip.y, 0.008)]), 0.0009, 6), Blocks.material(HospitalSurgery.COBALT_CLOTH))


func solve() -> void:
	stitches.clear()
	for i: int in NEEDED:
		stitches.append(_even(i))
	_draw()
	_finish()


func words_when_done() -> String:
	var off := 0.0
	for i: int in stitches.size():
		off += Vector2(stitches[i][0], stitches[i][1]).distance_to(_mark(i, -1.0)) + Vector2(stitches[i][2], stitches[i][3]).distance_to(_mark(i, 1.0))
	off /= NEEDED * 2.0
	if off < 0.003:
		return "Four neat stitches. You could sign them."
	return "Four honest stitches." if off < 0.006 else "Four stitches, each its own person."


func _tip() -> Vector2: # A needle in a hand is never quite still.
	return hand + _tremble() + Vector2(sin(_time * 1.7), sin(_time * 1.27 + 1.0)) * lerpf(0.0042, 0.0014, steady)


func _mark(i: int, side: float) -> Vector2:
	return Vector2((i - 1.5) * APART, side * LONG / 2.0)


func _even(i: int) -> Array:
	return [_mark(i, -1.0).x, -LONG / 2.0, _mark(i, 1.0).x, LONG / 2.0]


## The seam gapes where it has no stitch yet.
func _draw() -> void:
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var shut_until := (stitches.size() - 1.5) * APART if not stitches.is_empty() else -0.2
	for i: int in 33:
		var x := lerpf(-0.082, 0.082, i / 32.0)
		var open := smoothstep(shut_until, shut_until + 0.03, x) if stitches.size() < NEEDED else 0.0
		var gape := 0.0005 + open * 0.0062 * sqrt(maxf(0.0, 1.0 - pow(x / 0.082, 2)))
		upper.append(Vector2(x, gape))
		lower.append(Vector2(x, -gape))
	lower.reverse()
	upper.append_array(lower)
	_seam.mesh = Shapes._mesh(Shapes._prism(upper, 0.0006), Blocks.material(HospitalSurgery.VELVET))
	_seam.position.z = 0.0031
	for old: Node3D in _threads:
		old.queue_free()
	_threads.clear()
	for line: Array in stitches:
		var from := Vector2(line[0], line[1])
		var to := Vector2(line[2], line[3])
		var middle := (from + to) / 2.0
		_threads.append(HospitalSurgery.bar(self, [Vector3(from.x, from.y, 0.0028), Vector3(from.x, from.y, 0.0042).lerp(Vector3(to.x, to.y, 0.0042), 0.12), Vector3(middle.x, middle.y, 0.0052), Vector3(from.x, from.y, 0.0042).lerp(Vector3(to.x, to.y, 0.0042), 0.88), Vector3(to.x, to.y, 0.0028)], 0.0011, HospitalSurgery.COBALT_CLOTH, 6))


func capture_stitches() -> Array:
	return stitches.duplicate(true)


func restore_stitches(saved: Array) -> void:
	if saved.size() == NEEDED:
		stitches.assign(saved)
		_draw()
