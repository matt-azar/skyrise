class_name HauntedAutomaton
extends HauntedNursery
## The Writing Boy, a clockwork child at a desk. Wind him and he writes one line
## with a real pen. He knows more than clockwork ought to. The origin is on the
## floor and he faces +Z. The cabinet is the prop's boxes, 0.7 high.

const TOP := 0.72
const PAGE := Vector2(0.25, 0.17)

var written := 0
var line := ""

var _boy: HauntedDoll
var _arm: Node3D
var _pen: Node3D
var _paper: Node3D
var _ink: Label3D
var _is_busy := false
var _clicks: AudioStreamPlayer3D
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	remember()
	_boy = HauntedDoll.make(self, Vector3(0, TOP + 0.09, -0.12), {"face": "boy", "boy": true, "hair": "short", "hair_color": "8a4422", "dress": "3c5a40", "sash": "26262e", "sits": true, "size": 1.5, "arms": "write", "eyes": "blue"})
	rounded(Vector3(0.2, 0.09, 0.2), 0.01, Vector3(0, TOP + 0.045, -0.14), "haunted_wood")
	var desk := pivot(Vector3(0, TOP + 0.27, 0.16))
	desk.rotation.x = 0.35
	rounded(Vector3(0.42, 0.014, 0.27), 0.005, Vector3.ZERO, "haunted_wood", desk)
	rounded(Vector3(0.42, 0.012, 0.012), 0.003, Vector3(0, 0.008, 0.13), "haunted_brass", desk)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.19, TOP, 0.14), Vector3(side * 0.19, TOP + 0.26, 0.14)], 0.009, "haunted_brass")
	lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.018, 0.016), Vector2(0.01, 0.022), Vector2(0, 0.018)], Vector3(0.18, 0.007, -0.09), "#101820 r0.1", desk)
	_paper = pivot(Vector3(0, 0.0085, 0.0), desk)
	box(Vector3(PAGE.x, 0.001, PAGE.y), Vector3.ZERO, "#efe6d0 r0.9", _paper)
	_ink = words("", 0.022, Vector3(0, 0.0012, 0.0), Color("1c2438"), "script", _paper)
	_ink.rotation.x = -PI / 2.0
	_ink.width = PAGE.x * 0.88 / _ink.pixel_size
	_ink.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arm = pivot(Vector3(0, TOP + 0.09 + 0.135 * 1.5, -0.12))
	_pen = pivot(Vector3.ZERO, desk)
	tube([Vector3(0, 0.002, 0), Vector3(0.012, 0.05, -0.02)], 0.0022, "haunted_bone", _pen)
	part(Shapes.sphere(Vector3(0.026, 0.018, 0.03), Blocks.material("#ecceBc r0.32"), 12), Vector3(0.012, 0.022, -0.012), _pen)
	_clicks = loop("loop_" + N + "clockwork", Vector3(0, TOP - 0.2, 0), -14.0, 9.0)
	handle("Wind the Writing Boy", Vector3(0.12, 0.14, 0.2), Vector3(0.33, TOP - 0.2, 0.08), func(_by: Player) -> void: write())
	handle("Read what he wrote", Vector3(0.3, 0.06, 0.24), Vector3(0, TOP + 0.29, 0.16), func(_by: Player) -> void:
		say(line if not line.is_empty() else "A clean sheet. He is waiting to be wound."))
	tube([Vector3(0.27, TOP - 0.2, 0.08), Vector3(0.31, TOP - 0.2, 0.08), Vector3(0.313, TOP - 0.15, 0.08), Vector3(0.35, TOP - 0.148, 0.08)], 0.006, "haunted_brass")
	ball(0.014, Vector3(0.36, TOP - 0.148, 0.08), "#1c1512 r0.3")
	_reach(Vector2.ZERO)


func more() -> Variant:
	return {"written": written, "line": line}


func restore_more(saved: Variant) -> void:
	written = int(saved.written)
	line = saved.line
	_ink.text = line


