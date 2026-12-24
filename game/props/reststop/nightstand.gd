extends Prop
## A nightstand with a clock that is always about to change, and a drawer with
## a book in it.

@export var text := "reststop/book"

var _drawer: Node3D
var _open := false
var _book: RestStopPaper
var _minutes: Label3D
var _seen := 0.0
var _late := false


func _ready() -> void:
	remember()
	_drawer = pivot(Vector3(0, 0.40, 0))
	rounded(Vector3(0.40, 0.14, 0.02), 0.006, Vector3(0, 0, 0.19), "#5a3a22 r0.5", _drawer)
	box(Vector3(0.38, 0.012, 0.32), Vector3(0, -0.055, 0.02), "#7a5a3a r0.8", _drawer)
	cylinder(0.012, 0.025, Vector3(0, 0, 0.21), "chrome", _drawer).rotation.x = PI / 2.0
	_book = RestStopPaper.new()
	_book.text = text
	_drawer.add_child(_book)
	_book.position = Vector3(0, -0.02, 0.05)
	_book.scale = Vector3.ONE * 0.9
	box(Vector3(0.21, 0.022, 0.27), Vector3(0, -0.036, 0.05), "#12605e r0.6", _drawer)
	_book.enabled = false
	handle("Open the drawer", Vector3(0.42, 0.15, 0.06), Vector3(0, 0, 0.2), func(_player: Player) -> void: _slide(not _open), _drawer)
	# A clock with leaves that turn over.
	rounded(Vector3(0.17, 0.085, 0.09), 0.012, Vector3(-0.1, 0.595, -0.08), "#e2ded0 r0.4")
	box(Vector3(0.14, 0.055, 0.004), Vector3(-0.1, 0.597, -0.034), "#0c0f10 r0.3")
	_minutes = words("2:41", 0.045, Vector3(-0.1, 0.597, -0.031), Color(0.95, 0.55, 0.25), "sign")
	handle("Look at the clock", Vector3(0.18, 0.1, 0.1), Vector3(-0.1, 0.6, -0.08), func(_player: Player) -> void:
		Captions.say(self, "2:42. No, 2:41." if _late else "2:41."))


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	if state:
		_slide(true, true)


func _slide(now: bool, instant := false) -> void:
	_open = now
	_book.enabled = now
	if instant:
		_drawer.position.z = 0.24
		return
	sound("drawer_open" if now else "drawer_close", _drawer.position, -9.0)
	create_tween().tween_property(_drawer, "position:z", 0.24 if now else 0.0, 0.35).set_trans(Tween.TRANS_SINE)


## The minute goes by while nobody looks, and is put back the same way.
func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_in_frustum(global_position + Vector3.UP * 0.6):
		_seen = 0.0
		return
	_seen += delta
	if _seen > 6.0:
		_seen = 0.0
		_late = not _late
		_minutes.text = "2:42" if _late else "2:41"
