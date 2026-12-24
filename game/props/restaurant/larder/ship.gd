extends Prop
## A ship in a bottle. She is never quite as she was the last time.

const HEADINGS: Array[float] = [0.0, 0.5, 2.7, 3.4, -0.6]
const SAYS: Array[String] = [
	"A three-master in a bottle, bound for the cork.", "She has changed course a little.", "She has turned round. She is sailing for the bottom of the bottle.",
	"There is a light in the stern cabin.", "Her sails are full. You can feel nothing."]

var looks := 0

var _ship: Node3D
var _light: MeshInstance3D
var _station: PropStation


func _ready() -> void:
	remember()
	_ship = pivot(Vector3(0.0, 0.085, 0))
	_build_ship()
	# The bottle is drawn last, round everything.
	var glass := lathe([Vector2(0, 0), Vector2(0.05, 0.002), Vector2(0.06, 0.014), Vector2(0.06, 0.19), Vector2(0.045, 0.225), Vector2(0.02, 0.25), Vector2(0.0175, 0.31), Vector2(0.021, 0.313), Vector2(0.021, 0.325), Vector2(0.015, 0.325)], Vector3(0.14, 0.1, 0), "#b9d8c4 r0.03 a0.16")
	glass.rotation.z = PI / 2.0
	cylinder(0.0145, 0.035, Vector3(-0.185, 0.1, 0), "#a5794b r0.8").rotation.z = PI / 2.0
	_station = station("Look into the bottle", "[Q]  Step back", Vector3(0.36, 0.16, 0.16), Vector3(0, 0.1, 0), Vector3(-0.02, 0.17, 0.31), Vector3(0.02, 0.1, 0))
	_station.field_of_view = 45.0
	_station.began.connect(func() -> void: Captions.say(self, SAYS[looks % SAYS.size()]))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"extra"):
			_station.leave())
	_station.finished.connect(_change_later)
	_show()
	Blocks.light_from_probes(self)


func _build_ship() -> void:
	var sea := RestLarderMold.new()
	sea.grid(9, 15, Transform3D.IDENTITY, func(i: int, j: int) -> Vector3:
			var x := (j / 14.0 - 0.5) * 0.21
			var z := (i / 8.0 - 0.5) * 0.105
			return Vector3(x + 0.03, 0.0032 * sin(x * 110.0 + z * 40.0) + 0.0018 * sin(z * 170.0), z * sqrt(maxf(1.0 - pow(x / 0.13, 6.0), 0.1))), func(i: int, j: int) -> Color:
			return Color("1c5a62").lerp(Color("cfe6df"), 0.75 if (i * 5 + j * 3) % 11 == 0 else 0.12 * (j % 3)))
	part(sea.mesh(RestLarderMold.paint(0.2)), Vector3(0, 0.085, 0))
	var mold := RestLarderMold.new()
	mold.grid(7, 9, Transform3D.IDENTITY, func(i: int, j: int) -> Vector3: # The hull.
			var x := (0.5 - i / 6.0) * 0.095
			var a := PI * j / 8.0
			var fat := 0.0125 * sqrt(maxf(1.0 - pow(absf(x) / 0.05, 3.0), 0.03))
			return Vector3(x, 0.013 - sin(a) * 0.014 + 0.004 * pow(x / 0.05, 2.0), cos(a) * fat), func(_i: int, j: int) -> Color:
			return Color("2a1a12") if j > 1 and j < 7 else Color("d8c79a"))
	mold.add(Shapes.prism(PackedVector2Array([Vector2(-0.046, -0.008), Vector2(0.03, -0.0115), Vector2(0.05, 0), Vector2(0.03, 0.0115), Vector2(-0.046, 0.008)]), 0.001, null), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.0125, 0)), Color("a5794b"))
	for i: int in 3:
		var x: float = [-0.028, 0.003, 0.031][i]
		var tall: float = [0.05, 0.062, 0.054][i]
		mold.add(Shapes.tube(PackedVector3Array([Vector3(x, 0.01, 0), Vector3(x, 0.01 + tall, 0)]), 0.0009, null, 5), Transform3D.IDENTITY, Color("5a3a22"))
		for k: int in 3:
			var y := 0.021 + (tall - 0.014) * k / 3.0
			var wide := 0.017 - 0.0035 * k
			var high := (tall - 0.014) / 3.0 * 0.92
			for face: int in 2: # Seen from both sides.
				mold.grid(4, 5, Transform3D.IDENTITY, func(p: int, q: int) -> Vector3:
						var across := (q / 4.0 - 0.5) * 2.0 * (1.0 if face == 0 else -1.0)
						var up := p / 3.0
						return Vector3(x + 0.0055 * sin(up * PI) * (1.0 - across * across * 0.6), y + high * up, across * wide * (1.0 - 0.14 * up)), func(_p: int, _q: int) -> Color: return Color("f0e6cc"))
	mold.add(Shapes.tube(PackedVector3Array([Vector3(0.042, 0.014, 0), Vector3(0.064, 0.021, 0)]), 0.0008, null, 5), Transform3D.IDENTITY, Color("5a3a22"))
	mold.add(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.008, 0.002), Vector2(0, 0.005)]), 0.0006, null), Transform3D(Basis.IDENTITY, Vector3(0.003, 0.072, 0)), Color("14565c"))
	part(mold.mesh(RestLarderMold.paint(0.7)), Vector3.ZERO, _ship)
	_light = box(Vector3(0.001, 0.0026, 0.006), Vector3(-0.0475, 0.0125, 0), "#ffc46a g3", _ship)


func _change_later() -> void:
	var home := Personne.of(self)
	if home == null:
		return
	home.when_unseen(self, Vector3(0, 0.1, 0), func() -> void:
		looks += 1
		_show())


func _show() -> void:
	_ship.rotation = Vector3(0.05, HEADINGS[looks % HEADINGS.size()], 0.04)
	_light.visible = looks % SAYS.size() == 3


func capture() -> Dictionary:
	return {"looks": looks}


func restore(state: Dictionary) -> void:
	looks = int(state.get("looks", 0))
	_show()
