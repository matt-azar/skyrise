class_name MobyMastheadBerth
extends Prop
## Somewhere to lie down in the sail loft: a hammock that rocks, or the half-made sail.

@export var hammock := true

var lying: WhiteRoomLying

var _sling: Node3D
var _swing := 0.0
var _push := 0.0
var _time := 0.0


func _ready() -> void:
	lying = WhiteRoomLying.new()
	lying.name = "Berth"
	lying.view = Marker3D.new()
	lying.add_child(lying.view)
	lying.hint = "Walk to get up"
	lying.began.connect(func() -> void:
		_push = 0.16
		_time = 0.0
		sound("moby_masthead_hammock" if hammock else "moby_masthead_cloth", Vector3(0, 0.8, 0), -8.0)
		set_process(true))
	if hammock:
		_hang()
		lying.prompt = "Climb into the hammock"
		_sling.add_child(lying)
		lying.position = Vector3(0, -1.32, 0)
		Blocks.add_shape(lying, "Shape", Vector3(1.6, 0.5, 0.65), Vector3.ZERO)
		lying.view.position = Vector3(-0.62, 0.26, 0)
		lying.rest = global_basis * Basis.looking_at(Vector3(1.0, 0.62, 0.0).normalized())
	else:
		_spread()
		lying.prompt = "Lie down on the sail"
		add_child(lying)
		lying.position = Vector3(0, 0.06, 0)
		Blocks.add_shape(lying, "Shape", Vector3(2.4, 0.1, 1.7), Vector3.ZERO)
		lying.view.position = Vector3(-0.4, 0.16, 0.1)
		lying.rest = global_basis * Basis.looking_at(Vector3(0.45, 1.0, -0.1).normalized())
	set_process(false)


func _hang() -> void:
	# Slung between two hooks 2.9 m apart and 2.1 m up, along X.
	var art := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		art.tube([Vector3(side * 1.45, 2.14, -0.06), Vector3(side * 1.45, 2.08, 0.0), Vector3(side * 1.43, 2.1, 0.03)], 0.012, "#26282a r0.6 m0.6", 6)
		art.box(Vector3(0.13, 5.0, 0.13), Vector3(side * 1.52, 2.5, -0.1), "moby_beam_loose")
		art.box(Vector3(0.24, 0.12, 0.24), Vector3(side * 1.52, 0.06, -0.1), "#3b2a1c r0.85")
		Blocks.add_shape(self, "Post%d" % int(side), Vector3(0.14, 2.6, 0.14), Vector3(side * 1.52, 1.3, -0.1))
	part(art.build(), Vector3.ZERO)
	_sling = pivot(Vector3(0, 2.1, 0))
	_sling.name = "Sling"
	var bed := func(u: float, v: float) -> Vector3:
		var x := lerpf(-1.02, 1.02, u)
		var sag := -1.36 + 0.42 * pow(absf(x) / 1.02, 2.2)
		var z := (v - 0.5) * 2.0
		return Vector3(x, sag + 0.17 * z * z + 0.012 * sin(x * 9.0 + z * 2.0), z * lerpf(0.36, 0.17, pow(absf(x) / 1.02, 3.0)))
	part(MobyMastheadKit.cloth(24, 10, bed, Blocks.material(MobyMastheadKit.CLOTH)), Vector3.ZERO, _sling)
	var lines := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		for i: int in 9:
			lines.tube([Vector3(side * 1.02, -0.94 + 0.17 * pow((i - 4) / 4.0, 2.0), (i - 4) * 0.042), Vector3(side * 1.42, -0.01, 0)], 0.0035, "#8f7a55 r0.95", 4)
	lines.rounded(Vector3(0.3, 0.09, 0.4), 0.04, Vector3(-0.72, -1.095, 0), "#7f8a92 r0.95", Vector3(0, 0, -30))
	var blanket := func(u: float, v: float) -> Vector3:
		var x := lerpf(-0.15, 0.95, u)
		var z := (v - 0.5) * 2.0
		return Vector3(x, -1.33 + 0.42 * pow(absf(x) / 1.02, 2.2) + 0.17 * z * z + 0.035 * (1.0 - z * z) + 0.01 * sin(x * 13.0 + z * 4.0), z * lerpf(0.35, 0.2, pow(absf(x) / 1.02, 3.0)))
	lines.add(MobyMastheadKit.cloth(16, 8, blanket, null), Vector3.ZERO, "#4a2f2b r0.97")
	part(lines.build(), Vector3.ZERO, _sling)


