class_name Lull
extends Node
## What the parts of the jazz club share: the night's list of things done, whether the
## club is hiding from a raid, long-lived state, and news that one part has for another.
## It lives in floors/jazz_club/floor.tscn.
##
## Nobody is here. The band went on a break at 1:47 and has not come back. Keep long-lived
## state in `memory`, which is saved. It is filled in after every prop's _ready, so wait
## for `restored` before relying on it.

## Something happened that other parts may care about, such as "order" {"table": 4}.
signal news(what: StringName, about: Dictionary)
signal restored
## Something was chalked on the board in the band room.
signal marked(id: String)
## The raid lever was thrown, or put back. The lights are out while this is sent, so
## whatever changes in answer to it must change at once.
signal raided(hiding: bool)

const GROUP := &"jazz_club"
const FLOOR := "res://data/floors/jazz_club.json"
const DARK := 1.6 # Seconds the lights stay out when the lever is thrown.
## What a night at the Lull can hold, by id, as chalked on the board in the band room.
const NIGHT: Dictionary[String, String] = {
	"password": "Got past the door",
	"hat": "Checked a hat",
	"drink": "Mixed a drink",
	"tables": "Served the tables",
	"raid": "Hid from a raid",
	"gin": "Made gin",
	"sat_in": "Sat in with the band",
	"solo": "Took a solo",
	"every_chair": "Played every chair",
	"song": "Sang a song",
	"tap": "Traded fours",
	"spot": "Ran the spotlight",
	"riff": "Wrote a tune",
	"record": "Cut a record",
	"picture": "Took a picture",
	"breakfast": "Chicken and waffles",
	"cat": "Found the cat",
	"ledger": "Read the books",
}

var memory: Dictionary = {}
var is_restored := false
var hiding := false

var _rooms: Array = []
var _throwing := false


## The club a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> Lull:
	return node.get_tree().get_first_node_in_group(GROUP) as Lull if node.is_inside_tree() else null


## Chalks something on the band room's board once the player has done it. `id` is a key of NIGHT.
static func mark(from: Node, id: String) -> void:
	var club := of(from)
	if club == null:
		return
	if not NIGHT.has(id):
		push_error("The board has no line for " + id)
		return
	if club.has_marked(id):
		return
	(club.memory.get_or_add("night", {}) as Dictionary)[id] = true
	Facts.put("jazz_club_night", club.count_marked())
	club.marked.emit(id)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	_rooms = Building.read_json(FLOOR).rooms
	FloorManager.when_complete(_start)


func _start() -> void:
	if not is_restored: # Nothing was saved yet.
		is_restored = true
		restored.emit()


func capture() -> Variant:
	memory["hiding"] = hiding
	return memory


func restore(state: Variant) -> void:
	memory = (state as Dictionary).duplicate(true)
	is_restored = true
	restored.emit()
	if bool(memory.get("hiding", false)) != hiding:
		hiding = not hiding
		raided.emit(hiding)


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


func has_marked(id: String) -> bool:
	return (memory.get("night", {}) as Dictionary).has(id)


func count_marked() -> int:
	return (memory.get("night", {}) as Dictionary).size()


## Hides the club from a raid, or brings it back. The lights go out, everything that
## listens to `raided` changes in the dark, and they come up again.
func throw_lever() -> void:
	if _throwing:
		return
	_throwing = true
	var cover := CanvasLayer.new()
	cover.layer = 5
	var black := ColorRect.new()
	black.color = Color.TRANSPARENT
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(black)
	add_child(cover)
	var tween := create_tween()
	tween.tween_property(black, "color", Color.BLACK, 0.15)
	tween.tween_interval(0.1)
	tween.tween_callback(func() -> void:
		hiding = not hiding
		raided.emit(hiding))
	tween.tween_interval(DARK)
	tween.tween_property(black, "color", Color.TRANSPARENT, 0.9)
	await tween.finished
	cover.queue_free()
	_throwing = false


## The id of the room the player is in, from data/floors/jazz_club.json, or "".
func player_place() -> String:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return ""
	var at := (get_parent() as Node3D).to_local(player.global_position)
	for room: Dictionary in _rooms:
		if Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).has_point(Vector2(at.x, at.z)):
			return room.id
	return ""


## True if the player could see a change at this point.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


## Calls `action` once, as soon as nobody could see `at`, a point from the prop.
func when_unseen(prop: Node3D, at: Vector3, action: Callable) -> void:
	while is_instance_valid(prop) and prop.is_inside_tree():
		if not is_watched(prop.to_global(at)):
			action.call()
			return
		await get_tree().create_timer(0.3, false).timeout
