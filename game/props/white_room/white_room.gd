class_name WhiteRoom
extends Node
## What the parts of the white room share: how old the room has become, and news
## that one part has for another. It lives in floors/white_room/floor.tscn.
##
## The room has four ages. Doing something in one brings the next, but the room
## only changes where nobody is looking. Every part works at every age.
##   ARRIVED  just made, and the capsule stands on the floor
##   DINNER   the table is laid, for someone older
##   ABED     the bed has been slept in for a long time
##   SLAB     the black slab stands at the foot of the bed
## Reaching for the slab from the bed clears the floor, and it begins again.

enum { ARRIVED, DINNER, ABED, SLAB }

## The room became this old. Wait until nobody looks before showing it.
signal aged(age: int)
## Something happened that other parts may care about, such as "washed" {}.
signal news(what: StringName, about: Dictionary)
signal restored
signal stars_changed(amount: float)

const GROUP := &"white_room"
const FLOOR := "res://data/floors/white_room.json"
const DOOR := "#dfe4dc r0.45"
const DARK := 0.12 # The exposure under the stars.
const STAR_SECONDS := 9.0
const DIMMEST := 0.4 # How far the lit floor can be turned down and up.
const BRIGHTEST := 1.3

var age := ARRIVED
## How many times the room has begun again.
var lives := 0
## Anything the parts want to keep. It is filled in before `restored`.
var memory: Dictionary = {}
var is_restored := false
var stars := 0.0
## How bright the lit floor is, set at the makers' console. 1 is as it was made.
var glow := 1.0

var _rooms: Array = []
var _panels: ShaderMaterial
var _air: Environment
var _exposure := 1.0
var _tween: Tween


## The white room a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> WhiteRoom:
	return node.get_tree().get_first_node_in_group(GROUP) as WhiteRoom if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	_rooms = Building.read_json(FLOOR).rooms
	_panels = Blocks.material("white_room_floor") as ShaderMaterial
	_paint_doors()
	_show_stars(0.0)
	FloorManager.when_complete(_start)


func _start() -> void:
	if not is_restored: # Nothing was saved yet.
		is_restored = true
		_show_light(true)
		restored.emit()


func _exit_tree() -> void:
	_show_stars(0.0) # The sky and the panels outlive this floor.
	_panels.set_shader_parameter(&"warmth", 0.0)
	set_glow(1.0)


func capture() -> Variant:
	return {"age": age, "lives": lives, "memory": memory}


func restore(state: Variant) -> void:
	age = clampi(int(state.age), ARRIVED, SLAB)
	lives = int(state.lives)
	memory = (state.memory as Dictionary).duplicate(true)
	is_restored = true
	_show_light(true)
	restored.emit()
	aged.emit(age)


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


## Brings the next age, if the room is not that old yet.
func grow(to: int) -> void:
	if to > age:
		set_age(to)


func set_age(to: int) -> void:
	if to == age:
		return
	age = clampi(to, ARRIVED, SLAB)
	Facts.put("white_room_age", age)
	_show_light(false)
	aged.emit(age)


## Turns the lit floor up or down, within what the eyes can take.
func set_glow(to: float) -> void:
	glow = clampf(to, DIMMEST, BRIGHTEST)
	_panels.set_shader_parameter(&"glow", glow)


## The floor clears, and then the room is new.
func begin_again() -> void:
	if _tween != null and _tween.is_running():
		return
	tell(&"stars")
	_tween = create_tween()
	_tween.tween_method(_show_stars, 0.0, 1.0, STAR_SECONDS)
	_tween.tween_callback(func() -> void:
		lives += 1
		Facts.put("white_room_lives", lives)
		set_age(ARRIVED))
	_tween.tween_interval(26.0)
	_tween.tween_method(_show_stars, 1.0, 0.0, STAR_SECONDS)
	_tween.tween_callback(func() -> void: tell(&"began_again"))


## Calls `action` once, as soon as nobody could see `at`, a point from the prop.
func when_unseen(prop: Node3D, at: Vector3, action: Callable, tell_apart := 0.0) -> void:
	while prop.is_inside_tree():
		if not is_watched(prop.to_global(at)) and _distance(prop.to_global(at)) >= tell_apart:
			action.call()
			return
		await get_tree().create_timer(0.3, false).timeout


## True if the player could see a change at this point.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var from := camera.global_position
	for pane: int in 3:
		var hit := camera.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, point, 1))
		if hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8:
			return true
		if not _is_glass(hit):
			return false
		from = (hit.position as Vector3) + (point - from).normalized() * 0.06 # On through the window.
	return false


func _is_glass(hit: Dictionary) -> bool:
	var body := hit.collider as CollisionObject3D
	var shape := body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) as Node if body != null else null
	return shape != null and String(shape.name).ends_with("GlassShape")


## The id in data/floors/white_room.json of the room the player is in, such as
## "suite" or "gallery". Empty in the elevator.
func player_place() -> String:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return ""
	var at := (get_parent() as Node3D).to_local(player.global_position)
	for room: Dictionary in _rooms:
		if Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).has_point(Vector2(at.x, at.z)):
			return room.id
	return ""


func _distance(from: Vector3) -> float:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player.global_position.distance_to(from) if player != null else INF


## The light yellows with age.
func _show_light(instant: bool) -> void:
	var warmth: float = [0.0, 0.2, 0.62, 0.8][age]
	if instant:
		_panels.set_shader_parameter(&"warmth", warmth)
	else:
		create_tween().tween_property(_panels, "shader_parameter/warmth", warmth, 12.0)


## Darkens everything but the floor, whether or not the light is baked.
func _show_stars(amount: float) -> void:
	stars = amount
	_panels.set_shader_parameter(&"stars", amount)
	if _air == null and is_inside_tree():
		_air = get_viewport().find_world_3d().environment
		if _air != null:
			_exposure = _air.tonemap_exposure
	if _air != null:
		_air.tonemap_exposure = _exposure * lerpf(1.0, DARK, smoothstep(0.0, 0.8, amount))
	stars_changed.emit(amount)


## The doors here are painted, not wood.
func _paint_doors() -> void:
	for node: Node in get_parent().find_children("*", "Door", true, false):
		for leaf: Node in node.find_children("Leaf", "MeshInstance3D", true, false):
			(leaf as MeshInstance3D).material_override = Blocks.material(DOOR)
