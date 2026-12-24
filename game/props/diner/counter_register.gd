extends Prop
## The cash register. Its keys add up, TOTAL rings the bell and opens the drawer, and
## TIPS pays in what is in the pocket. The cashier stands at +Z.

const KEYS: Array[int] = [5, 10, 15, 20, 25, 30, 35, 40, 50, 55, 75, 100] # Cents
const EXTRA: Array[String] = ["NO SALE", "TIPS", "TOTAL"]
const MOST := 99999
## The keys lie on a slope, from its foot at the front to its top.
const FOOT := Vector3(0, 0.155, 0.165)
const HEAD := Vector3(0, 0.27, 0.035)
const TEAL := "#3fb5ac r0.28"

var total := 0
var till := 0
var is_open := false

var _station: PropStation
var _keys: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _shows: Array[Label3D] = []
var _drawer: Node3D
var _chosen := 0
var _slope := 0.0


func _ready() -> void:
	remember()
	_slope = atan2(HEAD.y - FOOT.y, FOOT.z - HEAD.z)
	part(DinerCounterMesh.once("register", _build), Vector3.ZERO)
	_drawer = pivot(Vector3(0, 0.05, 0.0))
	part(DinerCounterMesh.once("register drawer", _build_drawer), Vector3.ZERO, _drawer)
	var note := Document.new()
	note.text = "diner_counter/till"
	_drawer.add_child(note)
	note.position = Vector3(0.1, 0.034, 0.1)
	for i: int in KEYS.size() + EXTRA.size():
		_add_key(i)
	for side: int in 2:
		var show := words("", 0.043, Vector3(0, 0.413, -0.032 if side == 0 else -0.148), Color("fdf3d8"), "sign")
		show.rotation.y = 0.0 if side == 0 else PI
		show.visibility_range_end = 9.0
		_shows.append(show)
	_station = station("Ring it up", "Point and click a key     Numbers add up, TOTAL rings", Vector3(0.46, 0.46, 0.54), Vector3(0, 0.24, 0), Vector3(0, 0.62, 0.5), Vector3(0, 0.2, 0.06))
	_station.wants_mouse = true
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void: _hover(-1))
	_show()
	Blocks.light_from_probes(self)


static func _build(mesh: DinerCounterMesh) -> void:
	var side := PackedVector2Array([Vector2(-0.185, 0.1), Vector2(0.185, 0.1), Vector2(0.188, 0.125), Vector2(0.178, 0.147), Vector2(0.035, 0.274), Vector2(0.018, 0.3), Vector2(0.012, 0.345), Vector2(-0.01, 0.366), Vector2(-0.155, 0.366), Vector2(-0.178, 0.35), Vector2(-0.187, 0.31)])
	mesh.prism(side, 0.4, Vector3.ZERO, TEAL, Vector3(0, -90, 0))
	for x: float in [-0.2, 0.2]: # Chrome cheeks, a little larger
		var wide := PackedVector2Array()
		for point: Vector2 in side:
			wide.append(Vector2(point.x * 1.02, 0.1 + (point.y - 0.1) * 1.018))
		mesh.prism(wide, 0.012, Vector3(x, 0, 0), "chrome", Vector3(0, -90, 0))
	mesh.rounded(Vector3(0.43, 0.1, 0.4), 0.012, Vector3(0, 0.05, -0.006), "#c3c8cb r0.3 m0.85")
	mesh.box(Vector3(0.432, 0.006, 0.402), Vector3(0, 0.097, -0.006), "#c4202b r0.3")
	# The window where the price comes up, on both sides
	mesh.rounded(Vector3(0.32, 0.105, 0.11), 0.03, Vector3(0, 0.41, -0.09), "chrome")
	for z: float in [-0.0345, -0.1455]:
		mesh.rounded(Vector3(0.27, 0.066, 0.002), 0.0009, Vector3(0, 0.411, z), "#1c1f22 r0.12")
	# A comet on the back, for whoever pays
	mesh.text("Comet", 0.075, Vector3(0, 0.23, -0.19), "#f1e7d0 r0.3", "script", Vector3(0, 180, 0))
	for y: float in [0.15, 0.165, 0.18]:
		mesh.box(Vector3(0.38, 0.004, 0.004), Vector3(0, y, -0.187), "chrome")


static func _build_drawer(mesh: DinerCounterMesh) -> void:
	mesh.rounded(Vector3(0.4, 0.078, 0.012), 0.004, Vector3(0, 0.0, 0.2), "#d9dcdc r0.25 m0.85")
	mesh.rounded(Vector3(0.1, 0.012, 0.016), 0.005, Vector3(0, 0.0, 0.212), "chrome")
	mesh.box(Vector3(0.38, 0.004, 0.34), Vector3(0, -0.03, 0.025), "#5a3a22 r0.7")
	for x: float in [-0.19, -0.095, 0.0, 0.095, 0.19]:
		mesh.box(Vector3(0.005, 0.05, 0.34), Vector3(x, -0.006, 0.025), "#6d482b r0.7")
	mesh.box(Vector3(0.38, 0.05, 0.005), Vector3(0, -0.006, 0.075), "#6d482b r0.7")
	for i: int in 4: # Bills at the back, coins in front
		var x := -0.1425 + i * 0.095
		for j: int in 3:
			mesh.box(Vector3(0.066, 0.003, 0.15), Vector3(x + 0.002 * j, -0.024 + j * 0.0035, -0.02), ["#8fa27c r0.9", "#a3b18d r0.9"][j % 2], Vector3(0, 2 * j - 2, 0))
		if i < 3:
			for j: int in 13:
				var spot := Vector3(x + sin(j * 2.4) * 0.028, -0.026 + 0.002 * (j % 4), 0.13 + cos(j * 3.1) * 0.036)
				mesh.cylinder([0.0095, 0.012, 0.009][i], 0.0018, spot, "#a8693f r0.35 m0.8" if i == 0 else "#c9ccd0 r0.3 m0.9", Vector3(sin(j) * 8, 0, cos(j) * 8), 12)


