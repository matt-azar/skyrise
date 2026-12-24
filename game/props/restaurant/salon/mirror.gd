class_name RestSalonMirror
extends Prop
## The mirror of the private salon. Ladies tried their diamonds on such glasses, and
## signed them. The player takes the ring from the dish and cuts lines by hand. They are
## saved. Now and then, while nobody looks, somebody answers in a word or two.

const GLASS := Vector2(1.5, 1.5)
const FOOT := 0.95 # The glass's lower edge.
const FACE := 0.052
const DISH := Vector3(0.38, 0.885, 0.13)
const STEP := 0.004 # Shortest piece of a line.
const PIECE := 90 # Points in a line before it is laid down and goes on in another.
const MOST := 6000 # Points kept.
const TICK := 5.0
const WAIT := 2 # Ticks before an answer.

## The player's lines.
var lines: Array[PackedVector2Array] = []
## How many answers have been cut.
var answered := 0

var _data: Dictionary
var _station: PropStation
var _mine: MeshInstance3D
var _theirs: MeshInstance3D
var _wet: MeshInstance3D # The line being drawn.
var _drawing := PackedVector2Array()
var _ring: Node3D
var _squeal: AudioStreamPlayer3D
var _pen := Vector2(0, 0.7)
var _down := false
var _loud := 0.0
var _cut := 0 # New lines since the last answer.
var _waited := 0


func _ready() -> void:
	remember()
	_data = Building.read_json(RestSalonScratches.DATA)
	var old: Array[PackedVector2Array] = []
	for entry: Dictionary in _data.old:
		old.append_array(RestSalonScratches.write(_data.letters, entry))
	for mark: String in _data.marks:
		old.append_array(RestSalonScratches.strokes(mark))
	_sheet(RestSalonScratches.mesh(old, 0.0025, 0.55), 0.0)
	await FloorManager.breathe(self)
	_theirs = _sheet(ArrayMesh.new(), 0.0006)
	_mine = _sheet(ArrayMesh.new(), 0.0012)
	_wet = _sheet(ArrayMesh.new(), 0.0016)
	_ring = _make_ring()
	_squeal = loop("loop_restaurant_salon_scratch", Vector3(0, 1.7, 0.1), -60.0, 9.0)
	_station = station("Try the ring on the glass", "Hold the mouse to scratch, or WASD and Space.   [Q]  Put the ring back",
			Vector3(GLASS.x, GLASS.y + 0.12, 0.2), Vector3(0, FOOT + GLASS.y / 2.0 - 0.05, 0.12), Vector3(0, 1.68, 1.12), Vector3(0, 1.66, 0))
	_station.wants_mouse = true
	_station.field_of_view = 68.0
	_station.began.connect(func() -> void:
		_down = false
		_move(_pen)
		set_process(true))
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	set_process(false)
	var timer := Timer.new()
	timer.wait_time = TICK
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)
	_show()


func _sheet(mesh: ArrayMesh, off: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = Vector3(0, FOOT, FACE + off)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end = 9.0
	add_child(node)
	return node


func _make_ring() -> Node3D:
	var node := pivot(DISH)
	var band := TorusMesh.new()
	band.inner_radius = 0.0085
	band.outer_radius = 0.0105
	band.rings = 24
	band.ring_segments = 8
	band.material = Blocks.material("#c79a4e r0.25 m0.9")
	part(band, Vector3.ZERO, node).rotation.x = PI / 2.0
	# The stone, eight-sided, its point outward.
	var stone := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0058, 0.005), Vector2(0.004, 0.0075), Vector2(0, 0.0078)]), Blocks.material("#e8f6ff r0.02 g0.35"), 8), Vector3(0, 0.0105, 0), node)
	stone.scale = Vector3.ONE * 1.25
	for i: int in 4:
		var way := Vector3(cos(i * TAU / 4.0), 0, sin(i * TAU / 4.0)) * 0.005
		tube([Vector3(0, 0.009, 0), Vector3(0, 0.011, 0) + way, Vector3(0, 0.0165, 0) + way * 1.4], 0.0007, "#c79a4e r0.25 m0.9", node)
	node.scale = Vector3.ONE * 1.5
	return node


func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var at: Variant = _under(motion.position)
		if at != null:
			_move(at)
		return
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		var at: Variant = _under(button.position)
		if at != null:
			if button.pressed: # Never a line from wherever the ring was before.
				_lift()
			_move(at)
		_press(button.pressed)
		return
	if event.is_action_pressed(&"extra"):
		_station.leave()


## Where the mouse meets the glass, or null.
func _under(at: Vector2) -> Variant:
	var camera := get_viewport().get_camera_3d()
	var glass := Plane(global_basis.z.normalized(), to_global(Vector3(0, 0, FACE)))
	var hit: Variant = glass.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return null
	var here := to_local(hit)
	return Vector2(here.x, here.y - FOOT)


