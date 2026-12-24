extends LabFilesInside
## The practice Visitor: a shop dummy that the staff were polite to for eleven years.

var _head: Node3D
var _arm: Node3D
var _voice: Voice
var _line := 0
var _facing := 0.0


func fill() -> void:
	straw(30, 0.05)
	var suit := "#6f6a5c r0.85"
	var skin := "#d9c7a2 r0.55"
	var art := BowlingAssembly.new()
	art.rounded(Vector3(0.34, 0.36, 0.2), 0.07, Vector3(0, 0.24, -0.08), suit) # Sitting on the floor of the crate
	for side: float in [-1.0, 1.0]:
		art.tube([Vector3(side * 0.09, 0.09, -0.04), Vector3(side * 0.11, 0.12, 0.2)], 0.055, suit, 12)
		art.ball(Vector3(0.09, 0.08, 0.13), Vector3(side * 0.11, 0.1, 0.22), "#2a211a r0.4", Vector3(-60, 0, 0), 12)
	art.prism(PackedVector2Array([Vector2(-0.05, 0.12), Vector2(0.05, 0.12), Vector2(0, 0)]), 0.01, Vector3(0, 0.29, 0.02), "#e4dfcd r0.8")
	art.prism(PackedVector2Array([Vector2(-0.012, 0.11), Vector2(0.012, 0.11), Vector2(0.016, 0.02), Vector2(0, 0), Vector2(-0.016, 0.02)]), 0.006, Vector3(0, 0.28, 0.027), "#7a2a22 r0.7")
	art.tube([Vector3(0.17, 0.37, -0.08), Vector3(0.21, 0.24, -0.04), Vector3(0.18, 0.15, 0.06)], 0.036, suit, 10)
	art.ball(Vector3(0.06, 0.05, 0.08), Vector3(0.17, 0.14, 0.09), skin)
	art.cylinder(0.035, 0.07, Vector3(0, 0.44, -0.08), skin, Vector3.ZERO, 16)
	art.box(Vector3(0.17, 0.05, 0.003), Vector3(0.0, 0.215, 0.028), "#ece6d4 r0.8", Vector3(-6, 0, 0))
	art.text("HELLO. I AM", 0.013, Vector3(0, 0.23, 0.032), "#26241f r0.8", "sign", Vector3(-6, 0, 0))
	art.text("a visitor", 0.022, Vector3(0, 0.209, 0.034), "#25356b r0.8", "hand", Vector3(-6, 0, 0))
	crate.part(art.build(), Vector3.ZERO, self)
	_head = crate.pivot(Vector3(0, 0.48, -0.08), self)
	var face := BowlingAssembly.new()
	face.ball(Vector3(0.17, 0.23, 0.19), Vector3(0, 0.1, 0), skin, Vector3.ZERO, 20)
	face.ball(Vector3(0.03, 0.045, 0.04), Vector3(0, 0.09, 0.095), skin)
	for side: float in [-1.0, 1.0]:
		face.ball(Vector3(0.022, 0.013, 0.01), Vector3(side * 0.035, 0.12, 0.085), "#26241f r0.3")
	face.box(Vector3(0.045, 0.004, 0.006), Vector3(0, 0.045, 0.082), "#8a4a3a r0.6")
	face.lathe([Vector2(0.15, 0.0), Vector2(0.152, 0.006), Vector2(0.09, 0.012), Vector2(0.088, 0.09), Vector2(0.07, 0.105), Vector2(0.0, 0.1)], Vector3(0, 0.165, -0.005), "#3a352c r0.9", Vector3(-6, 0, 0), 24)
	crate.part(face.build(), Vector3.ZERO, _head).visibility_range_end = 0
	_arm = crate.pivot(Vector3(-0.17, 0.37, -0.08), self)
	var arm := BowlingAssembly.new()
	arm.tube([Vector3.ZERO, Vector3(-0.045, -0.13, 0.03), Vector3(-0.015, -0.18, 0.15)], 0.036, suit, 10)
	arm.ball(Vector3(0.05, 0.07, 0.09), Vector3(-0.012, -0.185, 0.19), skin)
	crate.part(arm.build(), Vector3.ZERO, _arm).visibility_range_end = 0
	_voice = Voice.add_to(self, Vector3(0, 0.55, 0.1), -4.0)
	_voice.earshot = 5.0
	use("Shake hands", Vector3(0.16, 0.24, 0.26), Vector3(-0.2, 0.24, 0.08), func(_player: Player) -> void:
		hear("rome_brutus_whirr", -18.0, 1.3)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_arm, "rotation:x", -0.75, 0.35)
		for i: int in 3:
			tween.tween_property(_arm, "rotation:x", -0.55, 0.14)
			tween.tween_property(_arm, "rotation:x", -0.8, 0.14)
		tween.tween_property(_arm, "rotation:x", 0.0, 0.5)
		tell("A good, firm hand. It lets go last.")).name = "Hand"
	use("Wish it good evening", Vector3(0.26, 0.42, 0.24), Vector3(0.03, 0.5, -0.03), func(_player: Player) -> void:
		_voice.speak("lab_files/practice_%d" % (_line + 1))
		_line = (_line + 1) % 3).name = "Head"


func opened() -> void:
	_watch()


## Its head follows you, but not while you look.
func _watch() -> void:
	var lab := SecretLab.of(self)
	while lab != null and is_inside_tree() and is_seen(8.0):
		await get_tree().create_timer(1.0, false).timeout
		var player := LabFilesKit.player_of(self)
		if player == null or not is_inside_tree() or lab.is_watched(_head.global_position + Vector3(0, 0.1, 0)):
			continue
		var way := to_local(player.global_position) - _head.position
		_head.rotation.y = clampf(atan2(way.x, way.z), -1.3, 1.3)


func capture() -> Variant:
	return _line


func restore(state: Variant) -> void:
	_line = int(state) % 3
	_watch.call_deferred()
