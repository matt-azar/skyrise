class_name SecurityRepairShelf
extends Prop
## The shelf where finished cameras wait to be hung again. It remembers the last
## dozen, and counts them all.

const GROUP := &"security_repair_shelf"
const PLACES := 12

## Each has a title and a color.
var finished: Array[Dictionary] = []
var count := 0

var _stands: Array[Node3D] = []
var _tags: Array[Label3D] = []
var _handles: Array[Interactable] = []
var _total: Label3D


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	for i: int in PLACES:
		var at := Vector3(-0.6 + (i % 4) * 0.4, 0.665 + (2 - i / 4) * 0.42, 0)
		_stands.append(pivot(at))
		var tag := words("", 0.024, at + Vector3(0, -0.025, 0.166), Color("1c2422"), "typed")
		tag.visibility_range_end = 4.0
		_tags.append(tag)
		_handles.append(handle("Look at the tag", Vector3(0.34, 0.26, 0.3), at + Vector3(0, 0.12, 0), func(_player: Player) -> void:
			var one := finished[i]
			Captions.say(self, "%s. %s" % [one.title, one.get("remark", "Mended.")])))
	_total = words("", 0.06, Vector3(0, 2.02, 0.176), Color("e8e0c6"), "sign")
	_show()


## Puts one more on the shelf. The oldest makes room.
func add(title: String, color: String, remark: String) -> void:
	finished.append({"title": title, "color": color, "remark": remark})
	while finished.size() > PLACES:
		finished.pop_front()
	count += 1
	_show()


func _show() -> void:
	for i: int in PLACES:
		for old: Node in _stands[i].get_children():
			_stands[i].remove_child(old)
			old.queue_free()
		var there := i < finished.size()
		_handles[i].enabled = there
		_tags[i].text = String(finished[i].title).left(26) if there else ""
		if there:
			_small_camera(_stands[i], String(finished[i].color))
	_total.text = "MENDED:  %d" % count


func _small_camera(at: Node3D, color: String) -> void:
	at.rotation.y = 0.5
	rounded(Vector3(0.13, 0.12, 0.27), 0.012, Vector3(0, 0.085, -0.01), color, at)
	rounded(Vector3(0.09, 0.02, 0.12), 0.005, Vector3(0, 0.0125, 0), "security_iron", at)
	var barrel := cylinder(0.036, 0.07, Vector3(0, 0.085, 0.155), "#15191a r0.35", at)
	barrel.rotation.x = PI / 2.0
	var glass := cylinder(0.027, 0.004, Vector3(0, 0.085, 0.191), "#203a4c r0.06 m0.5", at)
	glass.rotation.x = PI / 2.0
	Blocks.light_from_probes(at)


func capture() -> Dictionary:
	return {"finished": finished.duplicate(true), "count": count}


func restore(state: Dictionary) -> void:
	finished.assign(state.get("finished", []))
	count = int(state.get("count", finished.size()))
	_show()
