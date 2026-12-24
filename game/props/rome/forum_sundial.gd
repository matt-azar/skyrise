extends Prop
## A sundial in a storm. Lightning is the only light it gets, and by lightning it is
## always the same time.

var has_seen := false

var _shadow: MeshInstance3D


func _ready() -> void:
	remember()
	var face := BowlingAssembly.new()
	for i: int in 9: # From nine in the morning, round to five.
		var turn := deg_to_rad(-80.0 + i * 20.0)
		var way := Vector3(sin(turn), 0, cos(turn))
		face.text(["IX", "X", "XI", "XII", "I", "II", "III", "IIII", "V"][i], 0.026, Vector3(0, 0.8888, 0) + way * 0.155, "#1c1712 r0.8", "serif_bold", Vector3(-90, 0, 0))
		face.box(Vector3(0.002, 0.0006, 0.025), Vector3(0, 0.8886, 0) + way * 0.125, "#1c1712 r0.8", Vector3(0, rad_to_deg(turn), 0))
	part(face.build(), Vector3.ZERO)
	var three := deg_to_rad(-80.0 + 6 * 20.0)
	_shadow = box(Vector3(0.022, 0.0008, 0.14), Vector3(sin(three), 0, cos(three)) * 0.07 + Vector3(0, 0.8892, 0), "#050505 r1")
	_shadow.rotation.y = three
	_shadow.visible = false
	handle("Read the sundial", Vector3(0.42, 0.24, 0.42), Vector3(0, 0.96, 0), func(_player: Player) -> void:
		Captions.say(self, "No sun, so no time. Three, the last time there was light." if has_seen else "No sun, so no time. It could do with some lightning."))
	var rome := Rome.of(self)
	if rome != null:
		rome.lightning.connect(_flash)


func capture() -> bool:
	return has_seen


func restore(state: Variant) -> void:
	has_seen = bool(state)


func _flash(_strength: float) -> void:
	_shadow.visible = true
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(global_position) < 2.2 and Rome.of(self).is_watched(to_global(Vector3(0, 0.95, 0))):
		has_seen = true
		Captions.say(self, "By lightning, three o'clock.", 2.5)
	await get_tree().create_timer(0.8, false).timeout
	if is_instance_valid(_shadow):
		_shadow.visible = false
