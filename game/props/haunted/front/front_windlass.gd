class_name HauntedFrontWindlass
extends Prop
## The crank in the gallery that lets the chandelier down and winds it up.

var _crank: Node3D
var _use: Interactable
var _busy := false


func _ready() -> void:
	_crank = pivot(Vector3(0.13, 0.95, 0))
	cylinder(0.012, 0.09, Vector3(0.03, 0, 0), "haunted_iron", _crank).rotation.z = PI / 2.0
	box(Vector3(0.014, 0.17, 0.024), Vector3(0.075, 0.07, 0), "haunted_iron", _crank)
	cylinder(0.014, 0.09, Vector3(0.12, 0.145, 0), "haunted_wood", _crank).rotation.z = PI / 2.0
	_use = handle("Lower the chandelier", Vector3(0.5, 0.5, 0.36), Vector3(0.05, 0.98, 0), func(_by: Player) -> void: turn())


func turn() -> void:
	var chandelier := get_tree().get_first_node_in_group(HauntedFrontChandelier.GROUP) as HauntedFrontChandelier
	if chandelier == null or _busy:
		return
	_busy = true
	var down := not chandelier.is_low
	chandelier.lower(down)
	sound("haunted_front_windlass", Vector3(0, 0.95, 0), -7.0)
	var tween := create_tween()
	tween.tween_property(_crank, ^"rotation:x", _crank.rotation.x + (TAU if down else -TAU) * 4.0, 2.4)
	tween.tween_callback(func() -> void:
		_busy = false
		_use.prompt = "Raise the chandelier" if down else "Lower the chandelier")
	if down:
		Captions.say(self, "The chandelier is down in the hall.")
