class_name MoonControlDeck
extends Prop
## A console. tools/moon/models/control_room.py makes its case and everything that
## stands still on it; this puts the working parts on its sloping panel, which is
## `panel`, with x to the right and y up it.

const PANEL_AT := Vector3(0, 0.93, -0.028)
const PANEL_LEAN := -0.72

var panel: Node3D
var net: MoonControl


func _ready() -> void:
	panel = pivot(PANEL_AT)
	panel.rotation.x = PANEL_LEAN
	_make()
	FloorManager.when_complete(func() -> void:
		net = MoonControl.of(self)
		if net != null:
			net.changed.connect(_on_changed)
			_on_changed(&""))


func _make() -> void:
	pass


## Something the room works has moved. An empty name means everything.
func _on_changed(_what: StringName) -> void:
	pass
