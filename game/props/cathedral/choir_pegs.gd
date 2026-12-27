class_name CathedralChoirPegs
extends Prop
## The singers' robes on their pegs: a red cassock with a white surplice over it. The
## folds are made here. Look in a pocket and the robe swings back.

const NAMES: Array[String] = ["Trebles, 1st desk", "Trebles, 2nd desk", "Altos", "Tenors", "Basses", "Dr. Hale"]
const POCKETS: Array[String] = ["A polished chestnut.", "A pencil drawing of a heron.", "Two bus tickets and a tuning fork.", "A note: “Breathe after ‘Bethlehem’.”", "A bread roll in a paper bag.", "A tin of peppermints."]
const LONG: Array[float] = [0.80, 0.83, 0.96, 1.0, 1.04, 1.0]
const APART := 0.31
const AROUND := 40

var _hung: Array[Node3D] = []


func _ready() -> void:
	var cassock := _gown([[0.10, -0.12, 0.030, 0.1], [0.125, -0.40, 0.045, 0.5], [0.145, -0.80, 0.060, 0.9], [0.160, -1.16, 0.070, 1.0]], 0.0, "#6d1822 r0.9")
	# The surplice has a yoke at the shoulders and falls in full folds. The sleeves hang at its sides.
	var surplice := _gown([[0.035, 0.035, 0.020, 0.0], [0.060, 0.005, 0.030, 0.0], [0.115, -0.045, 0.045, 0.1], [0.140, -0.11, 0.058, 0.3], [0.142, -0.30, 0.068, 0.7], [0.150, -0.55, 0.080, 1.0], [0.162, -0.78, 0.090, 1.1]], 0.0, "#dcd9cf r0.95")
	var sleeve := _gown([[0.022, -0.055, 0.030, 0.0], [0.034, -0.14, 0.050, 0.3], [0.044, -0.34, 0.066, 0.8], [0.054, -0.55, 0.080, 1.0]], 1.7, "#dcd9cf r0.95")
	for i: int in NAMES.size():
		var x := (i - (NAMES.size() - 1) / 2.0) * APART
		var peg := pivot(Vector3(x, 1.60, 0.10))
		peg.scale = Vector3(lerpf(0.86, 1.0, inverse_lerp(0.8, 1.0, LONG[i])), LONG[i], 1)
		peg.rotation.y = 0.05 * sin(i * 2.3)
		part(cassock, Vector3.ZERO, peg)
		part(surplice, Vector3.ZERO, peg)
		for side: float in [-1.0, 1.0]:
			var one := part(sleeve, Vector3(side * 0.118, 0, 0.012), peg)
			one.rotation.z = side * 0.06
		_hung.append(peg)
		var tag := words(NAMES[i], 0.014, Vector3(x, 1.725, 0.027), Color("2c221c"), "serif")
		tag.visibility_range_end = 5.0
		handle("Look in the pocket", Vector3(0.28, 0.9, 0.2), Vector3(x, 1.15, 0.13), func(_player: Player) -> void: _search(i))


## Cloth that hangs from a peg. Each ring is [half its width, height, half its depth, how
## deep its folds are].
static func _gown(rings: Array, start: float, paint: String) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(0)
	for ring: Array in rings:
		for i: int in AROUND:
			var a := TAU * i / AROUND
			var fold := 1.0 + float(ring[3]) * (0.15 * sin(a * 9.0 + start) + 0.07 * sin(a * 5.0 + 1.0 + start))
			var wave := 0.004 * float(ring[3]) * sin(a * 9.0 + 0.6 + start)
			surface.add_vertex(Vector3(cos(a) * float(ring[0]) * (0.75 + 0.25 * fold), float(ring[1]) + wave, maxf(sin(a) * float(ring[2]) * fold, -0.05)))
	for k: int in rings.size() - 1:
		for i: int in AROUND:
			var j := (i + 1) % AROUND
			for index: int in [k * AROUND + i, k * AROUND + j, (k + 1) * AROUND + i, k * AROUND + j, (k + 1) * AROUND + j, (k + 1) * AROUND + i]:
				surface.add_index(index)
	surface.generate_normals()
	var cloth := (Blocks.material(paint) as StandardMaterial3D).duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(cloth)
	return surface.commit()


func _search(i: int) -> void:
	sound("cathedral_choir_cloth", _hung[i].position - Vector3(0, 0.5, 0), -8.0)
	Captions.say(self, POCKETS[i])
	var tween := create_tween()
	tween.tween_property(_hung[i], ^"rotation:z", 0.09, 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hung[i], ^"rotation:z", -0.05, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hung[i], ^"rotation:z", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
