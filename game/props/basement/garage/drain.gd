extends Prop
## A grate in the floor. Things can be heard down there.

@export var says := ""
@export var hears := "garage_drip"

var _wait := 0.0


func _ready() -> void:
	box(Vector3(0.62, 0.012, 0.62), Vector3(0, 0.004, 0), "#3b3f3d r0.6 m0.5")
	box(Vector3(0.54, 0.002, 0.54), Vector3(0, 0.0105, 0), "#020202 r1")
	for i: int in 9:
		box(Vector3(0.54, 0.01, 0.022), Vector3(0, 0.012, -0.24 + i * 0.06), "#4a4f4c r0.55 m0.5")
	handle("Listen at the drain", Vector3(0.6, 0.12, 0.6), Vector3(0, 0.06, 0), func(_player: Player) -> void:
		sound(hears, Vector3(0, -1.5, 0), 4.0, 0.7)
		Captions.say(self, says if not says.is_empty() else "Water, a long way down."))
	Blocks.light_from_probes(self)
	_wait = randf_range(2.0, 9.0)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(3.0, 11.0)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(global_position) < 14.0:
		sound("garage_drip", Vector3.ZERO, -6.0, randf_range(0.75, 1.25))
