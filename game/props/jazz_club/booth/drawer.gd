class_name LullBoothDrawer
extends Node3D
## A drawer that slides out of a solid piece of furniture, with something in it. The origin
## is the middle of its closed front. It keeps its own state.

const COPPER := "#c77a55 r0.3 m0.9"
const INSIDE := "#6a4a32 r0.8"

var is_open := false

var _prop: Prop
var _slide: Node3D
var _handle: Interactable
var _size := Vector3.ZERO
var _inside: Node3D
var _line := ""


## Adds a drawer to a prop. `size` is the front's width and height, and how far it goes in.
## `what` is what lies in it, and `line` what the player thinks of that.
static func add(prop: Prop, id: String, at: Vector3, size: Vector3, material: String, what := "", line := "") -> LullBoothDrawer:
	var made := LullBoothDrawer.new()
	made.name = "Drawer" + id
	made.position = at
	made._prop = prop
	made._size = size
	made._line = line
	prop.add_child(made)
	made._build(material, what)
	return made


func _build(material: String, what: String) -> void:
	add_to_group(FloorManager.PERSIST)
	_slide = _prop.pivot(Vector3.ZERO, self)
	var w := _size.x
	var h := _size.y
	_prop.rounded(Vector3(w, h, 0.02), 0.004, Vector3(0, 0, 0.002), material, _slide)
	for side: float in [-1.0, 1.0]:
		_prop.box(Vector3(w - 0.03, 0.005, 0.003), Vector3(0, side * (h / 2.0 - 0.018), 0.0125), COPPER, _slide)
		_prop.box(Vector3(0.005, h - 0.034, 0.003), Vector3(side * (w / 2.0 - 0.017), 0, 0.0125), COPPER, _slide)
	_prop.rounded(Vector3(minf(w * 0.34, 0.12), 0.012, 0.014), 0.004, Vector3(0, h * 0.12, 0.03), COPPER, _slide)
	for side: float in [-1.0, 1.0]:
		_prop.box(Vector3(0.008, 0.008, 0.016), Vector3(side * minf(w * 0.12, 0.042), h * 0.12, 0.02), COPPER, _slide)
	_handle = _prop.handle("Open the drawer", Vector3(w, h, 0.05), Vector3(0, 0, 0.02), func(_by: Player) -> void: move(not is_open), _slide)
	_inside = _prop.pivot(Vector3(0, -h / 2.0 + 0.02, -_size.z / 2.0), _slide)
	_prop.box(Vector3(w - 0.04, 0.008, _size.z), Vector3.ZERO, INSIDE, _inside)
	for side: float in [-1.0, 1.0]:
		_prop.box(Vector3(0.01, h * 0.62, _size.z), Vector3(side * (w / 2.0 - 0.022), h * 0.3, 0), INSIDE, _inside)
	_prop.box(Vector3(w - 0.04, h * 0.62, 0.01), Vector3(0, h * 0.3, -_size.z / 2.0), INSIDE, _inside)
	_fill(what, w - 0.07, _size.z - 0.03)
	_inside.visible = false


func move(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the drawer" if now else "Open the drawer"
	var goal := _size.z * 0.8 if now else 0.0
	_inside.visible = true
	if instant:
		_slide.position.z = goal
		_inside.visible = now
		return
	Sounds.play(self, "jazz_desk_drawer", Vector3.ZERO, -10.0, (1.0 if now else 1.12) * randf_range(0.95, 1.05))
	if now and not _line.is_empty():
		Captions.say(self, _line)
	var tween := create_tween()
	tween.tween_property(_slide, "position:z", goal, 0.45).set_trans(Tween.TRANS_SINE)
	if not now:
		tween.tween_callback(func() -> void: _inside.visible = is_open)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	move(bool(state), true)


func _fill(what: String, w: float, d: float) -> void:
	match what:
		"papers":
			for i: int in 5:
				var sheet := _prop.box(Vector3(minf(w * 0.7, 0.21), 0.004, minf(d * 0.8, 0.28)), Vector3(sin(i * 2.7) * w * 0.08, 0.007 + i * 0.004, 0), ["#efe6cf r0.9", "#e6dabd r0.9", "#dccfae r0.9"][i % 3], _inside)
				sheet.rotation.y = sin(i * 4.1) * 0.12
		"scores":
			for i: int in 4:
				var folder := _prop.box(Vector3(w * 0.42, 0.008, d * 0.8), Vector3((-1 if i % 2 else 1) * w * 0.24, 0.008 + i / 2 * 0.009, 0), ["#c9a878 r0.9", "#a9b4a6 r0.9", "#c98a72 r0.9", "#dccfae r0.9"][i], _inside)
				folder.rotation.y = sin(i * 3.3) * 0.03
				_prop.box(Vector3(0.12, 0.001, 0.05), folder.position + Vector3(0, 0.0047, d * 0.2), "#efe6cf r0.9", _inside)
		"spools":
			for i: int in 4:
				_prop.cylinder(0.036, 0.024, Vector3((i % 2 - 0.5) * 0.09, 0.017, (i / 2 - 0.5) * 0.09), "#c9c8c4 r0.3 m1", _inside)
				_prop.cylinder(0.025, 0.025, Vector3((i % 2 - 0.5) * 0.09, 0.018, (i / 2 - 0.5) * 0.09), "#a56a45 r0.3 m0.9", _inside)
		"blanks":
			for i: int in 4:
				var box_ := _prop.box(Vector3(minf(w, 0.31), 0.022, minf(d, 0.31)), Vector3(0, 0.016 + i * 0.023, 0), ["#b49a70 r0.92", "#8f9a8a r0.9"][i % 2], _inside)
				box_.rotation.y = sin(i * 2.2) * 0.03
			_prop.box(Vector3(0.12, 0.001, 0.07), Vector3(0, 0.0965, 0.04), "#e8dcbc r0.85", _inside)
		"cables":
			for i: int in 3:
				var ring: Array[Vector3] = []
				for j: int in 17:
					ring.append(Vector3(cos(TAU * j / 16.0) * (0.05 + i * 0.012), 0.012 + i * 0.012, sin(TAU * j / 16.0) * (0.05 + i * 0.012)))
				_prop.tube(ring, 0.006, ["#1a1714 r0.8", "#7a2f26 r0.7", "#1a1714 r0.8"][i], _inside)
		"needles":
			for i: int in 5:
				_prop.rounded(Vector3(0.05, 0.014, 0.036), 0.004, Vector3((i % 3 - 1) * 0.075, 0.012, (i / 3 - 0.5) * 0.08), ["#d9694f r0.4", "#c77a55 r0.3 m0.9", "#2b3a63 r0.4"][i % 3], _inside)
			_prop.cylinder(0.028, 0.045, Vector3(0.05, 0.026, 0.06), "#c9c2a8 r0.4", _inside)
		"sandwich":
			_prop.box(Vector3(0.18, 0.001, 0.16), Vector3(0, 0.006, 0), "#ece6d6 r0.9", _inside).rotation.y = 0.3
			for i: int in 3:
				_prop.rounded(Vector3(0.11, 0.013, 0.1), 0.005, Vector3(0, 0.013 + i * 0.013, 0), ["#c99a5c r0.9", "#b5503c r0.7", "#c99a5c r0.9"][i], _inside).rotation.y = 0.2
