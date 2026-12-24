class_name MobyMastheadBench
extends Prop
## The sailmaker's bench, with the sail on a trestle in front of it. Push the needle through with the palm, let go to draw the thread
## home, and go round the patch until it holds.

const ROUND := 22 # Stitches to a patch.
const PUSH := 0.42
const PATCH := Vector2(0.27, 0.19)
const TABLE := 0.6 # The top of the trestle that the sail lies on.
const LAP := Vector3(-0.3, TABLE + 0.007, 0.5)
const HINT := "[Space]  Hold to push the needle, let go to draw the thread      [Esc]  Put it down"
const SAID: Array[String] = ["That will hold in a gale. It will not hold in his.", "Another. The sail is more patch than sail, and better for it.", "Flat, even and tight. Bildad would save the thread ends."]

var stitches := 0
var patches := 0

var _station: PropStation
var _needle: Node3D
var _thread: MeshInstance3D
var _sewn: MultiMeshInstance3D
var _done: MultiMeshInstance3D
var _patch: MeshInstance3D
var _push := 0.0
var _pull := 0.0
var _through := false
var _over := 0.0


func _ready() -> void:
	remember()
	var canvas := Blocks.material(MobyMastheadKit.CLOTH)
	# The sail lies over the trestle, slides off its far side and runs away along the floor.
	var sail := func(u: float, v: float) -> Vector3:
		var x := lerpf(-0.95, 0.42, u)
		var fold := 0.012 * sin(u * 17.0 + v * 3.0) + 0.02 * sin(u * 7.0 + 1.0)
		var top := TABLE + 0.006
		var past := maxf(0.0, absf(x + 0.3) - 0.47) # Beyond the ends of the trestle, where it hangs.
		if v < 0.42:
			return Vector3(x, top + maxf(fold, 0.0) * smoothstep(0.0, 0.3, absf(x + 0.3) - 0.12) * 0.8 - 1.6 * past, lerpf(0.26, 0.76, v / 0.42))
		if v < 0.7:
			var t := (v - 0.42) / 0.28
			return Vector3(x * (1.0 + 0.1 * t), lerpf(top, 0.03, t) - 1.6 * past * (1.0 - t), 0.76 + 0.1 * sin(t * PI * 0.5) + fold * 2.0)
		var t := (v - 0.7) / 0.3
		return Vector3(x * (1.1 + 0.3 * t), 0.025 + absf(fold) * 1.6 * (1.0 - t * 0.6), 0.86 + t * 0.55 + 0.06 * sin(u * 5.0))
	part(MobyMastheadKit.cloth(26, 26, sail, canvas), Vector3.ZERO)
	var fresh := Blocks.material("moby_canvas_loose").duplicate() as StandardMaterial3D
	fresh.albedo_color = Color(1.05, 0.99, 0.86)
	var square := func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * PATCH.x, 0.0028 * sin(u * PI) * sin(v * PI), (v - 0.5) * PATCH.y)
	_patch = part(MobyMastheadKit.cloth(6, 5, square, fresh), LAP + Vector3(0, 0.003, 0))
	# Patches already on it, from other voyages.
	for old: Array in [[Vector2(0.03, 0.42), 14.0, Vector2(0.13, 0.13)], [Vector2(-0.62, 0.6), -9.0, Vector2(0.16, 0.1)]]:
		var lying := func(u: float, v: float) -> Vector3:
			var at := (old[0] as Vector2) + (Vector2(u - 0.5, v - 0.5) * (old[2] as Vector2)).rotated(deg_to_rad(float(old[1])))
			return (sail.call(inverse_lerp(-0.95, 0.42, at.x), inverse_lerp(0.26, 0.76, at.y) * 0.42) as Vector3) + Vector3(0, 0.003, 0)
		part(MobyMastheadKit.cloth(6, 6, lying, Blocks.material("moby_canvas_loose")), Vector3.ZERO)
	_sewn = _stitching("#e8dfc6 r0.8", LAP)
	_done = _stitching("#c5b691 r0.9", LAP + Vector3(0, -0.0005, 0))
	_done.hide()
	_needle = pivot(Vector3.ZERO)
	var steel := BowlingAssembly.new()
	steel.lathe([Vector2(0, 0), Vector2(0.0016, 0.012), Vector2(0.0019, 0.05), Vector2(0.0013, 0.088), Vector2(0, 0.09)], Vector3.ZERO, "#b9bcbe r0.25 m0.9", Vector3.ZERO, 6)
	# The palm: a strap of rawhide round the hand with an iron thimble in it.
	for lift: float in [0.0, 0.007, 0.014]:
		var strap: Array[Vector3] = []
		for k: int in 19:
			var a := TAU * k / 18.0
			strap.append(Vector3(0.005 + 0.05 * sin(a), 0.1 + lift + 0.006 * cos(a), 0.012 + 0.042 * cos(a)))
		steel.tube(strap, 0.006, "#6b4a2c r0.8", 6)
	steel.cylinder(0.012, 0.006, Vector3(0.0, 0.094, 0.0), "#5a5c5e r0.4 m0.8")
	part(steel.build(), Vector3.ZERO, _needle)
	_thread = part(ImmediateMesh.new(), Vector3.ZERO)
	_station = station("Sew the patch", HINT, Vector3(1.0, 0.45, 0.75), Vector3(-0.3, 0.6, 0.42), Vector3(-0.3, 1.19, 0.2), LAP + Vector3(0, 0, 0.01))
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void:
		_push = 0.0
		_through = false
		if stitches >= ROUND:
			_next_patch())
	_station.finished.connect(func() -> void: _rest())
	_rest()
	_show()