func write() -> void:
	if _is_busy:
		say("He is thinking.", 1.5)
		return
	_is_busy = true
	sound("hotel_crank", Vector3(0.33, TOP - 0.2, 0.08), -10.0, 1.2)
	_clicks.play()
	line = _next()
	written += 1
	_ink.text = line
	_ink.visible_characters = 0
	if not await pause(1.0):
		return
	var font := _ink.font
	var wide := _ink.width
	for i: int in line.length():
		_ink.visible_characters = i + 1
		# Roughly where the pen has got to.
		var so_far := font.get_string_size(line.left(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		var whole := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		var rows := ceilf(whole / wide)
		var row := floorf(so_far / wide)
		var long := wide if row < rows - 1.0 else fmod(whole, wide)
		var at := Vector2((fmod(so_far, wide) - long / 2.0) * _ink.pixel_size, (row - (rows - 1.0) / 2.0) * 0.03)
		_reach(at + Vector2(0, _dice.randf_range(-0.004, 0.004)))
		_boy.head.rotation = Vector3(0.42, at.x * 1.4, 0)
		if i % 3 == 0:
			sound("hotel_scribble", Vector3(0, TOP + 0.28, 0.16), -26.0, _dice.randf_range(0.9, 1.3))
		if not await pause(0.09):
			return
	_clicks.stop()
	_reach(Vector2(0.15, 0.03))
	var camera := get_viewport().get_camera_3d()
	if camera != null: # He looks up to see how you take it.
		var tween := create_tween()
		tween.tween_method(func(share: float) -> void: _boy.look_toward(camera.global_position, share * 0.2), 0.0, 1.0, 1.2)
	say(line)
	_is_busy = false


## What he writes next. Most of it is true.
func _next() -> String:
	var there := house()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var clock := Time.get_time_dict_from_system()
	var lines: Array[String] = [
		"My dear visitor, you are standing on the loose board.",
		"It is %d minutes past %d. She counts them." % [clock.minute, (int(clock.hour) + 11) % 12 + 1],
		"I am %d feet from you, and so is somebody else." % maxi(roundi(away() * 3.3), 2),
		"Please do not turn round just yet.",
		"There are seven in this family. %s." % ("%d are resting" % there.rested_count() if there != null and there.rested_count() != 1 else "One is resting"),
		"I have written this before. You were taller.",
	]
	if player != null and Hands.carried(self) != null:
		lines[3] = "You are holding a %s. It was mine." % Hands.carried(self).title.to_lower()
	if there != null and there.is_rested("pip") and written % 4 == 3:
		return "She says you took ages. She says it twice."
	return lines[written % lines.size()]


## Moves the pen to a place on the page, and his arm after it.
func _reach(at: Vector2) -> void:
	_pen.position = Vector3(at.x, 0.009, at.y)
	for old: Node in _arm.get_children():
		old.queue_free()
	var shoulder := Vector3(0.067, 0.0, 0.0)
	var hand := _arm.to_local(_pen.to_global(Vector3(0.012, 0.024, -0.02))) if is_inside_tree() else Vector3(0.05, -0.02, 0.2)
	var elbow := (shoulder + hand) / 2.0 + Vector3(0.05, -0.03, -0.01)
	part(loft([shoulder + Vector3(-0.014, 0.014, 0), shoulder, shoulder.lerp(elbow, 0.6), elbow], [Vector2(0.018, 0.02), Vector2(0.031, 0.032), Vector2(0.032, 0.032), Vector2(0.02, 0.02)], dress_cloth("plain", Color("3c5a40")), 10), Vector3.ZERO, _arm)
	part(loft([elbow, elbow.lerp(hand, 0.5), hand], [Vector2(0.0145, 0.0145), Vector2(0.0135, 0.0135), Vector2(0.01, 0.01)], Blocks.material("#ecceBc r0.32"), 8), Vector3.ZERO, _arm)
