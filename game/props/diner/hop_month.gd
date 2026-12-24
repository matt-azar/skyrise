class_name DinerHopMonth
extends Prop
## The chalkboard "Carhop of the month". It has always been June. After enough trays,
## and once nobody looks, it is somebody else.

const TRAYS := 5

var _name: Label3D
var _under: Label3D
var _is_you := false
var _waiting := false


func _ready() -> void:
	remember()
	var chalk := Color("e9e6da")
	words("Carhop\nof the month", 0.066, Vector3(0, 0.22, 0.018), chalk, "hand").line_spacing = -16.0
	words("★", 0.05, Vector3(0, 0.095, 0.018), Color("f3cf6b"), "sign")
	_name = words("", 0.13, Vector3(0, -0.01, 0.018), Color("8fe0d8"), "hand")
	_under = words("", 0.04, Vector3(0, -0.165, 0.018), chalk, "hand")
	_under.line_spacing = -10.0
	for label: Node in find_children("*", "Label3D", false, false):
		(label as Label3D).visibility_range_end = 12.0
	FloorManager.when_complete(func() -> void:
		var diner := Diner.of(self)
		if diner != null:
			diner.changed.connect(_look)
		_look())
	_show()


func _look() -> void:
	if _is_you or _waiting or DinerHop.count(self, "trays") < TRAYS:
		return
	_waiting = true
	Diner.when_unseen(self, Vector3.ZERO, func() -> void:
		_waiting = false
		_is_you = true
		_show())


func _show() -> void:
	_name.text = "You" if _is_you else "June"
	_under.text = "June says about time" if _is_you else "again (and Sept.,\nand August, and...)"


func capture() -> Variant:
	return _is_you


func restore(state: Variant) -> void:
	_is_you = bool(state)
	_show()
