extends Prop
## The swinging sign, with "a poverty-stricken sort of creak to it".

var _board: Node3D
var _clock := 0.0
var _creak := 2.0
var _check := 0.0


func _ready() -> void:
	_board = pivot(Vector3(0, -0.01, 0.52))
	var frame: Array = [HotelParts.box(0.035, 0.74, 0.58, 0, -0.83, 0, "#1d1712 r0.85"), HotelParts.box(0.05, 0.04, 0.62, 0, -0.11, 0, "#2a2018 r0.8"), HotelParts.box(0.05, 0.04, 0.62, 0, -0.85, 0, "#2a2018 r0.8")]
	for z: float in [-0.2, 0.2]:
		frame.append(HotelParts.tube([Vector3(0, 0.0, z), Vector3(0, -0.09, z)] as Array[Vector3], 0.006, MobyInnParts.IRON))
	part(HotelParts.shared("moby_inn_sign", func() -> Array: return frame), Vector3.ZERO, _board)
	for side: float in [-1.0, 1.0]:
		MobyInnParts.panel(self, Vector2(0.56, 0.70), Vector3(side * 0.0185, -0.46, 0), MobyInnParts.picture("sign", 0.85), _board).rotation.y = side * PI / 2.0
	handle("Read the sign", Vector3(0.2, 0.8, 0.62), Vector3(0, -0.47, 0.52), func(_player: Player) -> void:
		sound("moby_inn_creak_2", Vector3(0, 0, 0.5), -8.0)
		Captions.say(self, "“Coffin?—Spouter?—Rather ominous in that particular connexion, thought I.”"))


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		if not MobyInnParts.player_near(self, 13.0):
			_check = 1.5
			return
	elif _check > 0.5:
		return
	_clock += delta
	_board.rotation.z = 0.05 * sin(_clock * 1.7) + 0.03 * sin(_clock * 2.9 + 1.0)
	_creak -= delta
	if _creak <= 0.0:
		_creak = randf_range(3.0, 8.0)
		sound("moby_inn_creak_%d" % (randi() % 3), Vector3(0, 0, 0.5), -15.0, randf_range(0.8, 1.0))
