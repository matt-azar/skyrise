class_name LibBinderyPress
extends LibBinderyBench
## The Albion. The forme is inked, the sheet laid in the tympan and folded over it,
## the bed run in under the platen, and the bar pulled across. A strong spring in
## the brass box on top lifts the platen again.

const OUT := -1.02 ## Of the bed, along the rails.
const RAIL := 0.803
const SHEET := Vector2(0.3, 0.42) ## Along the rails, and across.
const PLATEN := 0.93
const DROP := 0.0185
const OPEN := 1.95 ## The tympan leaning back, in radians.

var _bed: Node3D
var _tympan: Node3D
var _frisket: Node3D
var _paper: MeshInstance3D
var _printed: ShaderMaterial
var _forme: ShaderMaterial
var _platen: Node3D
var _bar: Node3D
var _crank: Node3D
var _roller: Node3D
var _lifted: MeshInstance3D
var _view: SubViewport


func _ready() -> void:
	stage = "print"
	_view = LibBinderyPage.picture({"title": " "})
	add_child(_view)
	_build_bed()
	_build_platen()
	bench("Print the title page", Vector3(1.7, 0.7, 0.7), Vector3(-0.75, 1.05, 0.0), Vector3(-0.74, 1.9, 1.12), Vector3(-0.62, 0.96, -0.1), 62.0)
	steps = [
		{"say": "Hold [E]: roll the ink on, thinly", "seconds": 2.4, "beats": 3, "sound": "roll", "move": _ink},
		{"say": "Hold [E]: lay a sheet, and fold the tympan over", "seconds": 1.3, "sound": "sheet", "move": _fold, "end": func() -> void: sound("lib_bindery_lid", _station.position, -5.0)},
		{"say": "Hold [E]: turn the rounce and run the bed in", "seconds": 1.3, "sound": "bed", "move": _run},
		{"say": "Hold [E]: pull the bar", "seconds": 0.9, "sound": "bar", "springs": true, "move": _pull, "end": func() -> void: sound("lib_bindery_back", Vector3(0, 1.2, 0), -4.0)},
		{"say": "Hold [E]: run it out again", "seconds": 1.2, "sound": "bed", "move": func(t: float) -> void:
			_let_go(minf(t * 3.0, 1.0))
			_run(1.0 - t)},
		{"say": "Hold [E]: lift the sheet", "seconds": 1.6, "sound": "sheet", "move": _lift},
	]


func idle_name() -> String:
	return "the iron press"


