class_name DecorWall
extends Prop
## Something flat on a wall that the player can step up to. With several
## pictures, A and D go from one to the next.
##
## The prop's origin is on the floor, against the wall.

const VIEW := 45.0

## Each has `at`, `size` and `says`.
var items: Array[Dictionary] = []
var looking := 0

var _station: PropStation
var _step: Tween


## Call once `items` is filled.
func make_viewer(prompt: String) -> void:
	var area := AABB(items[0].at, Vector3.ZERO)
	for item: Dictionary in items:
		var half := Vector3(item.size.x, item.size.y, 0) / 2.0
		area = area.expand(Vector3(item.at) - half).expand(Vector3(item.at) + half)
	var middle := area.get_center()
	_station = station(prompt, "[A] [D]  Next picture" if items.size() > 1 else "",
			Vector3(area.size.x + 0.08, area.size.y + 0.08, 0.1), Vector3(middle.x, middle.y, 0.05), middle + Vector3.BACK, middle)
	_station.field_of_view = VIEW
	_station.event_name = &"item_read"
	_station.began.connect(_on_began)
	_station.pressed.connect(_on_pressed)


func look_at_item(i: int, at_once := false) -> void:
	looking = posmod(i, items.size())
	var item := items[looking]
	var size: Vector2 = item.size
	var tall := maxf(size.y, size.x / 1.7)
	var place := Vector3(item.at) + Vector3(0, 0, tall / 2.0 / tan(deg_to_rad(VIEW / 2.0)) * 1.12)
	if _step != null:
		_step.kill()
	if at_once:
		_station.view.global_position = to_global(place)
	else:
		_step = create_tween()
		_step.tween_property(_station.view, "global_position", to_global(place), 0.35).set_trans(Tween.TRANS_SINE)
	if not String(item.get("says", "")).is_empty():
		Captions.say(self, item.says)


## Starts at whichever picture the player was facing.
func _on_began() -> void:
	var eye := to_local(_station.player.camera.global_position)
	var ahead := global_basis.inverse() * -_station.player.camera.global_basis.z
	var spot := eye + ahead * (eye.z / maxf(-ahead.z, 0.05))
	var best := 0
	for i: int in items.size():
		if spot.distance_squared_to(items[i].at) < spot.distance_squared_to(items[best].at):
			best = i
	look_at_item(best, true)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		_station.leave()
	elif items.size() > 1 and event.is_action_pressed(&"right"):
		look_at_item(looking + 1)
	elif items.size() > 1 and event.is_action_pressed(&"left"):
		look_at_item(looking - 1)
