extends Prop
## A chain with no book on it, and the tag that says who has it.

var _links: Node3D
var _read := 0


func _ready() -> void:
	_links = pivot(Vector3(0.1, 0.24, -0.15))
	var path := PackedVector3Array()
	for i: int in 13:
		var t := i / 12.0
		path.append(Vector3(sin(t * 9.0) * 0.02 * t - 0.1 * maxf(t - 0.6, 0.0), -minf(t * 0.42, 0.24 + (t - 0.57) * 0.1), 0.015 + maxf(t - 0.55, 0.0) * 0.4))
	part(Shapes.tube(path, 0.005, Blocks.material("#25272a r0.55 m0.7"), 5), Vector3.ZERO, _links)
	var tag := pivot(Vector3(0.0, 0.028, 0.06))
	tag.rotation.x = deg_to_rad(24.0)
	tag.rotation.y = 0.12
	box(Vector3(0.19, 0.002, 0.11), Vector3.ZERO, "#dccfae r0.9", tag)
	var note := words("LENT\nA. Quill, 4 March\n“back Tuesday”", 0.026, Vector3(0, 0.0025, 0), Color("25356b"), "hand", tag)
	note.rotation.x = -PI / 2.0
	handle("Read the tag", Vector3(0.34, 0.34, 0.3), Vector3(0.02, 0.14, -0.02), func(_player: Player) -> void:
		var said: Array = CathedralSchoolKit.words().gone
		Captions.say(self, said[_read % said.size()], 5.0)
		_read += 1
		sound("cathedral_school_chain", _links.position, -6.0)
		var tween := create_tween()
		for way: float in [0.12, -0.09, 0.05, 0.0]:
			tween.tween_property(_links, "rotation:z", way, 0.16).set_trans(Tween.TRANS_SINE))
