extends Prop
## The stage door from outside: its lamp, its sign, and a bell that somebody still answers.

var _button: MeshInstance3D
var _busy := false


func _ready() -> void:
	words("STAGE DOOR", 0.12, Vector3(0, 2.62, 0.078), Color("17203f"), "sign")
	words("Artists, deliveries and the owner's brother only", 0.036, Vector3(0, 2.255, 0.123), Color("d9c9a0"), "sign")
	rounded(Vector3(0.075, 0.15, 0.02), 0.006, Vector3(-0.72, 1.32, 0.012), "#b8924e r0.32 m0.9")
	cylinder(0.022, 0.012, Vector3(-0.72, 1.34, 0.022), "#1c1a18 r0.3").rotation.x = PI / 2.0
	_button = cylinder(0.013, 0.012, Vector3(-0.72, 1.34, 0.03), "#ece2c6 r0.3")
	_button.rotation.x = PI / 2.0
	words("RING ONCE", 0.017, Vector3(-0.72, 1.28, 0.0235), Color("2a1c10"), "sign")
	handle("Ring at the stage door", Vector3(0.16, 0.2, 0.1), Vector3(-0.72, 1.33, 0.05), func(_by: Player) -> void: _ring())


func _ring() -> void:
	_button.position.z = 0.025
	create_tween().tween_property(_button, ^"position:z", 0.03, 0.2).set_delay(0.6)
	sound("jazz_alley_bell", Vector3(0, 2.0, -0.4), -7.0)
	if _busy:
		return
	_busy = true
	await get_tree().create_timer(1.9, false).timeout
	var door := _door()
	if is_inside_tree() and door != null and not door.is_open:
		sound("airport_latch", Vector3(0.3, 1.0, 0), -4.0)
		door.open(to_global(Vector3(0, 0, 1.0))) # Inward, away from whoever rang.
		Captions.say(self, "(It opens. Nobody is holding it.)")
	_busy = false


func _door() -> Door:
	for node: Node in get_tree().get_nodes_in_group(FloorManager.PERSIST):
		var door := node as Door
		if door != null and door.global_position.distance_to(global_position) < 0.6:
			return door
	return null
