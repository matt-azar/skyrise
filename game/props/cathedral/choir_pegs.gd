class_name CathedralChoirPegs
extends Prop
## The choristers' pegs: eight surplices, each with a name. The folds are made here,
## as one mesh. Take one down and it is still warm, or it swings back.

const NAMES: Array[String] = ["Trebles, 1st desk", "Trebles, 2nd desk", "Altos", "Altos", "Tenors", "Tenors", "Basses", "Dr. Hale"]
const POCKETS: Array[String] = ["A conker, polished.", "A drawing of Dr. Hale as a heron. It is very like.", "Two bus tickets and a tuning fork.", "Half a peppermint, wrapped up for later.", "A note: “Breathe after ‘peril’.”", "A handkerchief with a treble clef on it.", "A bun. It is fresh.", "Peppermints. Of course."]

var _hung: Array[Node3D] = []


func _ready() -> void:
	var folds := _surplice()
	for i: int in NAMES.size():
		var x := (i - (NAMES.size() - 1) / 2.0) * 0.21
		var peg := pivot(Vector3(x, 1.60, 0.09))
		var cloth := part(folds, Vector3.ZERO, peg)
		cloth.scale = Vector3(1, [0.78, 0.8, 0.95, 0.97, 1.0, 1.02, 1.05, 1.0][i], 1)
		cloth.rotation.y = 0.06 * sin(i * 2.3)
		_hung.append(peg)
		var tag := words(NAMES[i], 0.014, Vector3(x, 1.725, 0.027), Color("2c221c"), "serif")
		tag.visibility_range_end = 5.0
		handle("Look in the pocket", Vector3(0.19, 0.9, 0.2), Vector3(x, 1.2, 0.12), func(_player: Player) -> void: _search(i))


## A white gown on a peg, seen as folds that widen downward.
func _surplice() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(0)
	var around := 28
	var rings: Array[Vector3] = [Vector3(0.012, 0.03, 0), Vector3(0.05, 0.0, 0.1), Vector3(0.075, -0.12, 0.4), Vector3(0.085, -0.4, 0.8), Vector3(0.10, -0.82, 1.0)]
	for ring: Vector3 in rings:
		for i: int in around:
			var a := TAU * i / around
			var out := ring.x * (1.0 + 0.28 * ring.z * sin(a * 7.0) + 0.1 * ring.z * sin(a * 3.0 + 1.0))
			surface.add_vertex(Vector3(cos(a) * out * 1.15, ring.y, maxf(sin(a) * out * 0.7, -0.045)))
	for k: int in rings.size() - 1:
		for i: int in around:
			var j := (i + 1) % around
			for index: int in [k * around + i, k * around + j, (k + 1) * around + i, k * around + j, (k + 1) * around + j, (k + 1) * around + i]:
				surface.add_index(index)
	surface.generate_normals()
	var linen := (Blocks.material("#d6d2c6 r0.95") as StandardMaterial3D).duplicate() as StandardMaterial3D
	linen.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(linen)
	return surface.commit()


func _search(i: int) -> void:
	sound("cathedral_choir_cloth", _hung[i].position - Vector3(0, 0.5, 0), -8.0)
	Captions.say(self, POCKETS[i])
	var tween := create_tween()
	tween.tween_property(_hung[i], ^"rotation:z", 0.09, 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hung[i], ^"rotation:z", -0.05, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hung[i], ^"rotation:z", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
