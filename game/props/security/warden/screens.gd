extends Prop
## The warden's own three screens. The middle one follows a camera of the
## player's choice, with its neighbors on either side. Only stills are shown
## while nobody sits at it.

const GLASS := Vector2(0.68, 0.425)
const HIGH := 1.22
const ACROSS := 0.8
const HINT_CHOOSE := "[A] [D] Camera   [W] [S] Floor   [Space] Look around"
const HINT_LOOK := "[Arrows] Look around   [Q] Closer   [Space] Done"

var net: SecurityNet
var chosen := 0

var _station: PropStation
var _view: SecurityView
var _stills: Array[MeshInstance3D] = []
var _title: Label3D
var _is_looking := false
var _is_near := false


func _ready() -> void:
	remember()
	net = SecurityNet.of(self)
	chosen = maxi(net.index_of("office/kitchen"), 0)
	for i: int in 3:
		var glass := QuadMesh.new()
		glass.size = GLASS
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color("101614")
		glass.material = paint
		var still := part(glass, Vector3((i - 1) * ACROSS, HIGH, 0.119))
		still.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stills.append(still)
	_view = SecurityView.new()
	_view.size = GLASS
	_view.position = Vector3(0, HIGH, 0.121)
	_view.hide()
	add_child(_view)
	_title = words("", 0.026, Vector3(0, 1.51, 0.118), Color("1c1408"), "sign")
	_station = station("Watch the private screens", HINT_CHOOSE, Vector3(2.4, 0.6, 0.12), Vector3(0, HIGH, 0.12), Vector3(0, 1.32, 1.2), Vector3(0, 1.2, 0.1))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		set_process(true)
		choose(chosen))
	_station.finished.connect(_on_left)
	set_process(false)
	if net.is_loaded:
		_show()
	else:
		net.loaded.connect(func() -> void: net.when_unpacked(_three(), _show), CONNECT_ONE_SHOT)


func choose(index: int) -> void:
	chosen = posmod(index, net.cameras.size())
	_show()
	if _station.in_use():
		_view.show()
		_view.show_camera(chosen)
		net.watch(chosen)


## The cameras on the screens, from left to right.
func _three() -> Array[int]:
	var three: Array[int] = []
	for i: int in 3:
		three.append(posmod(chosen + i - 1, net.cameras.size()))
	return three


func _show() -> void:
	var three := _three()
	for i: int in 3:
		var index := three[i]
		var paint := (_stills[i].mesh as QuadMesh).material as StandardMaterial3D
		var picture := net.still(index)
		paint.albedo_texture = picture
		paint.albedo_color = Color(0.85, 0.95, 0.9) if picture != null else Color("16201d")
	_title.text = (SecurityNet.title_of(net.cameras[chosen]) + "   " + String(net.cameras[chosen].name)).left(44)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and _station.is_held():
		_look_around(not _is_looking)
	elif _is_looking:
		if event.is_action_pressed(&"extra"):
			_is_near = not _is_near
			_view.picture.magnify(2.2 if _is_near else 1.0 / 2.2)
			sound("click", Vector3(0, HIGH, 0.1), -16.0, 1.3)
	else:
		for key: Array in [[&"left", -1], [&"right", 1]]:
			if event.is_action_pressed(key[0], true):
				_step(chosen + int(key[1]))
		for key: Array in [[&"forward", 1], [&"back", -1]]:
			if event.is_action_pressed(key[0]):
				_step(_next_floor(int(key[1])))


func _step(to: int) -> void:
	sound("click", Vector3(0, 0.7, 0.2), -14.0)
	choose(to)


## The first camera of the next floor, or of the one before.
func _next_floor(way: int) -> int:
	var count := net.cameras.size()
	var index := chosen
	while net.cameras[index].floor == net.cameras[chosen].floor and index - chosen > -count and index - chosen < count:
		index = posmod(index + way, count)
	var found: String = net.cameras[index].floor
	while way < 0 and index > 0 and net.cameras[index - 1].floor == found:
		index -= 1
	return index


func _look_around(now: bool) -> void:
	_is_looking = now
	if _is_near and not now:
		_is_near = false
		_view.picture.magnify(1.0 / 2.2)
	_station.say_hint(HINT_LOOK if now else HINT_CHOOSE)
	sound("security_gate_switch", Vector3(0, 0.7, 0.2), -14.0)


func _process(delta: float) -> void:
	if _is_looking:
		_view.look(_station.stick() * 32.0 * delta)


func _on_left() -> void:
	set_process(false)
	_is_looking = false
	_is_near = false
	_station.hint = HINT_CHOOSE
	_view.hide()
	_view.rest()
	net.watch(-1)


func capture() -> String:
	return net.cameras[chosen].key


func restore(state: Variant) -> void:
	chosen = maxi(net.index_of(String(state)), 0)
	if net.is_loaded:
		_show()