func _build_bed() -> void:
	var iron := "#1f2226 r0.42 m0.35"
	_bed = pivot(Vector3(OUT, RAIL, 0))
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.62, 0.05, 0.56), 0.01, iron), Vector3(0, 0.03, 0)], [Ironwork.box(Vector3(0.56, 0.012, 0.5), 0.002, "#8f9498 r0.32 m0.85"), Vector3(0, 0.06, 0)],
		[Ironwork.box(Vector3(0.36, 0.024, 0.016), 0.002, iron), Vector3(0, 0.075, -0.232)], [Ironwork.box(Vector3(0.36, 0.024, 0.016), 0.002, iron), Vector3(0, 0.075, 0.232)],
		[Ironwork.box(Vector3(0.016, 0.024, 0.48), 0.002, iron), Vector3(-0.172, 0.075, 0)], [Ironwork.box(Vector3(0.016, 0.024, 0.48), 0.002, iron), Vector3(0.172, 0.075, 0)],
		[Ironwork.box(Vector3(0.328, 0.018, 0.45), 0.0, "#4a3220 r0.65"), Vector3(0, 0.074, 0)],
	] as Array[Array]), Vector3.ZERO, _bed)
	_forme = LibBinderyPage.on(_view, true)
	var type := PlaneMesh.new()
	type.size = SHEET - Vector2(0.02, 0.02) # The head of the page away from the printer, who stands at +Z.
	type.material = _forme
	part(type, Vector3(0, 0.0845, 0), _bed)
	_tympan = pivot(Vector3(-0.32, 0.09, 0), _bed)
	var oak := "lib_oak_loose"
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.6, 0.016, 0.02), 0.003, iron), Vector3(0.3, 0.008, -0.25)], [Ironwork.box(Vector3(0.6, 0.016, 0.02), 0.003, iron), Vector3(0.3, 0.008, 0.25)],
		[Ironwork.box(Vector3(0.02, 0.016, 0.52), 0.003, iron), Vector3(0.01, 0.008, 0)], [Ironwork.box(Vector3(0.02, 0.016, 0.52), 0.003, iron), Vector3(0.6, 0.008, 0)],
		[Ironwork.box(Vector3(0.58, 0.003, 0.49), 0.0, "#c9b98f r0.9"), Vector3(0.3, 0.012, 0)], [Ironwork.box(Vector3(0.012, 0.012, 0.1), 0.004, oak), Vector3(0.615, 0.01, 0.0)],
	] as Array[Array]), Vector3.ZERO, _tympan)
	var sheet := PlaneMesh.new()
	sheet.size = SHEET
	_printed = LibBinderyPage.on(_view)
	sheet.material = _printed
	_paper = part(sheet, Vector3(0.32, 0.0045, 0), _tympan)
	_paper.basis = Basis(Vector3.BACK, PI) # Its printed side is down when the tympan is.
	_frisket = pivot(Vector3(0.61, 0.0, 0), _tympan)
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.56, 0.006, 0.012), 0.001, iron), Vector3(-0.28, 0, -0.24)], [Ironwork.box(Vector3(0.56, 0.006, 0.012), 0.001, iron), Vector3(-0.28, 0, 0.24)],
		[Ironwork.box(Vector3(0.012, 0.006, 0.48), 0.001, iron), Vector3(-0.555, 0, 0)], [Ironwork.box(Vector3(0.012, 0.006, 0.48), 0.001, iron), Vector3(-0.006, 0, 0)],
		[Ironwork.box(Vector3(0.1, 0.001, 0.47), 0.0, "#b59e78 r1"), Vector3(-0.5, 0, 0)], [Ironwork.box(Vector3(0.1, 0.001, 0.47), 0.0, "#b59e78 r1"), Vector3(-0.07, 0, 0)],
	] as Array[Array]), Vector3.ZERO, _frisket)
	_crank = pivot(Vector3(-0.62, 0.67, 0.42))
	part(Ironwork.join([
		[Ironwork.rod(Vector3.ZERO, Vector3(0, -0.17, 0.0), 0.012, "#8f9498 r0.32 m0.85"), Vector3.ZERO], [Ironwork.rod(Vector3(0, -0.17, -0.01), Vector3(0, -0.17, 0.11), 0.017, "lib_oak_loose", 12), Vector3.ZERO],
	] as Array[Array]), Vector3.ZERO, _crank)
	_roller = pivot(Vector3.ZERO)
	var drum := cylinder(0.034, 0.34, Vector3.ZERO, "#16161a r0.3", _roller)
	drum.rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0, 0, side * 0.17), Vector3(0, 0, side * 0.19), Vector3(0, 0.09, side * 0.1), Vector3(0, 0.1, side * 0.05)], 0.006, "lib_brass_loose", _roller)
		cylinder(0.014, 0.1, Vector3(0, 0.15, side * 0.05), "lib_oak_loose", _roller)
	var lifted := QuadMesh.new()
	lifted.size = SHEET
	lifted.material = _printed
	_lifted = part(lifted, Vector3.ZERO)


func _build_platen() -> void:
	var iron := "#1f2226 r0.42 m0.35"
	_platen = pivot(Vector3(0, PLATEN, 0))
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.6, 0.06, 0.54), 0.012, iron), Vector3(0, 0.03, 0)], [Ironwork.box(Vector3(0.44, 0.03, 0.4), 0.01, iron), Vector3(0, 0.072, 0)],
		[Ironwork.box(Vector3(0.05, 0.06, 0.5), 0.012, iron), Vector3(-0.15, 0.1, 0)], [Ironwork.box(Vector3(0.05, 0.06, 0.5), 0.012, iron), Vector3(0.15, 0.1, 0)],
		[Ironwork.spun([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.1, 0.02), Vector2(0.07, 0.05), Vector2(0.055, 0.1), Vector2(0.055, 0.28), Vector2(0, 0.28)], "#8f9498 r0.32 m0.85"), Vector3(0, 0.085, 0)],
	] as Array[Array]), Vector3.ZERO, _platen)
	_bar = pivot(Vector3(0.0, 1.12, 0.475))
	part(Ironwork.join([
		[Ironwork.spun([Vector2(0, -0.03), Vector2(0.05, -0.03), Vector2(0.055, 0.0), Vector2(0.05, 0.03), Vector2(0, 0.03)], iron), Vector3.ZERO],
		[Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.0, 0.14), Vector3(0, 0.03, 0.24), Vector3(0, 0.03, 0.46)]), 0.016, Blocks.material("#8f9498 r0.32 m0.85")), Vector3.ZERO],
		[Ironwork.spun([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.024, 0.02), Vector2(0.02, 0.09), Vector2(0.025, 0.16), Vector2(0.018, 0.2), Vector2(0, 0.205)], "lib_oak_loose", 16), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.03, 0.42))],
	] as Array[Array]), Vector3.ZERO, _bar)


