extends Prop
## A brass horn on the wall. Now and then the nearest one speaks, and never says
## the same thing twice in a visit. Put up as many as the floor needs.

const GROUP := &"aquarium_tannoys"
const LINES: Array[String] = ["feeding", "coat", "lights", "party", "well", "count", "closing", "thanks", "closing_again", "up"]
const FIRST := Vector2(110, 200) # Seconds, at least and at most.
const BETWEEN := Vector2(210, 420)

var _voice: Voice
var _left: Array[String] = []
var _wait := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_voice = Voice.add_to(self, Vector3(0, 0.04, 0.3))
	_voice.earshot = 26.0
	_left = LINES.duplicate()
	_wait = randf_range(FIRST.x, FIRST.y)


func _process(delta: float) -> void:
	# One of them keeps time for all.
	if get_tree().get_first_node_in_group(GROUP) != self:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(BETWEEN.x, BETWEEN.y)
		announce()


## Says the next line. Early ones are ordinary; "closing" comes later.
func announce() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or _left.is_empty():
		return
	var line: String = _left.pop_at(randi() % mini(_left.size(), 4))
	var nearest: Node3D = self
	for other: Node in get_tree().get_nodes_in_group(GROUP):
		if player.global_position.distance_to((other as Node3D).global_position) < player.global_position.distance_to(nearest.global_position):
			nearest = other as Node3D
	nearest.call(&"speak", line)


func speak(line: String) -> void:
	sound("aquarium_chime", Vector3(0, 0.04, 0.3), -8.0)
	await get_tree().create_timer(1.9, false).timeout
	_voice.speak(ShopKit.SHOP + line)
