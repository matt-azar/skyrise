class_name MobyBowerLance
extends Prop
## Starbuck's lance, laid down for good, its point in a cork. Its butt is just
## the thing for a mother's back.

var _here := true
var _lance: Node3D
var _handle: Interactable


## A lance lying along -Z, butt first, with the origin a hand's length from the butt.
static func make() -> Node3D:
	var made := Node3D.new()
	for piece: Array in [
		[[Vector3(0, 0, -0.06), Vector3(0, 0, 0.7), Vector3(0, 0, 1.5)], 0.016, "#7a5a38 r0.7"],
		[[Vector3(0, 0, 1.45), Vector3(0, 0, 1.6)], 0.021, "#26282a r0.6 m0.6"],
		[[Vector3(0, 0, 1.6), Vector3(0, 0, 2.15)], 0.007, "#3a3d3f r0.55 m0.7"],
		[[Vector3(0, 0, 2.12), Vector3(0, 0, 2.24)], 0.026, "#a88d66 r0.95"],
		[[Vector3(0, 0, -0.10), Vector3(0, 0, 0.0)], 0.023, "#b7a277 r0.95"],
	]:
		var path: Array[Vector3] = []
		path.assign(piece[0])
		var node := MeshInstance3D.new()
		node.mesh = Shapes.tube(PackedVector3Array(path), piece[1], Blocks.material(piece[2]), 8)
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		made.add_child(node)
	return made


func _ready() -> void:
	_lance = pivot(Vector3(-1.05, 0.93, 0))
	_lance.rotation = Vector3(0, PI / 2.0, 0)
	_lance.add_child(make())
	_handle = handle("Take Starbuck’s lance", Vector3(2.3, 0.22, 0.25), Vector3(0, 0.95, 0), _swap)


func _swap(player: Player) -> void:
	if Hands.has(self, MobyBowerPool.LANCE):
		Hands.of(player).discard()
		_show(true)
		sound("moby_bower_rod", Vector3(0, 0.95, 0), -10.0, 0.7)
		return
	if not _here:
		return
	var held := Held.new(StringName(MobyBowerPool.LANCE), "Lance, corked", Vector3(0.06, 0.06, 2.0))
	held.add_child(make())
	held.pose = Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, -0.16), Vector3(0.26, -0.28, -0.75))
	held.tree_exited.connect(func() -> void:
		if is_inside_tree() and not is_queued_for_deletion():
			_look_for_it.call_deferred())
	Hands.of(player).take(held)
	_show(false)
	sound("moby_bower_rod", Vector3(0, 0.95, 0), -10.0, 0.8)
	Captions.say(self, "The point is corked. The other end is worn smooth with scratching.", 4.0)


func _show(here: bool) -> void:
	_here = here
	_lance.visible = here
	_handle.prompt = "Take Starbuck’s lance" if here else "Lay the lance down"


## If it was given up for good somewhere, it is back on its pegs.
func _look_for_it() -> void:
	if is_inside_tree() and not Hands.has(self, MobyBowerPool.LANCE) and get_tree().root.find_children("*", "Dropped", true, false).is_empty():
		_show(true)
