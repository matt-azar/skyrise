class_name MoonControlDeck
extends Prop
## A console. Its shape is in the floor's data; this puts the working parts on
## its sloping panel, which is `panel`, with x to the right and y up it.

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


## A plate under a group of parts, with its name.
func plate(words_on_it: String, at: Vector2, size: Vector2) -> void:
	rounded(Vector3(size.x, size.y, 0.006), 0.002, Vector3(at.x, at.y, 0.003), "#2f3a35 r0.55", panel)
	words(words_on_it, 0.018, Vector3(at.x, at.y + size.y / 2.0 - 0.018, 0.008), Color("b9c7bb"), "sign_light", panel)


func _make() -> void:
	pass


## Something the room works has moved. An empty name means everything.
func _on_changed(_what: StringName) -> void:
	pass
