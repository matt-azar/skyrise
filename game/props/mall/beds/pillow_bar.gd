extends Prop
## Six pillows on a bar. Lay your cheek on each, and the bar writes you a
## prescription.

const Linen := preload("res://game/props/mall/beds/linen.gd")
const PILLOWS: Array[Array] = [
	["Goose", "#f6f0e6", 0.17, 0.08, "Goose. The goose was asked."],
	["Buckwheat", "#b8a078", 0.11, 0.03, "Buckwheat. Like sleeping on a quiet beach."],
	["Memory", "#e8e0f0", 0.13, 0.07, "Memory foam. It remembers a face, sideways. It is not yours."],
	["Low Tide", "#8fc8d8", 0.12, 0.08, "Low Tide. You can hear your ear."],
	["The Loaf", "#e8b87a", 0.2, 0.05, "The Loaf. Warm in the middle and smells faintly of toast."],
	["No. 6", "#8a8c94", 0.12, 0.0, "Number six is a rock. A nice one."],
]
const CURES: Array[String] = ["Take one goose nightly. Do not make eye contact.", "Buckwheat, twice daily. Water weekly.", "Memory foam. Tell it nothing.", "Low Tide. Lie facing the sea.", "The Loaf. Discard after four days.", "One rock. You knew that when you came in."]

var tried: Array[bool] = [false, false, false, false, false, false]
var on := -1

var _station: PropStation
var _spots: Array[Vector3] = []
var _pieces: Array[MeshInstance3D] = []
var _view := Transform3D.IDENTITY
var _rest := Transform3D.IDENTITY
var _rock: Mesh


func _ready() -> void:
	for i: int in PILLOWS.size():
		var spec: Array = PILLOWS[i]
		var at := Vector3(-1.75 + i * 0.7, 0.985, 0.0)
		_spots.append(at)
		var piece := part(_shape(i, 0.0), at)
		piece.visibility_range_end = 0.0
		_pieces.append(piece)
		words("%d" % (i + 1), 0.07, at + Vector3(-0.22, -0.055, 0.302), Color("ffd890"), "round").visibility_range_end = 9.0
		words(spec[0], 0.045, at + Vector3(0.04, -0.055, 0.302), Color("f4e6d4"), "sign").visibility_range_end = 9.0
	_rest = Transform3D(Basis.looking_at(Vector3(0, -0.62, -1)), Vector3(0, 1.95, 1.15))
	_station = station("Test the pillows", "[1]-[6]  Lay your head on one     [Space]  Lift it     [Esc]  Step away", Vector3(4.2, 0.3, 0.5), Vector3(0, 1.1, 0.05), _rest.origin, Vector3(0, 0.9, 0))
	_station.field_of_view = 66.0
	_station.began.connect(func() -> void:
		on = -1
		_view = _rest)
	_station.finished.connect(func() -> void:
		_press(-1)
		if not false in tried:
			_prescribe())
	_station.pressed.connect(_on_pressed)


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	if which >= 0 and which < PILLOWS.size():
		_press(which)
	elif event.is_action_pressed(&"fire"):
		_press(-1)


func _press(which: int) -> void:
	if which == on:
		return
	if on >= 0: # It fills out again.
		_pieces[on].mesh = _shape(on, 0.0)
	on = which
	if on < 0:
		return
	var spec: Array = PILLOWS[on]
	sound("mall_beds_pillow" if on != 5 else "mall_beds_plank", _spots[on], -4.0, 1.0 + on * 0.04)
	Captions.say(self, spec[4], 3.6)
	tried[on] = true
	await get_tree().create_timer(0.35, false).timeout
	if on == which:
		_pieces[on].mesh = _shape(on, spec[3])
	if not false in tried and on == which:
		await get_tree().create_timer(3.4, false).timeout
		if _station.in_use():
			Captions.say(self, "Something is printing.")
			sound("printer", Vector3(2.0, 1.1, 0), -8.0)


func _prescribe() -> void:
	tried.fill(false)
	var which := randi() % CURES.size()
	var paper := Held.new(&"prescription", "Sleep prescription", Vector3(0.12, 0.01, 0.17))
	box(Vector3(0.12, 0.17, 0.002), Vector3(0, 0.085, 0), "#f6f2e6 r0.9", paper)
	box(Vector3(0.1, 0.012, 0.003), Vector3(0, 0.15, 0), "#d86c9c r0.8", paper)
	var label := words("PILLOW NO. %d\n\nPERCHANCE\nSLEEP CLINIC" % (which + 1), 0.0125, Vector3(0, 0.085, 0.0025), Color("4a2246"), "typed", paper)
	label.line_spacing = 6.0
	paper.pose = Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0.15, -0.2, -0.38))
	paper.verb = "Read"
	paper.on_use = func(by: Player) -> void: Captions.say(by, CURES[which])
	Hands.of(get_tree().get_first_node_in_group(&"player") as Player).take(paper)
	Captions.say(self, CURES[which])
	fact("bed_pillow_bar")


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var goal := _rest
	if on >= 0:
		# On the left cheek, looking along the bar at the others.
		var top: float = PILLOWS[on][2] - PILLOWS[on][3]
		var way := Vector3(1.0, 0.03, 0.12) if on < 3 else Vector3(-1.0, 0.03, 0.12)
		var turn := Basis.looking_at(way) * Basis(Vector3.BACK, 1.35 if on < 3 else -1.35)
		goal = Transform3D(turn, _spots[on] + Vector3(0, top + 0.085, 0.04))
	var part_way := 1.0 - exp(-6.0 * delta)
	_view = Transform3D(_view.basis.orthonormalized().slerp(goal.basis.orthonormalized(), part_way), _view.origin.lerp(goal.origin, part_way))
	_station.aim(global_transform * _view)


func _shape(which: int, dent: float) -> Mesh:
	if which == 5:
		if _rock == null:
			var noise := FastNoiseLite.new()
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ball := SphereMesh.new()
			ball.radius = 0.5
			ball.height = 1.0
			ball.radial_segments = 28
			ball.rings = 14
			var arrays := ball.get_mesh_arrays()
			for i: int in (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array):
				var p: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
				p *= 1.0 + 0.25 * noise.get_noise_3dv(p * 160.0)
				tool.set_smooth_group(0)
				tool.add_vertex(p * Vector3(0.5, 0.15, 0.36) + Vector3.UP * 0.065)
			tool.generate_normals()
			tool.set_material(Blocks.material("stone"))
			_rock = tool.commit()
		return _rock
	var spec: Array = PILLOWS[which]
	var paint := Linen.cloth("plain" if which != 1 else "stripes", spec[1], Color(String(spec[1])).darkened(0.12).to_html(false))
	return Linen.pillow(Vector3(0.58, spec[2], 0.4), paint, dent)
