extends Prop
## A lit cabinet of small sets from Vesper's shows. Each one does something.

const SHOWS: Array[Array] = [["THE KEEPER", "Eleven seasons. The light was real. So was the sea."], ["NAME THAT ROOM", "The wheel always stopped on yours."], ["THE BUTTON HOUR", "Children adored it. Parents could not find it in the listings."],
		["ORBIT NINE", "Filmed here. Nobody recalls building the ship."], ["EVENING EDITION", "Still on. Still at six."], ["LAST FLOOR", "Cancelled before it aired. Highest rated show of the year."]]

var lit := true

var _movers: Array[Node3D] = []
var _light: OmniLight3D
var _strips: Array[MeshInstance3D] = []
var _switch: Interactable
var _spin: Array[float] = [0, 0, 0, 0, 0, 0]


func _ready() -> void:
	remember()
	for i: int in 6:
		var at := Vector3((i % 3 - 1) * 0.5, 1.33 if i < 3 else 0.88, 0.02)
		var stand := pivot(at)
		cylinder(0.17, 0.02, Vector3(0, 0.01, 0), "#8a5a34 r0.45", stand)
		var mover := pivot(Vector3(0, 0.02, 0), stand)
		_movers.append(mover)
		_build(i, mover, stand)
		box(Vector3(0.22, 0.032, 0.004), Vector3(0, -0.012, 0.186), "#b08a45 r0.35 m1", stand)
		words(SHOWS[i][0], 0.02, Vector3(0, -0.012, 0.189), Color("#14213d"), "sign", stand)
		handle("Touch " + String(SHOWS[i][0]).capitalize(), Vector3(0.42, 0.36, 0.36), at + Vector3(0, 0.16, 0), func(_player: Player) -> void:
			_spin[i] = 1.0
			sound("tv_wind", at, -12.0, 0.9 + i * 0.06)
			Captions.say(self, SHOWS[i][1]))
	for y: float in [1.76, 1.295]:
		_strips.append(box(Vector3(1.44, 0.012, 0.03), Vector3(0, y, 0.17), "#ffd9a0 g3"))
	_light = lamp(Vector3(0, 1.55, 0.35), Color("#ffd9a0"), 0.9, 2.2)
	_switch = handle("", Vector3(1.5, 0.3, 0.1), Vector3(0, 0.6, 0.22), func(_player: Player) -> void:
		lit = not lit
		sound("click", Vector3(0, 0.6, 0.2), -8.0)
		_show())
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()


func _show() -> void:
	_light.visible = lit
	for strip: MeshInstance3D in _strips:
		strip.visible = lit
	_switch.prompt = "Turn %s the cabinet lights" % ("off" if lit else "on")


func _process(delta: float) -> void:
	for i: int in 6:
		if _spin[i] <= 0.0:
			continue
		_spin[i] = maxf(_spin[i] - delta / 5.0, 0.0)
		match i:
			2:
				_movers[i].position.y = 0.02 + absf(sin(_spin[i] * 30.0)) * 0.03 * _spin[i]
			3:
				_movers[i].position.y = 0.02 + 0.09 * sin(PI * minf(_spin[i] * 1.0, 1.0))
				_movers[i].rotate_y(delta * 2.0 * _spin[i])
			_:
				_movers[i].rotate_y(delta * 5.0 * _spin[i])


func _build(i: int, mover: Node3D, stand: Node3D) -> void:
	match i:
		0:
			lathe([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.09, 0.03), Vector2(0, 0.04)], Vector3(0, 0.02, 0), "#5b5e63 r0.9", stand)
			lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.03, 0.17), Vector2(0, 0.17)], Vector3(0, 0.05, 0), "#d9cfb8 r0.6", stand)
			lathe([Vector2(0.041, 0.055), Vector2(0.0375, 0.095), Vector2(0.0385, 0.095), Vector2(0.042, 0.055)], Vector3(0, 0.05, 0), "#c9652a r0.6", stand)
			cylinder(0.022, 0.03, Vector3(0, 0.215, 0), "#ffd9a0 g3", mover)
			box(Vector3(0.018, 0.018, 0.05), Vector3(0, 0.215, 0.02), "#ffd9a0 g3", mover)
			lathe([Vector2(0.036, 0), Vector2(0, 0.03)], Vector3(0, 0.25, 0), "#14213d r0.4", stand)
		1:
			var wheel := pivot(Vector3(0, 0.15, 0), mover)
			for k: int in 12:
				var slice := pivot(Vector3.ZERO, wheel)
				slice.rotation.z = TAU * k / 12.0
				box(Vector3(0.056, 0.1, 0.012), Vector3(0, 0.055, 0), ["#c9652a r0.5", "#c79a3a r0.5", "#2f6f73 r0.5", "#d9cfb8 r0.5"][k % 4], slice)
			cylinder(0.02, 0.03, Vector3.ZERO, "#b08a45 r0.3 m1", wheel).rotation.x = PI / 2.0
			box(Vector3(0.02, 0.15, 0.02), Vector3(0, 0.075, -0.02), "#14213d r0.5", stand)
		2:
			box(Vector3(0.24, 0.12, 0.08), Vector3(0, 0.08, 0), "#7a2f22 r0.6", stand)
			for x: float in [-0.105, 0.105]:
				box(Vector3(0.03, 0.14, 0.08), Vector3(x, 0.2, 0), "#7a2f22 r0.6", stand)
			box(Vector3(0.24, 0.035, 0.08), Vector3(0, 0.285, 0), "#c79a3a r0.6", stand)
			for x: float in [-0.04, 0.04]:
				ball(0.026, Vector3(x, 0.17, 0), "#e8d0a8 r0.8" if x < 0 else "#b8c8a0 r0.8", mover)
				for eye: float in [-0.009, 0.009]:
					ball(0.005, Vector3(x + eye, 0.175, 0.024), "#0f1013 r0.2", mover)
		3:
			lathe([Vector2(0, 0), Vector2(0.12, 0.025), Vector2(0.125, 0.032), Vector2(0.05, 0.05), Vector2(0.035, 0.075), Vector2(0, 0.085)], Vector3(0, 0.08, 0), "#d9cfb8 r0.25 m0.5", mover)
			for k: int in 8:
				ball(0.007, Vector3(cos(TAU * k / 8.0) * 0.1, 0.112, sin(TAU * k / 8.0) * 0.1), "#ffae3c g2.5", mover)
			cylinder(0.006, 0.08, Vector3(0, 0.06, 0), "#5b5e63 r0.4", stand)
		4:
			box(Vector3(0.2, 0.05, 0.07), Vector3(0, 0.045, 0.02), "#a87044 r0.5", mover)
			for x: float in [-0.05, 0.05]:
				box(Vector3(0.04, 0.08, 0.02), Vector3(x, 0.08, -0.04), "#5c3828 r0.6", mover)
			box(Vector3(0.26, 0.17, 0.008), Vector3(0, 0.1, -0.09), "#14213d r0.7", mover)
			ball(0.03, Vector3(0, 0.12, -0.085), "#d06a28 r0.4 g0.6", mover)
		5:
			box(Vector3(0.09, 0.26, 0.09), Vector3(0, 0.14, 0), "#26282d r0.4", mover)
			for k: int in 21:
				box(Vector3(0.012, 0.012, 0.092), Vector3((k % 3 - 1) * 0.026, 0.05 + (k / 3) * 0.032, 0), "#ffd890 g2.5" if k == 16 else "#3a3f48 r0.3", mover)
