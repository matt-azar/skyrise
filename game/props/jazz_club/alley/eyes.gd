class_name LullAlleyEyes
extends Prop
## A cellar window with a bar bent aside. Sometimes something in there looks back. It shuts its
## eyes when anybody comes near, which in the dark is as good as leaving.

const GROUP := &"jazz_alley_eyes"
const NEAR := 2.5
const FAR := 9.0
const SPOT := Vector3(0.03, 0.17, 0.034)

## True while the cat is somewhere else.
var empty := false

var _eyes: Array[MeshInstance3D] = []
var _open := 0.0
var _blink := 3.0
var _patience := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	for side: float in [-1.0, 1.0]:
		var eye := part(Shapes.sphere(Vector3(0.017, 0.015, 0.003), Blocks.material("#c8e06a g1.9"), 10), SPOT + Vector3(side * 0.02, 0, 0))
		eye.visibility_range_end = 0.0
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part(Shapes.sphere(Vector3(0.0035, 0.012, 0.003), Blocks.material("#050505 r0.2"), 6), Vector3(0, 0, 0.0008), eye)
		_eyes.append(eye)
	handle("Look in at the window", Vector3(0.6, 0.36, 0.1), Vector3(0, 0.2, 0.05), func(_by: Player) -> void:
		Captions.say(self, "A coal cellar. A cat sleeps on one of the sacks." if not empty else "A coal cellar. The cat is out."))


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var away := player.global_position.distance_to(global_position) if player != null else 99.0
	if away > FAR + 4.0:
		return
	_patience = clampf(_patience + (delta if away > NEAR and away < FAR and not empty else -delta * 6.0), 0.0, 2.0)
	_blink -= delta
	if _blink < -0.14:
		_blink = randf_range(1.5, 5.0)
	_open = move_toward(_open, 1.0 if _patience > 1.2 and _blink > 0.0 else 0.0, delta * 9.0)
	for eye: MeshInstance3D in _eyes:
		eye.visible = _open > 0.05
		eye.scale.y = maxf(_open, 0.05)
		if player != null: # They follow whoever it is.
			var way := to_local(player.camera.global_position)
			eye.get_child(0).position.x = clampf(way.x / maxf(way.z, 0.5), -1.0, 1.0) * 0.003
