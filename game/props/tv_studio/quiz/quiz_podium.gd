extends Prop
## One of the three podiums. The player's is the middle one, and starts the
## show. The other two are taken.

@export var place := 1

var show: QuizShow
var stand: PropStation

var _score: Label3D
var _own: Label3D
var _dome: MeshInstance3D
var _lit: MeshInstance3D
var _light := 0.0
var _name: Label3D


func _ready() -> void:
	QuizSet.join(self, &"quiz_podium_%d" % place)
	var tint := QuizSet.COLORS[place]
	_name = words(QuizSet.NAMES[place], 0.1, Vector3(0, 0.86, 0.318), QuizSet.CREAM, "bold")
	_score = words("L", 0.27, Vector3(0, 0.655, 0.318), tint, "bold")
	_own = words("L", 0.07, Vector3(0.3, 1.142, 0.014), tint, "bold")
	_own.rotation = Vector3(-0.873, PI, 0)
	var rim: Array[Vector3] = [Vector3(-0.5, 0.06, 0.3), Vector3(-0.5, 0.98, 0.3), Vector3(0.5, 0.98, 0.3), Vector3(0.5, 0.06, 0.3)]
	QuizSet.bulbs(self, QuizSet.along(rim, 0.092), Color("#ffd9a0"), 0.034)
	_dome = part(Shapes.sphere(Vector3(0.13, 0.11, 0.13), Blocks.material("#c03020 r0.25")), Vector3(0, 1.1, -0.1))
	_lit = part(Shapes.sphere(Vector3(0.132, 0.112, 0.132), Blocks.material("#ff3a24 g3")), Vector3(0, 1.1, -0.1))
	_lit.hide()
	handle("Press the buzzer", Vector3(0.2, 0.16, 0.2), Vector3(0, 1.12, -0.1), func(_player: Player) -> void: buzz())
	if place == 1:
		stand = station_behind()
		show = QuizShow.new(stand, self)
		add_child(show)
	set_process(false)


func station_behind() -> PropStation:
	var made := station("Play Top Floor", "[Space]  Skip ahead   [Esc]  Leave the show", Vector3(1.0, 0.5, 0.16), Vector3(0, 0.85, -0.33), Vector3(0, 1.74, -0.72), Vector3(0, 1.9, 6.0))
	QuizSet.face_back(made)
	return made


## The buzzer sounds and this podium lights up for a moment.
func buzz() -> void:
	_light = 1.4
	_lit.show()
	set_process(true)
	sound("tv_quiz_buzz", Vector3(0, 1.1, 0), -8.0, [1.26, 1.0, 0.8][place])


func quiz_levels(levels: Array[int]) -> void:
	_score.text = QuizSet.floor_name(levels[place])
	_own.text = _score.text


func _process(delta: float) -> void:
	_light -= delta
	_name.modulate = QuizSet.CREAM * (2.0 if fmod(_light, 0.3) > 0.15 else 1.0)
	_dome.position.y = 1.1 - maxf(_light - 1.25, 0.0) * 0.15
	if _light <= 0.0:
		_lit.hide()
		_name.modulate = QuizSet.CREAM
		set_process(false)
