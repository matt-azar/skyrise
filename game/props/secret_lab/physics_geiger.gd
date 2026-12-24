class_name LabPhysicsGeiger
extends Held
## A Geiger counter that really counts: each click is by chance, more often near
## something hot. Near Sample 9 at work it goes quiet, which it should not.

const HOT := &"lab_physics_hot" ## Nodes that count, with an optional `heat` in their metadata.
const BACKGROUND := 0.45 # Clicks a second, anywhere.

var is_on := true
var rate := BACKGROUND

var _needle: Node3D
var _shown := 0.0


func _init() -> void:
	super(&"lab_physics_geiger", "Geiger counter", Vector3(0.12, 0.16, 0.24))
	verb = "Switch off"
	pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.25, 0)), Vector3(0.26, -0.34, -0.55))
	mass = 2.0
	on_use = func(_by: Player) -> void:
		is_on = not is_on
		verb = "Switch off" if is_on else "Switch on"
		Sounds.play(self, "lab_physics_knob", Vector3.ZERO, -10.0)
		var hands := get_parent() as Hands
		if hands != null:
			hands.describe()


func _ready() -> void:
	if _needle != null:
		return
	LabPhysicsKit.piece(self, "lab_physics_counter")
	var helper := Prop.new() # Only makes the dial's parts.
	helper.collision_layer = 0
	helper.collision_mask = 0
	add_child(helper)
	var top := helper.pivot(Vector3(0, 0.117, 0.045))
	top.rotation.x = -PI / 2.0
	_needle = LabPhysicsKit.dial(helper, "counts", 0.044, Vector3.ZERO, top, true)


func _process(delta: float) -> void:
	rate = _measure() if is_on else 0.0
	if randf() < rate * delta:
		Sounds.play(self, "lab_physics_count", Vector3.ZERO, -12.0, randf_range(0.95, 1.05))
	_shown = lerpf(_shown, rate, 1.0 - exp(-delta * 2.0))
	LabPhysicsKit.point(_needle, _shown / 16.0)


func _measure() -> float:
	var sum := BACKGROUND
	for node: Node in get_tree().get_nodes_in_group(HOT):
		var away := global_position.distance_to((node as Node3D).global_position)
		var cell := node as LabPhysicsCell
		if cell != null:
			away = global_position.distance_to(cell.to_global(LabPhysicsCell.SAMPLE))
			sum *= 1.0 - clampf(cell.power / 40.0, 0.0, 1.0) * clampf(3.6 - away * 0.6, 0.0, 1.0)
			sum += 2.5 / maxf(away * away, 0.3) * maxf(1.0 - cell.power / 20.0, 0.0)
		else:
			sum += float(node.get_meta(&"heat", 1.0)) / maxf(away * away, 0.06)
	return minf(sum, 15.0)
