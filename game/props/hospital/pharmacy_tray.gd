class_name HospitalPharmacyTray
extends Held
## An enamel tray with up to six things from a crate. The one in front is the next to
## be put away, and using the tray turns it.

const MOST := 6
const SPOTS: Array[Vector3] = [Vector3(0, 0.012, 0.075), Vector3(0.125, 0.012, 0.055), Vector3(0.13, 0.012, -0.065), Vector3(0, 0.012, -0.075), Vector3(-0.13, 0.012, -0.065), Vector3(-0.125, 0.012, 0.055)]

var things: Array[String] = []

var _load: Node3D


func _init(with: Array[String] = []) -> void:
	super(&"hospital_pharmacy_tray", "Tray", Vector3(0.42, 0.24, 0.3))
	mass = 1.2
	pose = Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, -0.43, -0.62))
	verb = "Next one"
	on_use = func(player: Player) -> void:
		turn()
		Hands.of(player).describe()
	things = with
	var enamel := HospitalPharmacy.joined({
		"#ece9de r0.22": [[Blocks.rounded_mesh(Vector3(0.44, 0.012, 0.31), 0.005, "#ece9de r0.22"), Vector3(0, 0.006, 0)]],
		"#17307f r0.22": [[Shapes.tube(PackedVector3Array([Vector3(-0.215, 0.018, -0.15), Vector3(0.215, 0.018, -0.15), Vector3(0.215, 0.018, 0.15), Vector3(-0.215, 0.018, 0.15), Vector3(-0.215, 0.018, -0.15)]), 0.007, null, 6), Vector3.ZERO],
			[Shapes.tube(PackedVector3Array([Vector3(-0.215, 0.02, -0.06), Vector3(-0.26, 0.05, -0.05), Vector3(-0.26, 0.05, 0.05), Vector3(-0.215, 0.02, 0.06)]), 0.006, null, 6), Vector3.ZERO],
			[Shapes.tube(PackedVector3Array([Vector3(0.215, 0.02, -0.06), Vector3(0.26, 0.05, -0.05), Vector3(0.26, 0.05, 0.05), Vector3(0.215, 0.02, 0.06)]), 0.006, null, 6), Vector3.ZERO]],
	})
	var node := MeshInstance3D.new()
	node.mesh = enamel
	add_child(node)
	_show()


func add(thing: String, in_front := false) -> void:
	if in_front:
		things.push_front(thing)
	else:
		things.append(thing)
	_show()


func give_front() -> String:
	var front: String = things.pop_front()
	_show()
	return front


func turn() -> void:
	if things.size() > 1:
		things.append(things.pop_front() as String)
		_show()
		if is_inside_tree():
			Sounds.play(self, "hospital_pharmacy_set", Vector3.ZERO, -16.0, 1.4)


func _show() -> void:
	title = String(HospitalPharmacy.thing(things[0]).name) if not things.is_empty() else "Tray"
	verb = "Next one" if things.size() > 1 else ""
	if _load != null:
		remove_child(_load)
		_load.queue_free()
	_load = Node3D.new()
	add_child(_load)
	var glass := HospitalGlassware.new()
	_load.add_child(glass)
	for i: int in things.size():
		var it := HospitalPharmacy.thing(things[i])
		var where := Transform3D(Basis.from_scale(Vector3.ONE * (1.0 if i == 0 else 0.86)), SPOTS[i])
		glass.add(int(it.shape), where, HospitalPharmacy.color_of(things[i]), 0.35, 0.78, 2.0)
		HospitalGlassware.name_on(_load, int(it.shape), where, it.name)
	glass.finish()
	if is_inside_tree():
		Blocks.light_from_probes(_load)
