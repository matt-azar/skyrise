class_name HotelRelays
extends Prop
## A bay of relays. They clatter whenever a call is put through anywhere.

## Which bay this is, so that they do not all move together.
@export var bay := 0

var _arms: Array[Node3D] = []


func _ready() -> void:
	for i: int in 5:
		var arm := pivot(Vector3(-0.3 + ((i * 3 + bay) % 5) * 0.15, 0.62 + i * 0.28, 0.115))
		box(Vector3(0.05, 0.012, 0.03), Vector3(0, 0, 0.014), "hotel_gold", arm)
		_arms.append(arm)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.news.connect(_on_news)


func _on_news(what: StringName, about: Dictionary) -> void:
	if not what in [&"call", &"ring", &"hush", &"ordered", &"wake_up", &"bell"] or not is_inside_tree():
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > 14.0:
		return
	var tween := create_tween()
	tween.tween_interval(bay * 0.13)
	for i: int in 3:
		var arm := _arms[(hash(String(about.get("to", what))) + i * 2 + bay) % _arms.size()]
		tween.tween_callback(func() -> void:
			sound("hotel_relay", arm.position, -9.0, randf_range(0.8, 1.25)))
		tween.tween_property(arm, "rotation:x", 0.4, 0.03)
		tween.tween_property(arm, "rotation:x", 0.0, 0.04).set_delay(0.1)
