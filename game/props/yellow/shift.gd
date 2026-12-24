class_name YellowShift
extends Node3D
## Walls, columns and lights that stand somewhere else once nobody is looking.
##
## A panel fits a slot in a wall of the plan and leaves its other slots open as doorways.
## tools/floors/yellow_plan.py places the slots so that every region can be reached
## however the panels stand. The test walks that out for itself.

const HEIGHT := 2.7
const THICK := 0.2
const NEAR := 1.7 # Metres that a wall keeps from the player, seen or not.
const FAR := 26.0
const FIRST := 14.0 # Seconds on the floor before anything moves.
const EVERY := 4.0
const LOW := 1.1 # How tall a half wall is.

## The slot each panel stands in.
var stands: Dictionary[String, String] = {}
## The place each loose column or half wall stands at.
var rests: Dictionary[String, int] = {}
## How often anything has moved, for the props that care.
var moves := 0
var paused := false

var _bodies: Dictionary[String, StaticBody3D] = {}
var _until := FIRST
var _last_region := -1
var _behind := "" # The panel of a doorway the player has just come through.


func _ready() -> void:
	var plan := Yellow.plan()
	for panel: String in plan.panels:
		stands[panel] = plan.panels[panel][0]
		var body := _wall(panel, Vector3(float(plan.slot), HEIGHT, THICK))
		body.transform = slot_place(stands[panel])
	for id: String in plan.movers:
		var mover: Dictionary = plan.movers[id]
		rests[id] = 0
		_wall(id, Vector3(mover.size[0], LOW if mover.get("low", false) else HEIGHT, mover.size[1]))
		_bodies[id].transform = _rest(id, 0)


