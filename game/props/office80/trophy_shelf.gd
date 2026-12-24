extends Prop
## Brandt's trophies. Look along the shelf, and turn each one round.

const TOP := 1.27
const GAP := 0.21

var _station: PropStation
var _stands: Array[Node3D] = []
var _at := 0
var _slide := 0.0


func _ready() -> void:
	var list: Array = Office80Brandt.data().trophies
	for i: int in list.size():
		var stand := pivot(Vector3((i - (list.size() - 1) / 2.0) * GAP, TOP, 0.115))
		Office80Brandt.clad(rounded(Vector3(0.12, 0.062, 0.085), 0.005, Vector3(0, 0.031, 0), "trim", stand))
		var gold := "#c89a40 r0.22 m1"
		match String(list[i].shape):
			"cup":
				lathe([Vector2(0.026, 0), Vector2(0.022, 0.01), Vector2(0.007, 0.022), Vector2(0.007, 0.04), Vector2(0.025, 0.055), Vector2(0.042, 0.09), Vector2(0.046, 0.135), Vector2(0.043, 0.135), Vector2(0.038, 0.09), Vector2(0, 0.065)], Vector3(0, 0.062, 0), "#c0c4c8 r0.18 m1", stand)
				for side: float in [-1.0, 1.0]:
					tube([Vector3(side * 0.043, 0.186, 0), Vector3(side * 0.066, 0.19, 0), Vector3(side * 0.07, 0.165, 0), Vector3(side * 0.056, 0.138, 0), Vector3(side * 0.036, 0.13, 0)], 0.0035, "#c0c4c8 r0.18 m1", stand)
			"bowler":
				tube([Vector3(-0.014, 0.064, 0.02), Vector3(-0.012, 0.1, 0.012), Vector3(-0.004, 0.14, 0)], 0.008, gold, stand)
				tube([Vector3(0.022, 0.066, -0.03), Vector3(0.016, 0.1, -0.008), Vector3(0.004, 0.14, 0)], 0.008, gold, stand)
				part(Shapes.sphere(Vector3(0.036, 0.068, 0.026), Blocks.material(gold)), Vector3(0, 0.165, 0.006), stand)
				ball(0.0125, Vector3(0, 0.211, 0.014), gold, stand)
				tube([Vector3(0.016, 0.186, 0.008), Vector3(0.03, 0.16, -0.012), Vector3(0.03, 0.135, -0.03)], 0.005, gold, stand)
				tube([Vector3(-0.016, 0.186, 0.01), Vector3(-0.036, 0.18, 0.03), Vector3(-0.044, 0.195, 0.046)], 0.005, gold, stand)
				ball(0.014, Vector3(0.03, 0.122, -0.034), gold, stand)
			"star":
				var star := PackedVector2Array()
				for k: int in 10:
					star.append(Vector2.from_angle(PI / 2.0 + TAU * k / 10.0) * (0.055 if k % 2 == 0 else 0.022))
				part(Shapes.prism(star, 0.014, Blocks.material(gold)), Vector3(0, 0.13, 0), stand)
				cylinder(0.005, 0.045, Vector3(0, 0.084, 0), gold, stand)
			"ball":
				lathe([Vector2(0.02, 0), Vector2(0.004, 0.012), Vector2(0.004, 0.05), Vector2(0.013, 0.066), Vector2(0, 0.064)], Vector3(0, 0.062, 0), gold, stand)
				ball(0.0213, Vector3(0, 0.146, 0), "#f2efe6 r0.25", stand)
			"clock":
				var case := lathe([Vector2(0, -0.012), Vector2(0.046, -0.012), Vector2(0.05, 0), Vector2(0.046, 0.012), Vector2(0.041, 0.013), Vector2(0.041, 0.009), Vector2(0, 0.009)], Vector3(0, 0.113, 0), gold, stand)
				case.rotation.x = PI / 2.0
				cylinder(0.041, 0.001, Vector3(0, 0.113, 0.0095), Office80Brandt.IVORY, stand).rotation.x = PI / 2.0
				for hand: Array in [[0.022, 5.1 / 12.0], [0.033, 0.1]]: # 5:06, like all the others.
					var needle := box(Vector3(0.002, hand[0], 0.001), Vector3(0, float(hand[0]) / 2.0, 0.0).rotated(Vector3.BACK, -TAU * float(hand[1])) + Vector3(0, 0.113, 0.0115), "#15110e r0.5", stand)
					needle.rotation.z = -TAU * float(hand[1])
			_:
				lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.004), Vector2(0.038, 0.085), Vector2(0.035, 0.085), Vector2(0.034, 0.012), Vector2(0, 0.012)], Vector3(0, 0.062, 0), "#b5562a r0.3", stand)
				tube([Vector3(0.037, 0.13, 0), Vector3(0.06, 0.132, 0), Vector3(0.066, 0.105, 0), Vector3(0.056, 0.08, 0), Vector3(0.037, 0.082, 0)], 0.005, "#b5562a r0.3", stand)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.108, 0.048, 0.0015), Vector3(0, 0.031, side * 0.043), Office80Brandt.PLAQUE, stand)
		Office80Brandt.fuse(stand)
		for side: int in 2:
			var text: String = list[i].front if side == 0 else list[i].back
			var line := words(text, 0.0098, Vector3(0, 0.031, 0.0442 if side == 0 else -0.0442), Office80Brandt.ENGRAVED, "serif_bold", stand)
			line.rotation.y = side * PI
			line.double_sided = false
			line.line_spacing = -8.0
			line.width = 0.1 / line.pixel_size
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_stands.append(stand)
	_station = station("Look at the trophies", "[A] [D]  Along the shelf     [Space]  Turn it round", Vector3(1.3, 0.3, 0.2), Vector3(0, TOP + 0.12, 0.12), Vector3(0, TOP + 0.13, 0.52), Vector3(0, TOP + 0.075, 0.1))
	_station.field_of_view = 42.0
	_station.began.connect(func() -> void:
		var near := to_local(_station.player.global_position).x
		_at = clampi(roundi(near / GAP + (_stands.size() - 1) / 2.0), 0, _stands.size() - 1)
		_slide = _stands[_at].position.x
		_look()
		set_process(true))
	_station.finished.connect(func() -> void:
		set_process(false)
		for stand: Node3D in _stands:
			if absf(stand.rotation.y) > 0.01:
				Office80Brandt.ease_in(stand, ^"rotation:y", 0.0, 0.4))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := Office80Brandt.step_of(event)
		if step != 0:
			_at = clampi(_at + step, 0, _stands.size() - 1)
		elif Office80Brandt.acts(event):
			var stand := _stands[_at]
			sound("office80_desk_glass_tap", stand.position, -18.0, 0.6)
			Office80Brandt.ease_in(stand, ^"rotation:y", 0.0 if stand.rotation.y > 1.6 else PI, 0.5))
	set_process(false)


func _process(delta: float) -> void:
	_slide = lerpf(_slide, _stands[_at].position.x, 1.0 - exp(-9.0 * delta))
	_look()


func _look() -> void:
	var eye := Vector3(_slide, TOP + 0.13, 0.50)
	_station.aim(global_transform * Transform3D(Basis.looking_at(Vector3(_slide, TOP + 0.085, 0.1) - eye), eye))