func capture() -> Variant:
	return {"stitches": stitches, "patches": patches}


func restore(state: Variant) -> void:
	stitches = int((state as Dictionary).get("stitches", 0))
	patches = int((state as Dictionary).get("patches", 0))
	_show()


## Where a stitch goes, round the patch from its near corner, and which way it lies.
static func place(i: int) -> Transform3D:
	var half := PATCH / 2.0
	var along := float(i % ROUND) / ROUND * (PATCH.x + PATCH.y) * 2.0
	var at := Vector3.ZERO
	var out := Vector3.ZERO
	if along < PATCH.x:
		at = Vector3(-half.x + along, 0, half.y); out = Vector3(0, 0, 1)
	elif along < PATCH.x + PATCH.y:
		at = Vector3(half.x, 0, half.y - (along - PATCH.x)); out = Vector3(1, 0, 0)
	elif along < PATCH.x * 2.0 + PATCH.y:
		at = Vector3(half.x - (along - PATCH.x - PATCH.y), 0, -half.y); out = Vector3(0, 0, -1)
	else:
		at = Vector3(-half.x, 0, -half.y + (along - PATCH.x * 2.0 - PATCH.y)); out = Vector3(-1, 0, 0)
	return Transform3D(Basis(Vector3.UP, atan2(out.x, out.z) + 0.6), at)


func _stitching(paint: String, at: Vector3) -> MultiMeshInstance3D:
	var one := BoxMesh.new()
	one.size = Vector3(0.0032, 0.0026, 0.024)
	one.material = Blocks.material(paint)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = one
	many.instance_count = ROUND
	for i: int in ROUND:
		many.set_instance_transform(i, place(i))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = at + Vector3(0, 0.0045, 0)
	node.visibility_range_end = 9.0
	add_child(node)
	return node


func _show() -> void:
	_sewn.multimesh.visible_instance_count = mini(stitches, ROUND)


## A finished patch weathers, and there is always another place worn through.
func _next_patch() -> void:
	stitches = 0
	_patch.rotation.y = randf_range(-0.05, 0.05)
	_show()


func _rest() -> void:
	_needle.position = LAP + Vector3(0.2, 0.012, 0.07)
	_needle.rotation = Vector3(0, 0.4, PI / 2.0 - 0.1)
	(_thread.mesh as ImmediateMesh).clear_surfaces()


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	if stitches >= ROUND:
		_over -= delta
		if _over <= 0.0:
			_next_patch()
		return
	var spot := place(stitches)
	var target := LAP + spot.origin + spot.basis.z * 0.012
	if _pull > 0.0:
		_pull -= delta
		if _pull <= 0.0:
			stitches += 1
			_show()
			if stitches >= ROUND:
				_finish()
				return
	elif _station.is_held():
		if _push <= 0.0:
			sound("moby_masthead_needle", target, -9.0, randf_range(0.9, 1.1))
		_push = minf(1.0, _push + delta / PUSH)
		_through = _push >= 1.0
	elif _through:
		_through = false
		_push = 0.0
		_pull = 0.34
		sound("moby_masthead_thread", target, -8.0, randf_range(0.92, 1.12))
	else:
		_push = move_toward(_push, 0.0, delta * 4.0)
	var high := lerpf(0.05, -0.035, _push)
	var drawn := Vector3.ZERO
	if _pull > 0.0: # Up and away with the thread, then back for the next.
		high = 0.05 + 0.2 * sin((1.0 - _pull / 0.34) * PI)
		drawn = Vector3(0.1, 0, 0.03) * sin((1.0 - _pull / 0.34) * PI)
	_needle.position = _needle.position.lerp(target + Vector3(0, high, 0) + drawn, 1.0 - exp(-22.0 * delta))
	_needle.rotation = Vector3(0.35, 0.4, -0.3)
	_draw_thread(LAP + place(maxi(stitches - 1, 0)).origin + Vector3(0, 0.005, 0), _needle.position + _needle.basis.y * 0.088)


func _draw_thread(from: Vector3, to: Vector3) -> void:
	var line := _thread.mesh as ImmediateMesh
	line.clear_surfaces()
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, Blocks.material("#e8dfc6 r0.8"))
	for i: int in 13:
		var t := i / 12.0
		var at := from.lerp(to, t) + Vector3(0.03 * sin(t * PI), -0.02 * sin(t * PI) * (1.0 - _push), 0.02 * sin(t * PI * 2.0))
		at.y = maxf(at.y, LAP.y + 0.004)
		line.surface_set_normal(Vector3.UP)
		line.surface_add_vertex(at)
		line.surface_set_normal(Vector3.UP)
		line.surface_add_vertex(at + Vector3(0.0009, 0, 0.0013))
	line.surface_end()


func _finish() -> void:
	patches += 1
	_over = 3.2
	_rest()
	sound("moby_masthead_tight", LAP, -6.0)
	Captions.say(self, SAID[(patches - 1) % SAID.size()], 4.0)
	fact("moby_patch")