## Brings the ring to a point on the glass, cutting on the way if it is pressed down.
func _move(at: Vector2) -> void:
	var inside := at.clamp(Vector2(-GLASS.x / 2.0 + 0.015, 0.015), Vector2(GLASS.x / 2.0 - 0.015, GLASS.y - 0.015))
	var moved := inside.distance_to(_pen)
	_pen = inside
	_ring.position = Vector3(inside.x, FOOT + inside.y, FACE + 0.026)
	_ring.rotation = Vector3(-PI / 2.0, 0.35, 0)
	if not _down:
		return
	if _drawing.is_empty() or _drawing[-1].distance_to(inside) >= STEP:
		_drawing.append(inside)
		_loud = clampf(_loud + moved * 9.0, 0.0, 1.0)
		if _drawing.size() >= PIECE:
			_lay()
			_drawing.append(inside)
		_wet.mesh = RestSalonScratches.mesh([_drawing], 0.0027, 1.0)


func _press(now: bool) -> void:
	if now and not _down:
		_drawing = PackedVector2Array([_pen])
	elif not now and _down:
		_lift()
	_down = now


func _lift() -> void:
	if _drawing.size() > 1:
		_lay()
		_cut += 1
		_waited = 0
	_drawing = PackedVector2Array()
	_wet.mesh = ArrayMesh.new()
	_down = false


## Adds the line being drawn to those that are kept. The oldest give way.
func _lay() -> void:
	if _drawing.size() < 2:
		return
	lines.append(_drawing)
	_drawing = PackedVector2Array()
	var total := 0
	for line: PackedVector2Array in lines:
		total += line.size()
	while total > MOST:
		total -= lines[0].size()
		lines.remove_at(0)
	_mine.mesh = RestSalonScratches.mesh(lines, 0.0027, 0.95)


func _stop() -> void:
	_lift()
	_loud = 0.0
	_squeal.stop()
	set_process(false)
	_ring.position = DISH
	_ring.rotation = Vector3(0.9, 0.5, 0)


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick != Vector2.ZERO: # Without a mouse.
		if _station.is_held() != _down:
			_press(_station.is_held())
		_move(_pen + Vector2(stick.x, -stick.y) * delta * 0.32)
	elif _down and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _station.is_held():
		_press(false)
	_loud = maxf(_loud - delta * 5.0, 0.0)
	if _loud > 0.02:
		_squeal.volume_db = linear_to_db(_loud) - 17.0
		_squeal.pitch_scale = 0.86 + _loud * 0.3 + _pen.y * 0.12
		if not _squeal.playing:
			_squeal.play(randf() * 3.0)
	elif _squeal.playing:
		_squeal.stop()


## Somebody answers, once the player has written something and looks away.
func _tick() -> void:
	var restaurant := Personne.of(self)
	if _cut == 0 or _station.in_use() or restaurant == null or answered >= (_data.answers as Array).size():
		return
	_waited += 1
	if _waited < WAIT or restaurant.is_watched(to_global(Vector3(0, 1.7, 0.1))):
		return
	answer()


func answer() -> void:
	answered = mini(answered + 1, (_data.answers as Array).size())
	_cut = 0
	_waited = 0
	_show()
	sound("restaurant_salon_slot", Vector3(0, 1.7, 0.1), -34.0, 2.6) # Not quite silent.


func _show() -> void:
	_mine.mesh = RestSalonScratches.mesh(lines, 0.0027, 0.95)
	var said: Array[PackedVector2Array] = []
	for i: int in answered:
		said.append_array(RestSalonScratches.write(_data.letters, _data.answers[i]))
	_theirs.mesh = RestSalonScratches.mesh(said, 0.0027, 0.95)
	if not _station.in_use():
		_ring.position = DISH
		_ring.rotation = Vector3(0.9, 0.5, 0)


## Lines are kept in tenths of a millimeter, which are short to write down.
func capture() -> Variant:
	var kept: Array = []
	for line: PackedVector2Array in lines:
		var flat: Array[int] = []
		for point: Vector2 in line:
			flat.append(roundi(point.x * 10000.0))
			flat.append(roundi(point.y * 10000.0))
		kept.append(flat)
	return {"lines": kept, "answered": answered, "cut": _cut}


func restore(state: Variant) -> void:
	var kept: Dictionary = state
	lines.clear()
	for flat: Array in kept.get("lines", []):
		var line := PackedVector2Array()
		for i: int in range(0, flat.size() - 1, 2):
			line.append(Vector2(float(flat[i]), float(flat[i + 1])) / 10000.0)
		lines.append(line)
	answered = clampi(int(kept.get("answered", 0)), 0, (_data.answers as Array).size())
	_cut = int(kept.get("cut", 0))
	if _mine != null:
		_show()
