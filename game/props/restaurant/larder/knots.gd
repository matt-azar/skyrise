extends Prop
## Gaspard's knot board. The rope in the middle ties itself into the next knot as it is
## pulled through, the way a hand that knows would do it.

## Where the rope runs, in meters from the middle of the board. The last number brings it
## over or under itself.
const KNOTS: Array[Array] = [
	["A loose rope", [[-0.22, 0.02, 0], [-0.14, -0.02, 0], [-0.07, 0.015, 0], [-0.02, -0.012, 0], [0.02, 0.012, 0], [0.05, -0.012, 0], [0.09, 0.012, 0], [0.13, -0.01, 0], [0.17, 0.012, 0], [0.22, -0.02, 0]], "Loose. It will not stay that way."],
	["Overhand", [[-0.22, 0.0, 0], [-0.1, 0.0, 0], [-0.03, 0.005, 1], [0.045, 0.045, 0], [0.03, 0.085, 0], [-0.035, 0.08, 1], [-0.045, 0.03, -1], [0.0, -0.02, 0], [0.06, -0.01, 1], [0.22, 0.0, 0]], "An overhand. Everybody ties one by accident."],
	["Figure eight", [[-0.22, 0.0, 0], [-0.1, 0.01, 0], [-0.03, 0.05, 1], [-0.07, 0.085, 0], [-0.11, 0.045, -1], [-0.03, -0.01, 1], [0.05, 0.05, 0], [0.09, 0.01, 0], [0.05, -0.05, -1], [0.22, 0.0, 0]], "A figure eight. It keeps a rope from leaving."],
	["Bowline", [[-0.22, 0.03, 0], [-0.09, 0.03, 0], [-0.03, 0.06, 1], [0.0, 0.03, 0], [-0.03, 0.0, -1], [0.05, -0.06, 0], [0.14, -0.03, 0], [0.13, 0.05, 0], [0.04, 0.045, 1], [-0.06, 0.07, -1]], "A bowline. It holds a man, and lets go when asked."],
	["Reef knot", [[-0.22, 0.03, 0], [-0.09, 0.03, 0], [-0.02, 0.0, 1], [0.05, -0.03, 0], [0.08, 0.0, 0], [0.05, 0.035, -1], [-0.02, 0.0, -1], [-0.06, -0.03, 1], [-0.1, -0.035, 0], [-0.22, -0.035, 0]], "A reef knot. For parcels and sails. Never for anything you love."],
]
const STEPS := 46

var knot := 0

var _rope: MeshInstance3D
var _label: Label3D
var _busy := false


func _ready() -> void:
	remember()
	_rope = MeshInstance3D.new()
	_rope.position = Vector3(0, 0.0, 0.034)
	add_child(_rope)
	_label = words("", 0.034, Vector3(0, -0.115, 0.022), Color("e6d6a8"), "hand")
	handle("Pull the rope through", Vector3(0.5, 0.2, 0.08), Vector3(0, 0.01, 0.04), func(_player: Player) -> void: tie())
	_show(1.0, knot)
	Blocks.light_from_probes(self)


func tie() -> void:
	if _busy:
		return
	_busy = true
	var before := knot
	knot = (knot + 1) % KNOTS.size()
	sound("moby_craft_rope", Vector3.ZERO, -8.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: _show(t, before), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_busy = false
		Captions.say(self, KNOTS[knot][2]))


func _path(id: int) -> PackedVector3Array:
	var points: Array = KNOTS[id][1]
	var curve := Curve3D.new()
	for i: int in points.size():
		var here := _point(points[i])
		var along := (_point(points[mini(i + 1, points.size() - 1)]) - _point(points[maxi(i - 1, 0)])) / 6.0
		curve.add_point(here, -along, along)
	var made := PackedVector3Array()
	for i: int in STEPS:
		made.append(curve.samplef(i / float(STEPS - 1) * (points.size() - 1)))
	return made


func _point(from: Array) -> Vector3:
	return Vector3(from[0], from[1], float(from[2]) * 0.0115)


func _show(t: float, from: int) -> void:
	var path := _path(knot)
	if t < 1.0:
		var old := _path(from)
		for i: int in STEPS:
			# The free end leads, and passes over the rest.
			var mine := smoothstep(0.0, 1.0, clampf(t * 1.8 - 0.8 * (1.0 - i / float(STEPS - 1)), 0.0, 1.0))
			path[i] = old[i].lerp(path[i], mine) + Vector3(0, 0, sin(mine * PI) * 0.03)
	var mold := RestLarderMold.new()
	var sides := 7
	mold.grid(STEPS, sides + 1, Transform3D.IDENTITY, func(i: int, j: int) -> Vector3:
			var along := (path[mini(i + 1, STEPS - 1)] - path[maxi(i - 1, 0)]).normalized()
			var across := along.cross(Vector3.BACK).normalized()
			var a := TAU * (j % sides) / sides
			return path[i] + (across * cos(a) + across.cross(along) * sin(a)) * 0.0088, func(i: int, j: int) -> Color:
			return Color("c9b083") if (i + (j % sides)) % 3 > 0 else Color("8a7146")) # The lay of the strands.
	_rope.mesh = mold.mesh(RestLarderMold.paint(0.9))
	_label.text = String(KNOTS[knot][0])


func capture() -> Dictionary:
	return {"knot": knot}


func restore(state: Dictionary) -> void:
	knot = clampi(int(state.get("knot", 0)), 0, KNOTS.size() - 1)
	_show(1.0, knot)
