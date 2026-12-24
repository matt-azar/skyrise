extends Prop
## Pull it and every fire bell on the floor rings and flashes. Pull it again, or
## wait half a minute, and it stops. Without a bell on the floor it rings itself.

const SECONDS := 30.0

var ringing := false

var _left := 0.0
var _lever: Node3D
var _handle: Interactable
var _bells: Array[Node] = []


func _ready() -> void:
	_lever = find_child("fire_alarm_lever", true, false) as Node3D
	for mesh: Node in find_children("*", "MeshInstance3D", true, false):
		if mesh == _lever:
			(mesh as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_handle = handle("Pull fire alarm", Vector3(0.14, 0.18, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void: pull())
	set_process(false)


func pull() -> void:
	sound("alarm_lever", Vector3.ZERO, -4.0)
	var swing := create_tween()
	swing.tween_property(_lever, "rotation:x", 0.75, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if ringing:
		swing.tween_property(_lever, "rotation:x", 0.0, 0.2)
	_set_ringing(not ringing)


func _set_ringing(now: bool) -> void:
	ringing = now
	_left = SECONDS
	_handle.prompt = "Stop fire alarm" if now else "Pull fire alarm"
	set_process(now)
	if now and _bells.is_empty():
		_bells = _find_bells()
	for bell: Node in _bells:
		bell.call(&"ring", now)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_set_ringing(false)
		sound("alarm_lever", Vector3.ZERO, -10.0, 1.2)
		create_tween().tween_property(_lever, "rotation:x", 0.0, 0.2)


func _find_bells() -> Array[Node]:
	var floors := FloorManager.containing(self)
	var found: Array[Node] = []
	for bell: Node in get_tree().get_nodes_in_group(&"fire_bell"):
		if floors != null and floors.is_ancestor_of(bell):
			found.append(bell)
	if found.is_empty():
		var own := (load("res://game/props/lobby/fire_bell.gd") as GDScript).new() as Prop
		own.set(&"hidden_bell", true)
		add_child(own)
		found.append(own)
	return found
