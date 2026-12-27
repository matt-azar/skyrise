extends Prop
## An oak and glass box that eats tickets when its handle is pushed.

var eaten := 416

var _arm: Node3D
var _scraps: MultiMeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	_arm = pivot(Vector3(0.2, 1.0, 0))
	box(Vector3(0.02, 0.24, 0.03), Vector3(0.015, 0.1, 0), "brass", _arm)
	ball(0.03, Vector3(0.015, 0.23, 0), "#1a1512 r0.4", _arm)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Blocks.box_mesh(Vector3(0.022, 0.002, 0.025), "#d8b98a r0.85")
	many.instance_count = 160
	var dice := RandomNumberGenerator.new()
	dice.seed = 1904
	for i: int in many.instance_count:
		var turn := Basis.from_euler(Vector3(dice.randf_range(-0.7, 0.7), dice.randf_range(0, TAU), dice.randf_range(-0.7, 0.7)))
		many.set_instance_transform(i, Transform3D(turn, Vector3(dice.randf_range(-0.14, 0.14), 0.6 + dice.randf() * 0.09 + i * 0.0002, dice.randf_range(-0.12, 0.12))))
	_scraps = MultiMeshInstance3D.new()
	_scraps.multimesh = many
	_scraps.visibility_range_end = 10.0
	add_child(_scraps)
	handle("Chop your ticket", Vector3(0.44, 0.5, 0.4), Vector3(0, 1.08, 0), _on_used)


func capture() -> Variant:
	return eaten


func restore(state: Variant) -> void:
	eaten = int(state)


func _on_used(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var push := create_tween()
	push.tween_property(_arm, ^"rotation:z", -0.9, 0.14)
	push.tween_property(_arm, ^"rotation:z", 0.0, 0.4)
	if Hands.has(self, "subway_ticket"):
		Hands.of(player).discard()
		eaten += 1
		sound("subway_chop", Vector3(0, 1.0, 0), -2.0)
		Captions.say(self, "Chopped. Good for one passage.")
		fact("subway_ticket_chopped")
	elif Hands.has(self, "subway_pass"):
		sound("subway_notch", Vector3(0, 1.0, 0), -8.0)
		Captions.say(self, "Passes are not chopped. You may go through.")
	else:
		sound("subway_lever_stuck", Vector3(0, 1.0, 0), -12.0)
		Captions.say(self, "You need a ticket. They are sold at the window.")
	await push.finished
	_busy = false
