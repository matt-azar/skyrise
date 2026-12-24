extends Prop
## A telephone receiver joined to a microphone in the water. It hears everything.

var _station: PropStation
var _receiver: Node3D
var _water: AudioStreamPlayer3D
var _next := 0.0


func _ready() -> void:
	words("LISTEN TO\nTHE POOL", 0.034, Vector3(0, 0.52, 0.069), Color("7fb9e0"), "round")
	words("A microphone hangs in lane 2.", 0.016, Vector3(0, 0.425, 0.069), Color("f1ece0"), "sign_light")
	_receiver = pivot(Vector3(0, 0.215, 0.115))
	rounded(Vector3(0.035, 0.2, 0.03), 0.013, Vector3(0, 0, 0.0), GymClub.INK, _receiver)
	for y: float in [-0.09, 0.09]:
		cylinder(0.031, 0.03, Vector3(0, y, -0.012), GymClub.INK, _receiver).rotation.x = PI / 2.0
	tube([Vector3(0, -0.115, 0.1), Vector3(-0.02, -0.22, 0.1), Vector3(-0.08, -0.25, 0.08), Vector3(-0.1, -0.12, 0.06), Vector3(-0.1, 0.02, 0.05)] as Array[Vector3], 0.005, "#17191d r0.6").position = Vector3(0, 0.215, 0)
	_station = station("Listen", "[Esc]  Hang up", Vector3(0.34, 0.66, 0.24), Vector3(0, 0.3, 0.1), Vector3(-0.35, 0.5, 0.72), Vector3(-1.6, 0.75, -1.4))
	_station.field_of_view = 62.0
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_water = loop("loop_gym_pool_hydrophone", Vector3(0, 0.4, 0.4), 2.0, 5.0)
	set_process(false)


func _on_began() -> void:
	sound("gym_pool_click", Vector3(0, 0.2, 0.1), -8.0)
	_receiver.hide()
	_water.play()
	_next = 3.5
	set_process(true)


func _on_finished() -> void:
	_water.stop()
	_receiver.show()
	sound("gym_pool_click", Vector3(0, 0.2, 0.1), -6.0, 0.9)
	set_process(false)


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	var ivy := GymPool.of(self).ivy
	if ivy.is_swimming():
		_next = GymPoolIvy.STROKE
		sound("gym_pool_kick", Vector3(0, 0.4, 0.4), 0.0, randf_range(0.92, 1.0))
	else:
		_next = randf_range(4.0, 9.0)
		sound("gym_pool_drop", Vector3(0, 0.4, 0.4), -8.0, randf_range(0.6, 0.9))
