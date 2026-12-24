extends Prop
## A bottle of pale sherry, on a shelf that only the ladder reaches.

var is_here := true

var _handle: Interactable


func _ready() -> void:
	remember()
	part(preload("res://game/props/moby/library_glasses.gd").bottle(), Vector3.ZERO).name = "Bottle"
	_handle = handle("Take the bottle", Vector3(0.12, 0.28, 0.12), Vector3(0, 0.13, 0), _take)


func capture() -> Variant:
	return is_here


## It is back whenever the floor is left with it still in hand.
func restore(state: Variant) -> void:
	is_here = bool(state)
	visible = is_here
	_handle.enabled = is_here


func _take(player: Player) -> void:
	if player.camera.global_position.y - global_position.y < -0.85:
		Captions.say(self, "The bottle is too high to reach. There is a ladder.")
		return
	var held := Held.new(&"pale_sherry", "Pale sherry", Vector3(0.09, 0.27, 0.09))
	held.verb = "Read the label"
	held.on_use = func(_by: Player) -> void: Captions.say(held, "Pale sherry, for the Sub-Sub-Librarian.")
	held.pose = Transform3D(Basis.from_euler(Vector3(0.05, 0.2, -0.1)), Vector3(0.22, -0.36, -0.5))
	var mesh := MeshInstance3D.new()
	mesh.mesh = preload("res://game/props/moby/library_glasses.gd").bottle()
	held.add_child(mesh)
	Hands.of(player).take(held)
	sound("moby_library_ivory", Vector3.ZERO, -10.0, 1.3)
	restore(false)
