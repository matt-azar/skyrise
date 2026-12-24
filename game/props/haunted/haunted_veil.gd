class_name HauntedVeil
extends Node
## Keeps something out of sight until the spirit lantern shines near it:
## writing on a wall, a hidden handle, a ghost. Add with HauntedVeil.over(node).
##
## Meshes, Label3Ds and ghosts under the node fade in and out, and lights go on and
## off. Interactables under it only work while it can be seen.

## The first time it is fully seen since the floor loaded.
signal seen

const REACH := 4.2 ## Where the lantern's light starts to show things, in meters.
const CLEAR := 2.6 ## Where it shows them fully.

## 0 is hidden and 1 is plain to see.
var amount := 0.0
## Set this to show it without a lantern.
var forced := false

var _over: Node3D
var _reach := REACH
var _was_seen := false
var _parts: Array[Node] = []


## Call this once the node has all its parts.
static func over(node: Node3D, reach := REACH) -> HauntedVeil:
	var veil := HauntedVeil.new()
	veil.name = "Veil"
	veil._over = node
	veil._reach = reach
	node.add_child(veil)
	return veil


func _ready() -> void:
	_parts = _over.find_children("*", "GeometryInstance3D", true, false) + _over.find_children("*", "Interactable", true, false) \
			+ _over.find_children("*", "Light3D", true, false)
	if _over is GeometryInstance3D:
		_parts.append(_over)
	for i: int in _parts.size(): # A ghost fades as one.
		if _parts[i].get_parent() is HauntedGhost:
			_parts[i] = _parts[i].get_parent()
	_show(0.0)


func _process(delta: float) -> void:
	var wanted := 1.0 if forced else HauntedLantern.shining_on(self, _over.global_position, _reach)
	if is_equal_approx(wanted, amount):
		return
	_show(move_toward(amount, wanted, delta * 2.0))
	if amount > 0.9 and not _was_seen:
		_was_seen = true
		seen.emit()


func _show(now: float) -> void:
	amount = now
	for part: Node in _parts:
		if not is_instance_valid(part):
			continue
		if part is HauntedGhost:
			(part as HauntedGhost).revealed = now
		elif part is Light3D:
			(part as Light3D).visible = now > 0.3
		elif part is Interactable:
			(part as Interactable).enabled = now > 0.5
			(part as Interactable).collision_layer = Interactable.LAYER if now > 0.5 else 0
		elif part is Label3D:
			(part as Label3D).modulate.a = now
			(part as Label3D).outline_modulate.a = now
			(part as Label3D).visible = now > 0.01
		else:
			(part as GeometryInstance3D).transparency = 1.0 - now
			(part as GeometryInstance3D).visible = now > 0.01
