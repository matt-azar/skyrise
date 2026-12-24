class_name Yellow
extends Prop
## The thirteenth floor as a whole: its plan, its light, its hum, and what moves when
## nobody is looking. One of these stands on the floor, and props find it with `of`.

const GROUP := &"yellow_floor"
const PLAN := "res://data/yellow/plan.json"
const QUIET := Rect2(14.7, -14.8, 5.1, 5.7)
const LOOP := Rect2(-12.0, -14.9, 24.0, 3.0)
const EYES := 1.67

## Something that other props want to hear about, such as &"tape" or &"phone".
signal news(what: StringName)

static var _plan: Dictionary = {}

var light: YellowLight
var shift: YellowShift
var hum: YellowHum
var corridor: YellowLoop
var marks: YellowMarks
## Shared by the props and saved: "heat", "sample" and so on.
var memory: Dictionary = {}
## Regions of the plan that the player has walked in, in order.
var visited: Array[int] = []
var region := -1


static func of(node: Node) -> Yellow:
	return node.get_tree().get_first_node_in_group(GROUP) as Yellow


static func plan() -> Dictionary:
	if _plan.is_empty():
		_plan = Building.read_json(PLAN)
	return _plan


func _init() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	light = YellowLight.new()
	light.name = "Light"
	add_child(light)
	shift = YellowShift.new()
	shift.name = "Shift"
	add_child(shift)
	marks = YellowMarks.new()
	marks.name = "Marks"
	add_child(marks)
	corridor = YellowLoop.new()
	corridor.name = "Corridor"
	add_child(corridor)
	hum = YellowHum.new()
	hum.name = "Hum"
	add_child(hum)
	light.show_now()
	FloorManager.when_complete(_paint)


func _paint() -> void:
	var floors := FloorManager.containing(self)
	if floors != null and floors.floor_root != null:
		YellowLook.convert_all(floors.floor_root.get_node(^"Generated/Props"))


func _physics_process(_delta: float) -> void:
	var walker := player()
	if walker == null:
		return
	var here := region_at(walker.global_position)
	if here != region:
		region = here
		if here >= 0 and not visited.has(here):
			visited.append(here)


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## Where the player is on the plan.
func walker_at() -> Vector2:
	var walker := player()
	return Vector2(walker.global_position.x, walker.global_position.z) if walker != null else Vector2.INF


## The region of the plan under a point, or -1. Moving walls never change regions.
static func region_at(point: Vector3) -> int:
	var rows: Array = plan().places
	var column := floori((point.x + 20.0) * 2.0)
	var row := floori((point.z + 15.0) * 2.0)
	if row < 0 or row >= rows.size() or column < 0 or column >= (rows[row] as String).length():
		return -1
	var letter := (rows[row] as String).unicode_at(column) - 65
	return letter if letter >= 0 else -1


## Whether the player could see a point just now. `own` are bodies to look through.
func is_seen(point: Vector3, own: Array[RID] = []) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1, own)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.06


## The same for an upright box standing on the floor, whichever way it is turned.
func is_box_seen(at: Transform3D, size: Vector3, own: Array[RID] = []) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var across := maxi(ceili(size.x / 0.35), 2)
	var up := maxi(ceili(size.y / 0.6), 2)
	for side: float in [-1.0, 1.0]:
		for i: int in across + 1:
			for j: int in up + 1:
				var point := Vector3((float(i) / across - 0.5) * (size.x - 0.06), 0.05 + float(j) / up * (size.y - 0.1),
						side * (size.z / 2.0 + 0.02))
				if is_seen(at * point, own):
					return true
	return false


## Whether something the player left lies in a rectangle of the plan.
func is_littered(where: Rect2) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"yellow_left") + _dropped():
		var at := (node as Node3D).global_position
		if where.has_point(Vector2(at.x, at.z)):
			return true
	return false


func _dropped() -> Array[Node]:
	var floors := FloorManager.containing(self)
	return floors.floor_root.find_children("Dropped*", "RigidBody3D", false, false) if floors != null and floors.floor_root != null else []


func tell(what: StringName) -> void:
	news.emit(what)


func capture() -> Variant:
	return {"memory": memory, "visited": visited, "shift": shift.capture(), "light": light.capture(), "marks": marks.capture()}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	memory = saved.get("memory", {})
	visited.assign((saved.get("visited", []) as Array).map(func(one: Variant) -> int: return int(one)))
	shift.restore(saved.get("shift", {}))
	light.restore(saved.get("light", {}))
	marks.restore(saved.get("marks", []))
	light.show_now()
	tell(&"restored")
