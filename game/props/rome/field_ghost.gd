class_name RomeFieldGhost
extends Prop
## If the ghost was seen in the camp, he keeps his word: "thou shalt see me at Philippi."
## A crimson mantle hangs in the dead tree by the rock, only when nobody saw it come. Walk up to
## it and it stays until you look away.

const HANGS := Vector3(0.0, 1.95, 0.0)
const NEAR := 3.2

var gone := false

var _mantle: MeshInstance3D
var _voice: Voice
var _next := 3.0
var _seen := false


func _ready() -> void:
	_mantle = RomeField.cloth(Vector2(0.62, 1.35), RomeField.Side.CAESAR, false, 0.2)
	_mantle.name = "Mantle"
	_mantle.position = HANGS
	_mantle.visible = false
	add_child(_mantle)
	# The bough it hangs from, back to the trunk.
	tube([Vector3(-0.42, 2.0, 0.0), Vector3(0.05, 1.985, 0.0), Vector3(0.34, 1.96, -0.03), Vector3(0.42, 1.8, -0.2), to_local(trunk())], 0.02, "#2c2119 r1")
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0))
	remember()


## Where the bough leaves the dead tree standing beside it.
func trunk() -> Vector3:
	var tree := get_parent().get_node_or_null(^"FieldRockTree") as Node3D
	return to_global(Vector3(0.3, 1.6, -0.35)) if tree == null else tree.global_position + Vector3.UP * 1.55


func capture() -> Dictionary:
	return {"gone": gone}


func restore(state: Dictionary) -> void:
	gone = bool(state.get("gone", false))


func is_here() -> bool:
	return _mantle.visible


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = 0.3
	var rome := Rome.of(self)
	if rome == null or gone or not bool(rome.memory.get("ghost", false)):
		return
	var watched := rome.is_watched(to_global(HANGS + Vector3(0, -0.6, 0.1)))
	if not _mantle.visible:
		if not watched:
			_mantle.visible = true
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if watched and player != null and player.global_position.distance_to(global_position) < NEAR + 1.0 and not _seen:
		_seen = true
		_voice.speak("rome_field_rock/hour")
	elif _seen and not watched and not _voice.is_speaking():
		_mantle.visible = false
		gone = true