func _wall(id: String, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = id.to_pascal_case()
	add_child(body)
	Blocks.add_box(body, "Wall", size, Vector3.UP * size.y / 2.0, "yellow_wall")
	Blocks.add_mesh(body, "Base", Blocks.box_mesh(Vector3(size.x + (0.0 if size.x > 1.0 and size.y > 2.0 else 0.024), 0.09, size.z + 0.024), "yellow_base"), Vector3.UP * 0.045)
	if size.y < 2.0:
		Blocks.add_mesh(body, "Cap", Blocks.box_mesh(Vector3(size.x + 0.04, 0.03, size.z + 0.04), "yellow_trim"), Vector3.UP * (size.y + 0.014))
	Blocks.light_from_probes(body)
	_bodies[id] = body
	return body


static func slot_place(slot: String) -> Transform3D:
	var data: Dictionary = Yellow.plan().slots[slot]
	var turn := Basis(Vector3.UP, PI / 2.0) if data.along == "z" else Basis.IDENTITY
	return Transform3D(turn, Vector3(data.at[0], 0, data.at[1]))


func _rest(id: String, which: int) -> Transform3D:
	var at: Array = (Yellow.plan().movers[id].places as Array)[which]
	return Transform3D(Basis.IDENTITY, Vector3(at[0], 0, at[1]))


func body_of(id: String) -> StaticBody3D:
	return _bodies[id]


## Slots that are doorways now.
func open_slots() -> Array[String]:
	var open: Array[String] = []
	for slot: String in Yellow.plan().slots:
		if not stands.values().has(slot):
			open.append(slot)
	return open


## What stands on the plan because of this node: [rectangle, how much light it stops].
func blocks() -> Array[Array]:
	var made: Array[Array] = []
	for id: String in _bodies:
		var size := ((_bodies[id].get_node(^"WallShape") as CollisionShape3D).shape as BoxShape3D).size
		if absf(_bodies[id].basis.x.x) < 0.5:
			size = Vector3(size.z, size.y, size.x)
		var at := _bodies[id].position
		made.append([Rect2(at.x - size.x / 2.0, at.z - size.z / 2.0, size.x, size.z), 1.0 if size.y > 2.0 else 0.35])
	return made


## Moves a panel if neither end of the move can be seen and nobody is in the way.
func try_panel(panel: String, slot: String) -> bool:
	if stands.values().has(slot) or slot not in Yellow.plan().panels[panel]:
		return false
	if not _may(panel, slot_place(slot), Vector3(float(Yellow.plan().slot), HEIGHT, THICK)):
		return false
	put_panel(panel, slot)
	_moved(panel)
	return true


func try_mover(id: String, which: int) -> bool:
	var mover: Dictionary = Yellow.plan().movers[id]
	if which == rests[id] or not _may(id, _rest(id, which), Vector3(mover.size[0], HEIGHT, mover.size[1])):
		return false
	rests[id] = which
	_bodies[id].transform = _rest(id, which)
	_moved(id)
	return true


func try_light(index: int, which: int) -> bool:
	var yellow := get_parent() as Yellow
	var to := YellowLight._place(Yellow.plan().fixtures[index], which)
	var from := yellow.light.places[index]
	if to == from:
		return false
	for at: Vector3 in [from, to]:
		var turn := Basis(Vector3.UP, PI / 2.0) if at.z > 0.5 else Basis.IDENTITY
		if yellow.is_box_seen(global_transform * Transform3D(turn, Vector3(at.x, 2.45, at.y)), Vector3(1.2, 0.3, 0.6)):
			return false
	yellow.light.move(index, which)
	moves += 1
	return true


## Puts a panel somewhere without asking. For restoring and for tests.
func put_panel(panel: String, slot: String) -> void:
	stands[panel] = slot
	_bodies[panel].transform = slot_place(slot)


func put_mover(id: String, which: int) -> void:
	rests[id] = which
	_bodies[id].transform = _rest(id, which)


func capture() -> Dictionary:
	return {"stands": stands, "rests": rests, "moves": moves}


func restore(state: Dictionary) -> void:
	var saved: Dictionary = state.get("stands", {})
	var taken: Array = saved.values()
	var whole := saved.size() == stands.size()
	for panel: String in saved: # Only if the plan is still the one that was saved.
		whole = whole and Yellow.plan().panels.has(panel) and saved[panel] in Yellow.plan().panels[panel] and taken.count(saved[panel]) == 1
	if whole:
		for panel: String in saved:
			put_panel(panel, saved[panel])
	for id: String in state.get("rests", {}):
		var which := int(state.rests[id])
		if rests.has(id) and which < (Yellow.plan().movers[id].places as Array).size():
			put_mover(id, which)
	moves = int(state.get("moves", 0))


func _physics_process(delta: float) -> void:
	var yellow := get_parent() as Yellow
	if yellow.region != _last_region:
		_behind = _doorway_near(yellow.walker_at())
		_last_region = yellow.region
	_until -= delta
	if _until > 0.0 or paused:
		return
	_until = EVERY * randf_range(0.7, 1.4)
	step()


## Tries to move one thing. The doorway behind the player comes first.
func step() -> bool:
	if not _behind.is_empty():
		var panel := _panel_for(_behind)
		if not panel.is_empty() and randf() < 0.6 and try_panel(panel, _behind):
			_behind = ""
			return true
	var yellow := get_parent() as Yellow
	for attempt: int in 5:
		var pick := randf()
		if pick < 0.6:
			var panel: String = stands.keys().pick_random()
			if try_panel(panel, (Yellow.plan().panels[panel] as Array).pick_random()):
				return true
		elif pick < 0.75 and not rests.is_empty():
			var id: String = rests.keys().pick_random()
			if try_mover(id, randi() % (Yellow.plan().movers[id].places as Array).size()):
				return true
		else:
			var index := randi() % yellow.light.places.size()
			if try_light(index, randi() % (Yellow.plan().fixtures[index].places as Array).size()):
				return true
	return false


## A panel that could stand in an open slot.
func _panel_for(slot: String) -> String:
	for panel: String in Yellow.plan().panels:
		if slot in Yellow.plan().panels[panel] and stands[panel] != slot:
			return panel
	return ""


func _doorway_near(at: Vector2) -> String:
	for slot: String in open_slots():
		var place: Array = Yellow.plan().slots[slot].at
		if at.distance_to(Vector2(place[0], place[1])) < 1.3:
			return slot
	return ""


func _may(id: String, to: Transform3D, size: Vector3) -> bool:
	var yellow := get_parent() as Yellow
	var walker := yellow.player()
	if walker == null:
		return false
	var own: Array[RID] = [_bodies[id].get_rid()]
	for place: Transform3D in [_bodies[id].transform, to]:
		var apart := (place.affine_inverse() * to_local(walker.global_position)).abs() - size / 2.0
		var away := Vector2(maxf(apart.x, 0.0), maxf(apart.z, 0.0)).length()
		if away < NEAR or away > FAR or yellow.is_box_seen(global_transform * place, size, own):
			return false
	var reach := size.x / 2.0 + 0.5
	return not yellow.is_littered(Rect2(to.origin.x - reach, to.origin.z - reach, reach * 2.0, reach * 2.0))


func _moved(id: String) -> void:
	moves += 1
	var yellow := get_parent() as Yellow
	yellow.light.refresh(YellowLight.SLOWLY)
	yellow.tell(&"moved")
	if randf() < 0.5: # Something set down on carpet, a few rooms off.
		Sounds.play(_bodies[id], "yellow_settle", Vector3.UP * 0.2, -19.0, randf_range(0.85, 1.1))
