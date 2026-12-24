class_name RomeCapitolMantle
extends Prop
## Caesar's crimson mantle: folded on the chair, worn by whoever sits there, or fallen
## at Pompey's foot with nobody in it. Taking it up puts the room back for another day.

enum { FOLDED, WORN, FALLEN }

const CHAIR := Vector3(-1.72, 0.565, 0.1) # From this prop to the chair's seat.
const HOLES := 23
const DYE := Color(0.5, 0.42, 0.44)

var where := FOLDED

var _folded: MeshInstance3D
var _fallen: MeshInstance3D
var _take: Interactable


func _ready() -> void:
	_folded = part(RomeCapitol.dyed(RomeCapitol.cloth("mantle_folded"), DYE), CHAIR)
	_fallen = part(RomeCapitol.dyed(RomeCapitol.cloth("mantle"), DYE), Vector3(0, 0.004, 0))
	_fallen.rotation.y = 0.5
	_fallen.add_child(_holes())
	_take = handle("Take up the mantle", Vector3(1.3, 0.3, 1.1), Vector3(0, 0.12, 0), func(_player: Player) -> void:
		sound("rome_capitol_cloth")
		Captions.say(self, "Three and twenty holes. You fold it so that they don't show.", 4.5)
		lay(FOLDED))
	remember()
	lay(where)


func lay(now: int) -> void:
	where = now
	_folded.visible = where == FOLDED
	_fallen.visible = where == FALLEN
	RomeCapitol.allow(_take, where == FALLEN)
	if where == FOLDED:
		var blades := RomeCapitol.other(self, "CapitolBlades") as RomeCapitolBlades
		if blades != null:
			blades.clear_away()


func capture() -> Dictionary:
	return {"where": where}


func restore(state: Dictionary) -> void:
	var saved := int(state.get("where", where))
	lay(FOLDED if saved == WORN else saved)


## Small dark slits, wherever the cloth faces up.
func _holes() -> MultiMeshInstance3D:
	var arrays := _fallen.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var dice := RandomNumberGenerator.new()
	dice.seed = 44
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var slit := PlaneMesh.new()
	slit.size = Vector2(0.007, 0.036)
	slit.material = Blocks.material("#0c0203 r1")
	many.mesh = slit
	many.instance_count = HOLES
	for i: int in HOLES:
		var k := dice.randi_range(0, points.size() - 1)
		while normals[k].y < 0.85 or Vector2(points[k].x, points[k].z).length() > 0.6:
			k = dice.randi_range(0, points.size() - 1)
		var up := normals[k]
		var along := up.cross(Vector3(cos(i * 2.4), 0, sin(i * 2.4))).normalized()
		many.set_instance_transform(i, Transform3D(Basis(along.cross(up).normalized() * -1.0, up, along), points[k] + up * 0.004))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node
