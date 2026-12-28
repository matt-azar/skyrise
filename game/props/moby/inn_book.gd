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
	const HIDE := "#3a2119 r0.7"
	# Two boards in old calf, brass at the corners, and a round spine between them.
	var binding := pivot(Vector3.ZERO)
	box(Vector3(0.30, 0.007, 0.21), Vector3(0, 0.0035, 0), HIDE, binding)
	cylinder(0.008, 0.212, Vector3(0, 0.008, 0), HIDE, binding).rotation.x = PI / 2.0
	for x: float in [-0.143, 0.143]:
		for z: float in [-0.098, 0.098]:
			box(Vector3(0.016, 0.0016, 0.016), Vector3(x, 0.0076, z), "#8a6a34 r0.4 m0.8", binding)
	HauntedSleep.fuse(binding)
	_left = pivot(Vector3(-0.071, 0.012, 0))
	_right = pivot(Vector3(0.071, 0.012, 0))
	for half: Node3D in [_left, _right]:
		var page := HotelParts.shared("moby_inn_pages", func() -> Array:
			# A leaf block that bows up from the gutter and falls away at the fore edge, with two columns of print.
			var side := PackedVector2Array([Vector2(-0.069, 0), Vector2(0.069, 0), Vector2(0.065, 0.8), Vector2(0.048, 1.0), Vector2(-0.048, 1.0), Vector2(-0.065, 0.8)])
			var out: Array = [[Shapes.prism(side, 0.195, Blocks.material("#d9cdae r0.95")), Transform3D.IDENTITY]]
			for c: float in [-0.023, 0.023]:
				for i: int in 10:
					var long := 0.038 if (i + int(c > 0.0) * 3) % 7 != 5 else 0.022
					out.append(HotelParts.box(long, 0.004, 0.0028, c - (0.038 - long) / 2.0, 1.0, -0.081 + i * 0.018, "#6a5f4c r1"))
			return out)
		part(page, Vector3.ZERO, half)
	_leaf = pivot(Vector3(0, 0.02, 0))
	box(Vector3(0.136, 0.0008, 0.193), Vector3(0.069, 0, 0), "#e2d8bc r0.95", _leaf)
	_leaf.hide()
	_station = station("Count the pages", "Hold [Space]  Count", Vector3(0.34, 0.12, 0.25), Vector3(0, 0.05, 0), Vector3(0, 0.62, 0.42), Vector3(0, 0.02, 0))
	_station.field_of_view = 40.0
	_station.began.connect(func() -> void:
		set_process(true)
		Captions.say(self, "Queequeg counts the pages “with deliberate regularity,” fifty at a time."))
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
		Captions.say(self, "Twelve more, and that is the end. The book has six hundred and twelve pages.")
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
