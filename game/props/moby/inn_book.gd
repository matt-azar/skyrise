class_name MobyInnBook
extends Prop
## "The marvellous book". Queequeg counts its pages fifty at a time, with a whistle at
## each fifty, and starts again at one.

const WHOLE := 612 # Pages.
const FIFTY := 50

var counted := 0 ## Pages turned, all together.

var _station: PropStation
var _leaf: Node3D
var _left: Node3D
var _right: Node3D
var _next := 0.0
var _pace := 0.16


func _ready() -> void:
	remember()
	rounded(Vector3(0.30, 0.012, 0.21), 0.004, Vector3(0, 0.006, 0), "#3a2119 r0.7")
	_left = pivot(Vector3(-0.071, 0.012, 0))
	_right = pivot(Vector3(0.071, 0.012, 0))
	for half: Node3D in [_left, _right]:
		var page := HotelParts.shared("moby_inn_pages", func() -> Array:
			var out: Array = [HotelParts.box(0.138, 1.0, 0.195, 0, 0, 0, "#d9cdae r0.95")]
			for i: int in 13:
				out.append(HotelParts.box(0.11 if i % 5 != 4 else 0.07, 0.004, 0.0035, 0 if i % 5 != 4 else -0.02, 1.0, -0.078 + i * 0.013, "#6a5f4c r1"))
			return out)
		part(page, Vector3.ZERO, half)
	_leaf = pivot(Vector3(0, 0.02, 0))
	box(Vector3(0.136, 0.0008, 0.193), Vector3(0.069, 0, 0), "#e2d8bc r0.95", _leaf)
	_leaf.hide()
	_station = station("Count the pages", "Hold [Space]  Count", Vector3(0.34, 0.12, 0.25), Vector3(0, 0.05, 0), Vector3(0, 0.62, 0.42), Vector3(0, 0.02, 0))
	_station.field_of_view = 40.0
	_station.began.connect(func() -> void:
		set_process(true)
		Captions.say(self, "He counts them “with deliberate regularity.” Fifty at a time. It is a good way to do it."))
	_station.finished.connect(func() -> void:
		_leaf.hide()
		set_process(false))
	set_process(false)
	_show()


func capture() -> Variant:
	return counted


func restore(state: Variant) -> void:
	counted = int(state)
	_show()


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0 or not _station.is_held():
		return
	if counted >= WHOLE:
		counted = 0
		_show()
		_next = 1.0
		return
	counted += 1
	_next = _pace
	_leaf.show()
	var tween := create_tween()
	tween.tween_property(_leaf, "rotation:z", PI - 0.05, _pace * 0.9).from(0.05)
	if counted % 2 == 1:
		sound("page", Vector3(0, 0.05, 0), -14.0, randf_range(0.95, 1.2))
	_show()
	var here := (counted - 1) % FIFTY + 1
	if counted >= WHOLE:
		Captions.say(self, "Twelve. That is the end of it. Twelve fifties and twelve, and nobody could tell you what it was about.")
		fact("moby_inn_book")
		_next = 3.0
	elif here == FIFTY:
		_next = 2.2
		sound("moby_inn_whistle", Vector3(0, 0.4, 0), -6.0)
		var fifties := counted / FIFTY
		Captions.say(self, "Fifty.  (“A long-drawn gurgling whistle of astonishment.”)" if fifties == 1 else "Fifty. That makes %d fifties." % fifties, 2.0)
	else:
		Captions.say(self, str(here), 0.5)


func _show() -> void:
	var part_read := float(counted) / WHOLE
	_left.scale.y = 0.004 + part_read * 0.034
	_right.scale.y = 0.004 + (1.0 - part_read) * 0.034
	_leaf.position.y = 0.013 + maxf(_left.scale.y, _right.scale.y)