func _rest(standing: int) -> void:
	LibBinderyPage.change(_view, {"title": LibBinderyJob.title_of(job()), "author": LibBinderyJob.author_of(job()), "face": job().face, "ornament": job().ornament})
	var has_forme := standing >= 0
	for child: Node in _bed.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is PlaneMesh:
			(child as MeshInstance3D).visible = has_forme
	_forme.set_shader_parameter(&"ink", 1.0 if standing > 0 else 0.0)
	_printed.set_shader_parameter(&"ink", 0.0)
	_paper.hide()
	_lifted.hide()
	_roller.transform = Transform3D(Basis(Vector3.UP, 0.4), Vector3(-1.08, 0.916, -0.66))
	_run(0.0)
	_pull(0.0)
	_swing(0.0)


func _swing(t: float) -> void:
	_tympan.rotation.z = lerpf(OPEN, 0.0, smoothstep(0.0, 1.0, t))
	_frisket.rotation.z = lerpf(2.75, 0.0, smoothstep(0.0, 0.6, t))


func _ink(t: float) -> void:
	_forme.set_shader_parameter(&"ink", clampf(t * 1.6 - 0.35, 0.0, 1.0))
	if t <= 0.0 or t >= 1.0:
		_roller.transform = Transform3D(Basis(Vector3.UP, 0.4), Vector3(-1.08, 0.916, -0.66))
		return
	# Charged on the slab, then three times over the type.
	var on_type := smoothstep(0.12, 0.26, t) * (1.0 - smoothstep(0.92, 1.0, t))
	var sweep := cos(clampf((t - 0.26) / 0.66, 0.0, 1.0) * PI * 3.0)
	var way := Vector3(OUT, 0.925, -sweep * 0.17)
	var spun := Basis(Vector3.UP, PI / 2.0 * on_type)
	_roller.transform = Transform3D(spun, Vector3(-1.08, 0.916, -0.66).lerp(way, on_type) + Vector3.UP * 0.14 * sin(PI * on_type) * (1.0 if on_type < 1.0 else 0.0))


func _fold(t: float) -> void:
	_paper.visible = t > 0.02
	_swing(between(0.3, 1.0, t))


func _run(t: float) -> void:
	var eased := smoothstep(0.0, 1.0, t)
	_bed.position.x = lerpf(OUT, 0.0, eased)
	_crank.rotation.z = -eased * TAU * 1.25


func _pull(t: float) -> void:
	_bar.rotation.y = lerpf(1.1, -0.9, smoothstep(0.0, 1.0, t))
	_platen.position.y = lerpf(PLATEN, PLATEN - DROP, smoothstep(0.25, 1.0, t))
	if t >= 1.0:
		_printed.set_shader_parameter(&"ink", 1.0)
		_forme.set_shader_parameter(&"ink", 0.8)


func _let_go(t: float) -> void:
	_bar.rotation.y = lerpf(-0.9, 1.1, smoothstep(0.0, 1.0, t))
	_platen.position.y = lerpf(PLATEN - DROP, PLATEN, smoothstep(0.0, 0.5, t))


func _lift(t: float) -> void:
	_swing(1.0 - between(0.0, 0.45, t))
	var up := between(0.45, 1.0, t)
	_paper.visible = up <= 0.0
	_lifted.visible = up > 0.0
	var eye := _station.view.transform
	eye.origin += _station.position
	var held := eye * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0, -0.62))
	var from := Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(OUT - 0.1, 1.12, 0.0))
	_lifted.transform = from.interpolate_with(held, smoothstep(0.0, 0.8, up))


func _done() -> void:
	Lanthorn.stamp(self, "printed")
	super()
