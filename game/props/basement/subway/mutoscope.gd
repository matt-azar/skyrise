extends Prop
## A penny picture machine. Its cards show a car coming into a station, and somebody
## on the platform who gets nearer to whoever is looking.

const SHEET := "res://art/textures/subway_mutoscope.webp"
const CARDS := 40
const PER_SECOND := 9.0

var _station: PropStation
var _card: MeshInstance3D
var _paper: StandardMaterial3D
var _crank: Node3D
var _whir: AudioStreamPlayer3D
var _at := 0.0
var _ended := false


func _ready() -> void:
	_paper = StandardMaterial3D.new()
	_paper.albedo_texture = load(SHEET)
	_paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paper.uv1_scale = Vector3(1.0 / 8.0, 1.0 / 5.0, 1)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.2, 0.15)
	quad.material = _paper
	_card = part(quad, Vector3(0, 1.36, -0.07))
	_card.rotation.x = -0.35
	_crank = pivot(Vector3(0.24, 1.02, 0.0))
	box(Vector3(0.02, 0.14, 0.02), Vector3(0.02, 0.06, 0), "brass", _crank)
	cylinder(0.014, 0.08, Vector3(0.06, 0.12, 0), "#14110f r0.4", _crank).rotation.z = PI / 2.0
	words("THE ARRIVAL", 0.055, Vector3(0, 1.74, 0.07), Color("d9b45e"), "serif_bold")
	_whir = loop("loop_subway_mutoscope", Vector3(0, 1.2, 0), -9.0, 8.0)
	_station = station("Look into the machine", "Hold [Space]  Turn the crank     [Esc]  Leave", Vector3(0.5, 0.7, 0.5), Vector3(0, 1.25, 0.1), Vector3(0, 1.45, 0.17), Vector3(0, 1.36, -0.07))
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void:
		_at = 0.0
		_ended = false
		_show()
		sound("subway_coin", Vector3(0, 1.0, 0.2), -10.0)
		set_process(true))
	_station.finished.connect(func() -> void:
		_whir.stop()
		set_process(false))
	set_process(false)
	_show()


func _show() -> void:
	var card := mini(int(_at), CARDS - 1)
	@warning_ignore("integer_division")
	_paper.uv1_offset = Vector3((card % 8) / 8.0, (card / 8) / 5.0, 0)


func _process(delta: float) -> void:
	var turning := _station.is_held() and _at < CARDS
	if turning != _whir.playing:
		_whir.playing = turning
	if turning:
		_at += delta * PER_SECOND
		_crank.rotation.x -= delta * 5.0
		_show()
		if _at >= CARDS and not _ended:
			_ended = true
			Captions.say(self, "The last card shows somebody bent over a machine like this one, from behind.")
			fact("subway_mutoscope")