func _add_key(i: int) -> void:
	var is_extra := i >= KEYS.size()
	var row := (i - KEYS.size()) if is_extra else i / 4
	var x := 0.135 if is_extra else -0.15 + 0.062 * (i % 4)
	var up := 0.82 - row * 0.33 if not is_extra else 0.85 - row * 0.35
	var key := pivot(FOOT.lerp(HEAD, up) + Vector3(x, 0, 0))
	key.rotation.x = _slope
	var color := "#c4202b r0.25" if i == KEYS.size() + 2 else "#f0c63a r0.25" if is_extra else "#f4f1e8 r0.25"
	part(DinerCounterMesh.once("register key %s" % color + str(is_extra), func(mesh: DinerCounterMesh) -> void:
		mesh.cylinder(0.005, 0.03, Vector3(0, 0.004, 0), "chrome", Vector3.ZERO, 8)
		if is_extra:
			mesh.rounded(Vector3(0.095, 0.012, 0.038), 0.005, Vector3(0, 0.022, 0), color)
		else:
			mesh.lathe([Vector2(0.018, 0), Vector2(0.021, 0.002), Vector2(0.021, 0.008), Vector2(0.018, 0.011), Vector2(0, 0.0095)], Vector3(0, 0.017, 0), color, Vector3.ZERO, 18)), Vector3.ZERO, key)
	var text := EXTRA[i - KEYS.size()] if is_extra else ("$1" if KEYS[i] == 100 else str(KEYS[i]))
	var ink := words(text, 0.0175, Vector3(0, 0.0285, 0), Color("f4f1e8") if i == KEYS.size() + 2 else Color("17191d"), "sign", key)
	ink.rotation.x = -PI / 2.0
	ink.visibility_range_end = 2.2
	_keys.append(key)
	_homes.append(key.position)


func capture() -> Dictionary:
	return {"till": till, "open": is_open}


func restore(state: Variant) -> void:
	till = int((state as Dictionary).get("till", 0))
	_slide(bool((state as Dictionary).get("open", false)), true)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover(_under((event as InputEventMouseMotion).position))
	elif event is InputEventMouseButton:
		if event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var under := _under((event as InputEventMouseButton).position)
			if under >= 0:
				press_key(under)
	elif event.is_action_pressed(&"fire"):
		press_key(_chosen)
	elif event.is_action_pressed(&"extra"):
		total = 0
		_show()
	else:
		var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left")) + 4 * (int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward")))
		if step != 0:
			_hover(posmod(_chosen + step, _keys.size()))


func _under(at: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	var best := -1
	var nearest := get_viewport().get_visible_rect().size.y * 0.06
	for i: int in _keys.size():
		var away := camera.unproject_position(_keys[i].global_position + Vector3.UP * 0.02).distance_to(at)
		if i >= KEYS.size():
			away *= 0.6
		if away < nearest:
			nearest = away
			best = i
	return best


func _hover(which: int) -> void:
	for i: int in _keys.size():
		_keys[i].position = _homes[i] + (_keys[i].basis.y * 0.004 if i == which else Vector3.ZERO)
	if which >= 0:
		_chosen = which


## Presses a key by its number: the sums first, then NO SALE, TIPS and TOTAL.
func press_key(which: int) -> void:
	var down := create_tween()
	down.tween_property(_keys[which], "position", _homes[which] - _keys[which].basis.y * 0.009, 0.05)
	down.tween_property(_keys[which], "position", _homes[which], 0.12)
	sound("diner_counter_key", _homes[which], -6.0, randf_range(0.95, 1.05))
	if which < KEYS.size():
		total = mini(total + KEYS[which], MOST)
		if is_open:
			_slide(false)
		_show()
		return
	match EXTRA[which - KEYS.size()]:
		"NO SALE":
			if is_open:
				_slide(false)
				return
			total = 0
			_ring("NO SALE")
		"TIPS":
			var pocket := DinerHop.count(self, "pocket")
			if pocket == 0:
				Captions.say(self, "No tips in your pocket yet. Serve somebody.")
				return
			DinerHop.add(self, "pocket", -pocket)
			till += pocket
			Captions.say(self, "%s in tips, paid in. %s in the drawer." % [Diner.money(pocket), Diner.money(till)])
			_ring(Diner.money(pocket))
		"TOTAL":
			if total == 0:
				Captions.say(self, "Nothing to add up.", 2.0)
				return
			till += total
			_ring(Diner.money(total))
			fact("diner_register")


func _ring(text: String) -> void:
	sound("diner_counter_till", Vector3(0, 0.2, 0), -3.0)
	for show: Label3D in _shows:
		show.text = text
	total = 0
	_slide(true)


func _show() -> void:
	for show: Label3D in _shows:
		show.text = Diner.money(total)


func _slide(now: bool, instant := false) -> void:
	is_open = now
	(_drawer.get_child(1) as Document).enabled = now
	var to := 0.2 if now else 0.0
	if instant:
		_drawer.position.z = to
		return
	if not now:
		sound("diner_counter_drawer", Vector3(0, 0.05, 0.2), -8.0)
	create_tween().tween_property(_drawer, "position:z", to, 0.3).set_trans(Tween.TRANS_BACK if now else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