func _spread() -> void:
	# A topsail on the floor, wider at the foot, with its seams, reef bands and bolt-rope.
	var wide := func(v: float) -> float: return lerpf(1.75, 2.35, v)
	var sail := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0 * float(wide.call(v))
		var z := lerpf(-1.55, 1.55, v) + 0.12 * sin(u * PI) * v
		var edge := smoothstep(0.0, 0.08, minf(minf(u, 1.0 - u), minf(v, 1.0 - v)))
		var rumple := absf(sin(x * 2.1 + z * 1.3) * sin(z * 2.7 - x * 0.8))
		return Vector3(x, 0.008 + edge * 0.03 * pow(rumple, 2.5), z)
	part(MobyMastheadKit.cloth(46, 30, sail, Blocks.material("moby_canvas_loose")), Vector3.ZERO)
	var trim := BowlingAssembly.new()
	for i: int in range(1, 7): # Seams between the cloths, a double row of stitches each.
		for off: float in [-0.012, 0.012]:
			var seam: Array[Vector3] = []
			for k: int in 25:
				seam.append((sail.call(i / 7.0, k / 24.0) as Vector3) + Vector3(off, 0.0025, 0))
			trim.tube(seam, 0.0017, "#8d7d5c r0.95", 4)
	var rope: Array[Vector3] = []
	for k: int in 97:
		var t := k / 24.0
		var uv := Vector2(t, 0) if t <= 1.0 else Vector2(1, t - 1.0) if t <= 2.0 else Vector2(3.0 - t, 1) if t <= 3.0 else Vector2(0, 4.0 - t)
		if t > 2.55 and t < 3.0: # Not roped here yet: the end of the job lies loose beside it.
			if rope.size() > 3:
				trim.tube(rope, 0.011, "#8f7a55 r0.95", 6)
				rope = []
			continue
		rope.append((sail.call(uv.x, uv.y) as Vector3) + Vector3(0, 0.006, 0))
	trim.tube(rope, 0.011, "#8f7a55 r0.95", 6)
	MobyMastheadKit.coil(trim, Vector3(-0.75, 0.012, 1.95), 0.16, 4, "#8f7a55 r0.95")
	for i: int in 6: # Reef points.
		var at := sail.call((i + 0.5) / 6.0, 0.24) as Vector3
		trim.tube([at + Vector3(0, 0.004, -0.12), at + Vector3(0.01, 0.012, 0), at + Vector3(-0.015, 0.006, 0.14)], 0.005, "#8f7a55 r0.95", 5)
	part(trim.build(), Vector3.ZERO)


func _process(delta: float) -> void:
	_time += delta
	if not lying.in_use():
		_push = move_toward(_push, 0.0, delta * 0.03)
		if _push <= 0.0:
			if _sling != null:
				_sling.rotation.x = 0.0
			set_process(false)
			return
	if _sling == null:
		set_process(lying.in_use())
		return
	var before := _swing
	_swing = sin(_time * 1.9) * maxf(_push, 0.05 if lying.in_use() else 0.0)
	_push = move_toward(_push, 0.05 if lying.in_use() else 0.0, delta * 0.006)
	_sling.rotation.x = _swing
	if before < 0.0 and _swing >= 0.0 and lying.in_use():
		sound("moby_masthead_hammock", Vector3(1.4, 2.0, 0), -20.0, randf_range(0.85, 1.1))
