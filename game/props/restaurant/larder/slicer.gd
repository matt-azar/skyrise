extends Prop
## A red enamel ham slicer. Turning its flywheel spins the blade and walks the carriage
## past it, and a slice falls on the paper.

const MOST := 8
const HAM := "res://art/models/food_ham_cut/food_ham_cut.gltf"

var slices := 0

var _wheel: Node3D
var _blade: Node3D
var _carriage: Node3D
var _pile: Node3D
var _take: Interactable
var _turning := false


func _ready() -> void:
	remember()
	_wheel = pivot(Vector3(0.31, 0.27, 0.06))
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(Vector3(0, sin(TAU * i / 24.0) * 0.15, cos(TAU * i / 24.0) * 0.15))
	tube(rim, 0.013, "#8c1f1c r0.25", _wheel)
	for i: int in 5: # Spokes that bend like stems.
		var a := TAU * i / 5.0
		tube([Vector3.ZERO, Vector3(0, sin(a + 0.25) * 0.06, cos(a + 0.25) * 0.06), Vector3(0, sin(a + 0.1) * 0.11, cos(a + 0.1) * 0.11), Vector3(0, sin(a) * 0.148, cos(a) * 0.148)], 0.008, "#b08a45 r0.34 m0.85", _wheel)
	cylinder(0.022, 0.05, Vector3.ZERO, "#b08a45 r0.34 m0.85", _wheel).rotation.z = PI / 2.0
	var knob := cylinder(0.014, 0.08, Vector3(0.05, 0.14, 0), "rest_wood_loose", _wheel)
	knob.rotation.z = PI / 2.0
	_blade = pivot(Vector3(0.04, 0.27, -0.06))
	lathe([Vector2(0, -0.004), Vector2(0.09, -0.004), Vector2(0.128, 0.0), Vector2(0.09, 0.004), Vector2(0, 0.004)], Vector3.ZERO, "#c9cbcc r0.16 m0.95", _blade).rotation.z = PI / 2.0
	for i: int in 3:
		box(Vector3(0.011, 0.02, 0.05), Vector3(0, sin(i * 2.1) * 0.06, cos(i * 2.1) * 0.06), "#8c1f1c r0.25", _blade).rotation.x = -i * 2.1
	_carriage = pivot(Vector3(-0.1, 0.17, 0.06))
	rounded(Vector3(0.24, 0.016, 0.2), 0.005, Vector3.ZERO, "#a9adae r0.3 m0.85", _carriage)
	var whole := (load(HAM) as PackedScene).instantiate()
	var model := whole.get_child(0) as MeshInstance3D
	var ham := MeshInstance3D.new()
	ham.name = "Ham"
	ham.mesh = _without_slices(model.mesh)
	ham.scale = Vector3.ONE * 0.56 # Its cut face is toward the blade.
	ham.rotation.y = PI
	ham.position = Vector3(-0.012, 0.008, 0)
	_carriage.add_child(ham)
	whole.free()
	rounded(Vector3(0.012, 0.13, 0.12), 0.004, Vector3(-0.13, 0.06, 0), "#b08a45 r0.34 m0.85", _carriage)
	_pile = pivot(Vector3(0.17, 0.047, -0.02))
	handle("Turn the wheel", Vector3(0.14, 0.4, 0.38), Vector3(0.33, 0.27, 0.06), func(_player: Player) -> void: crank())
	_take = handle("Take a slice of ham", Vector3(0.2, 0.09, 0.22), Vector3(0.17, 0.08, 0.02), func(player: Player) -> void: _give(player))
	_show()
	Blocks.light_from_probes(self)


## The model comes with slices lying beside it, which the slicer makes itself.
func _without_slices(whole: Mesh) -> ArrayMesh:
	var kept := ArrayMesh.new()
	for i: int in whole.get_surface_count():
		var arrays := Shapes.arrays_of(whole, i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var top := 0.0
		for point: Vector3 in points:
			top = maxf(top, point.y)
		if top < 0.03:
			continue
		kept.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		kept.surface_set_material(kept.get_surface_count() - 1, whole.surface_get_material(i))
	return kept


func crank() -> void:
	if _turning:
		return
	if slices >= MOST:
		Captions.say(self, "There are eight slices on the paper. Take one first.")
		return
	_turning = true
	sound("restaurant_larder_slicer", Vector3(0, 0.27, 0), -6.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		_wheel.rotation.x = t * TAU
		_blade.rotation.x = -t * TAU * 2.5
		_carriage.position.z = 0.06 - 0.16 * sin(t * PI), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_turning = false
		slices += 1
		_show())


func _give(player: Player) -> void:
	slices -= 1
	_show()
	var slice := Held.new("ham", "Slice of ham", Vector3(0.12, 0.01, 0.1))
	slice.mass = 0.02
	slice.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.18, -0.24, -0.5))
	var food := MeshInstance3D.new()
	food.mesh = _slice_mesh()
	slice.add_child(food)
	slice.verb = "Eat"
	slice.on_use = func(by: Player) -> void:
		Sounds.play(slice, "bite", Vector3.ZERO, -10.0)
		Captions.say(slice, "The ham is smoky and salty.")
		Hands.of(by).discard()
	Hands.of(player).take(slice)


func _slice_mesh() -> ArrayMesh:
	var mold := RestLarderMold.new()
	for one: Array in [[0.13, "#e6d2bd", 0.0], [0.115, "#c26a66", 0.0005]]:
		mold.add(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 0.02), Vector2(0, 0.02)]), null, 18), Transform3D(Basis.from_scale(Vector3(one[0], 0.06, float(one[0]) * 0.72)), Vector3(0, one[2], 0)), Color(String(one[1])))
	return mold.mesh(RestLarderMold.paint(0.45))


func _show() -> void:
	for old: Node in _pile.get_children():
		old.queue_free()
	for i: int in slices:
		part(_slice_mesh(), Vector3(0.006 * sin(i * 2.0), 0.003 * i, 0.012 * i - 0.03), _pile).rotation.y = 0.3 * sin(i * 3.0)
	_take.collision_layer = Interactable.LAYER if slices > 0 else 0


func capture() -> Dictionary:
	return {"slices": slices}


func restore(state: Dictionary) -> void:
	slices = clampi(int(state.get("slices", 0)), 0, MOST)
	_show()
