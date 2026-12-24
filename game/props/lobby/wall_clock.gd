extends Prop
## Shows the real time. Once a second, and only near the player, the hands move.

const SEEN := 24.0
const HEARD := 4.5

## Where each hand of the model points before it is turned, in degrees from +X.
const REST := {"minute": 33.0, "hours": 143.2, "second": -80.5}

var _hands: Dictionary[String, Node3D] = {}


func _ready() -> void:
	for id: String in REST:
		_hands[id] = find_child("wall_clock_%s_hand" % id, true, false) as Node3D
		(_hands[id] as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_clear_glass()
	var second := Timer.new()
	second.timeout.connect(_tick)
	add_child(second)
	second.start(1.0)
	show_time(Time.get_time_dict_from_system())


## The model's own glass is milky, so the face gets clearer glass.
func _clear_glass() -> void:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(1, 1, 1, 0.04)
	glass.roughness = 0.08
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var shape := node as MeshInstance3D
		if shape.mesh.get_surface_count() > 1:
			shape.set_surface_override_material(1, glass)


func show_time(now: Dictionary) -> void:
	var minutes := float(now.minute) + float(now.second) / 60.0
	_turn("second", float(now.second) / 60.0)
	_turn("minute", minutes / 60.0)
	_turn("hours", (fmod(float(now.hour), 12.0) + minutes / 60.0) / 12.0)


## `part` is how far round the face, clockwise from the top.
func _turn(id: String, part: float) -> void:
	_hands[id].rotation.z = deg_to_rad(90.0 - REST[id]) - part * TAU


func _tick() -> void:
	if not Lobby.player_near(self, SEEN):
		return
	show_time(Time.get_time_dict_from_system())
	if Lobby.player_near(self, HEARD):
		sound("clock_tick", Vector3.ZERO, -20.0, randf_range(0.97, 1.03))
