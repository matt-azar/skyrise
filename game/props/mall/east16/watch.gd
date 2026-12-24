extends Node3D
## A pocket watch. On level 16 it is right. Anywhere else it does its best.

const HOME := 16

var _hours: Node3D
var _minutes: Node3D
var _floors: FloorManager
var _lost := 0.0
var _drift := 0.0
var _wait := 0.0


static func make() -> Held:
	var held := Held.new(&"pocket_watch", "Pocket watch", Vector3(0.07, 0.02, 0.09))
	var works := (load("res://game/props/mall/east16/watch.gd") as GDScript).new() as Node3D
	works.name = "Works"
	held.add_child(works)
	shape(works)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.13, -0.13, -0.34))
	held.verb = "Look"
	held.on_use = works.look
	return held


static func shape(parent: Node3D) -> void:
	var body := MeshInstance3D.new()
	body.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.022, 0.001), Vector2(0.032, 0.006), Vector2(0.032, 0.011), Vector2(0.0285, 0.0135), Vector2(0.0275, 0.0125)]), Blocks.material("brass"), 32)
	parent.add_child(body)
	var stock := preload("res://game/props/mall/east16/stock.gd").new("clocks")
	stock.put("face_roman", Vector3(0.055, 0.055, 0.002), Vector3(0, 0.0118, 0), Basis(Vector3.RIGHT, -PI / 2), Color("#b8862f"))
	stock.done(parent, true)
	var ring := PackedVector3Array()
	for i: int in 13:
		ring.append(Vector3(cos(TAU * i / 12.0) * 0.009, 0.007, -0.041 + sin(TAU * i / 12.0) * 0.009))
	var loop_of_it := MeshInstance3D.new()
	loop_of_it.mesh = Shapes.tube(ring, 0.0017, Blocks.material("brass"), 6)
	parent.add_child(loop_of_it)
	for hand: Array in [["Hours", 0.013, 0.0022], ["Minutes", 0.021, 0.0014]]:
		var arm := Node3D.new()
		arm.name = hand[0]
		arm.position.y = 0.0134
		parent.add_child(arm)
		var bar := MeshInstance3D.new()
		bar.mesh = Blocks.box_mesh(Vector3(hand[2], 0.0006, hand[1]), "#1a1613 r0.4")
		bar.position.z = -float(hand[1]) / 2 + 0.002
		arm.add_child(bar)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not get_parent() is Held:
		return
	if right_here():
		_lost = lerpf(_lost, 0.0, 1.0 - exp(-2.0 * delta))
		if absf(_lost) < 1.0:
			_lost = 0.0
	else: # It wanders, hurries, thinks better of it.
		_wait -= delta
		if _wait < 0.0:
			_wait = randf_range(1.0, 4.0)
			_drift = randf_range(-900.0, 900.0)
		_lost += _drift * delta
	if _hours == null:
		_hours = get_node(^"Hours")
		_minutes = get_node(^"Minutes")
	var time := shows()
	_hours.rotation.y = -TAU * time / 43200.0
	_minutes.rotation.y = -TAU * fmod(time, 3600.0) / 3600.0


## Seconds since noon or midnight, by this watch.
func shows() -> float:
	var now := Time.get_time_dict_from_system()
	return fposmod(int(now.hour) * 3600 + int(now.minute) * 60 + int(now.second) + _lost, 43200.0)


func right_here() -> bool:
	if not is_instance_valid(_floors):
		var found := get_tree().root.find_children("*", "FloorManager", true, false)
		_floors = found[0] as FloorManager if not found.is_empty() else null
	return _floors != null and _floors.level == HOME


func look(by: Player) -> void:
	var time := int(shows())
	var hour := time / 3600
	Sounds.play(by.camera, "mall_tick", Vector3(0, -0.1, -0.3), -14.0, 1.5)
	Captions.say(by, "%d:%02d. %s" % [hour if hour > 0 else 12, time / 60 % 60, "Exactly right." if right_here() and absf(_lost) < 30.0 else "It isn't. It wants to go back to 16."])
