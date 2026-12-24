class_name HauntedFluoroscope
extends Prop
## A screen that shows the bones of your hand. Keep it still for long enough and
## somebody takes it.

const SCREEN := Vector2(0.36, 0.44)
const AT := Vector3(0, 1.3, 0.135)

var _station: PropStation
var _view: SubViewport
var _hand: Hand
var _hum: AudioStreamPlayer3D
var _face: StandardMaterial3D


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(432, 528)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_hand = Hand.new()
	_view.add_child(_hand)
	_face = StandardMaterial3D.new()
	_face.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_face.albedo_texture = _view.get_texture()
	var sheet := QuadMesh.new()
	sheet.size = SCREEN
	var screen := part(sheet, AT)
	screen.material_override = Blocks.paint("#0c1410 r0.2")
	screen.name = "Screen"
	_hum = loop("loop_haunted_lab_xray", AT, -16.0, 8.0)
	_station = station("Put your hand behind the glass", "[A] [D]  Turn your wrist      [W] [S]  Open and close it", Vector3(0.62, 0.8, 0.35), AT - Vector3(0, 0, 0.05), AT + Vector3(0, 0.06, 0.72), AT)
	_station.name = "Glass"
	_station.began.connect(func() -> void:
		sound("greenhouse_knife_switch", AT, -10.0)
		_hum.play()
		_hand.start()
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		screen.material_override = _face)
	_station.finished.connect(func() -> void:
		_hum.stop()
		sound.call_deferred("switch", AT, -12.0)
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		screen.material_override = Blocks.paint("#0c1410 r0.2"))


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var push := _station.stick()
	var was := _hand.other
	_hand.move(push, delta)
	if was <= 0.0 and _hand.other > 0.0:
		sound("haunted_lab_breath", AT, -14.0)
	if _hand.held and not _hand.told:
		_hand.told = true
		Captions.say(self, "There is only one of you behind the glass.")
		fact("haunted_lab_hand_held")


## Bones in green light, drawn flat.
class Hand extends Node2D:
	const STILL := 7.0 # Seconds before somebody else reaches in.
	const FINGERS: Array[Array] = [ # Knuckle, angle, and the three bones.
		[Vector2(-58, 34), -52.0, 40.0, 34.0, 26.0], [Vector2(-36, -34), -13.0, 56.0, 34.0, 23.0], [Vector2(-10, -44), -3.0, 62.0, 40.0, 25.0],
		[Vector2(16, -38), 7.0, 57.0, 37.0, 25.0], [Vector2(38, -22), 18.0, 45.0, 27.0, 22.0],
	]

	var turn := 0.0
	var curl := 0.0
	var other := 0.0
	var held := false
	var told := false
	var _still := 0.0
	var _in := 0.0

	func start() -> void:
		_in = 0.0
		_still = 0.0
		other = 0.0
		held = false
		told = false

	func move(push: Vector2, delta: float) -> void:
		_in = move_toward(_in, 1.0, delta * 1.4)
		turn = clampf(turn + push.x * delta * 1.2, -0.7, 0.7)
		curl = clampf(curl + push.y * delta * 1.6, 0.0, 1.0)
		if push.length() > 0.1:
			_still = 0.0
			if other > 0.0 and not held:
				other = maxf(other - delta * 1.5, 0.0)
		else:
			_still += delta
		if _still > STILL or held:
			other = move_toward(other, 1.0, delta * 0.28)
		held = other >= 0.98
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 432, 528), Color("08281a"))
		for i: int in 26: # A brighter middle.
			draw_circle(Vector2(216, 250), 300.0 - i * 10.0, Color(0.1, 0.62, 0.35, 0.028))
		var shiver := Vector2(randf() - 0.5, randf() - 0.5) * 1.4
		var ease_in := 1.0 - pow(1.0 - _in, 3.0)
		_one(Vector2(206, 300 + 330 * (1.0 - ease_in)) + shiver, turn, curl, 1.35, true)
		if other > 0.0:
			var come := 1.0 - pow(1.0 - other, 2.0)
			_one(Vector2(250 + 330 * (1.0 - come), 226), -1.95 + 0.1 * sin(Time.get_ticks_msec() / 700.0), 0.45 * come, 0.92, false)
		for i: int in 40:
			draw_rect(Rect2(randf() * 432, randf() * 528, 2, 2), Color(0.5, 1.0, 0.7, 0.16))

	func _one(at: Vector2, way: float, closed: float, large: float, mine: bool) -> void:
		draw_set_transform(at, way, Vector2.ONE * large)
		var flesh := Color(0.02, 0.2, 0.12, 0.5)
		if mine:
			draw_circle(Vector2(-10, 16), 66.0, flesh)
			draw_line(Vector2(-6, 60), Vector2(-4, 220), flesh, 84.0)
		for finger: Array in FINGERS:
			var joint: Vector2 = finger[0]
			_bone(Vector2(finger[0].x * 0.42, 62.0), joint, 11.0)
			var angle := deg_to_rad(finger[1])
			for k: int in 3:
				var long: float = finger[2 + k] * (1.0 - 0.42 * closed)
				angle += closed * (0.24 if finger[0].x < -50 else -0.05)
				var next := joint + Vector2(sin(angle), -cos(angle)) * long
				if mine:
					draw_line(joint, next, flesh, 30.0)
					draw_circle(next, 14.0, flesh)
				_bone(joint + (next - joint) * 0.07, next, 9.5 - k * 1.7)
				if mine and k == 0 and finger[0].x == 16.0: # A ring you may not own.
					draw_line(joint.lerp(next, 0.42) + Vector2(-9, 1), joint.lerp(next, 0.42) + Vector2(10, 3), Color(0.0, 0.05, 0.03), 7.0)
				joint = next
		for i: int in 8:
			var spot := Vector2(-30 + (i % 4) * 17, 72 + (i / 4) * 15 + absf((i % 4) - 1.5) * -3.0)
			draw_circle(spot, 9.5, Color(0.55, 1.0, 0.74, 0.5))
			draw_circle(spot, 7.5, Color(0.72, 1.0, 0.84, 0.5))
		_bone(Vector2(-20, 104), Vector2(-24, 250), 15.0)
		_bone(Vector2(12, 106), Vector2(16, 250), 12.0)
		draw_set_transform(Vector2.ZERO)

	func _bone(a: Vector2, b: Vector2, thick: float) -> void:
		var edge := Color(0.42, 0.95, 0.64, 0.75)
		var core := Color(0.8, 1.0, 0.88, 0.7)
		draw_line(a, b, edge, thick)
		for spot: Vector2 in [a, b]:
			draw_circle(spot, thick * 0.78, edge)
		draw_line(a.lerp(b, 0.12), a.lerp(b, 0.88), core, thick * 0.4)
