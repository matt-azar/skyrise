extends Prop
## The wall map of the middle of Manhattan. Pins mark where people have called
## about the lit window. The player can push in pins too.

const LAND := Rect2(-1900, -1800, 5400, 4250) # Metres from the tower.
const SHEET := Vector2(2.1, 1.653)
const MIDDLE := Vector3(0, 1.62, 0.035)
const OWN := 24
const SPEED := 0.55
const NEAR_PIN := 0.035
const HINT := "[W A S D]  Move the pin      [Space]  Push it in      [Q]  Pull one out      [Esc]  Step back"

## Where the player's pins are, in metres from the tower.
var pins: Array[Vector2] = []

var _station: PropStation
var _cursor: Node3D
var _spot := Vector2.ZERO # Of the cursor, on the sheet.
var _calls: Array[Dictionary] = []
var _marks: Node3D
var _near := -1


func _ready() -> void:
	remember()
	add_to_group(NewsDesk.LISTENERS)
	var quad := QuadMesh.new()
	quad.size = SHEET
	var print_ := StandardMaterial3D.new()
	print_.albedo_texture = load("res://art/pictures/tv_manhattan.png") as Texture2D
	print_.roughness = 0.75
	quad.material = print_
	part(quad, MIDDLE + Vector3(0, 0, -0.001))
	var east := Color("f3ead3")
	words("MANHATTAN", 0.075, MIDDLE + Vector3(0.84, 0.66, 0.002), east, "round").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words("CALLS TONIGHT", 0.045, MIDDLE + Vector3(0.84, 0.58, 0.002), Color("e9b48a"), "round")
	words("Orange: them\nTeal: us", 0.05, MIDDLE + Vector3(0.84, -0.62, 0.002), east, "hand")
	_marks = pivot(Vector3.ZERO)
	_cursor = _make_pin("#b08a45 r0.2 m1", 0.016, Vector3.ZERO, self)
	_cursor.hide()
	_station = station("Study the map", HINT, Vector3(SHEET.x, SHEET.y, 0.08), MIDDLE, Vector3(0, 1.62, 1.35), MIDDLE)
	_station.pressed.connect(_on_input)
	_station.began.connect(func() -> void:
		_cursor.show()
		_near = -1)
	_station.finished.connect(func() -> void: _cursor.hide())
	_draw_marks()


func story_moved() -> void:
	_draw_marks()


func capture() -> Variant:
	return pins.map(func(pin: Vector2) -> Array: return [pin.x, pin.y])


func restore(state: Variant) -> void:
	pins.clear()
	for pin: Array in state:
		pins.append(Vector2(pin[0], pin[1]))
	_draw_marks()


static func to_sheet(land: Vector2) -> Vector2:
	var part := (land - LAND.position) / LAND.size
	return Vector2(part.x - 0.5, 0.5 - part.y) * SHEET


static func to_land(sheet: Vector2) -> Vector2:
	return LAND.position + Vector2(sheet.x / SHEET.x + 0.5, 0.5 - sheet.y / SHEET.y) * LAND.size


func push_pin() -> void:
	if pins.size() >= OWN:
		Captions.say(self, "That is every pin in the box.")
		return
	pins.append(to_land(_spot))
	sound("click", MIDDLE + Vector3(_spot.x, _spot.y, 0), -8.0, 0.8)
	_draw_marks()
	fact("tv_wall_map")


func pull_pin() -> void:
	for i: int in range(pins.size() - 1, -1, -1):
		if to_sheet(pins[i]).distance_to(_spot) < NEAR_PIN:
			pins.remove_at(i)
			sound("click", MIDDLE, -10.0, 1.2)
			_draw_marks()
			return


func _on_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		pull_pin()
	elif event is InputEventKey and event.is_action_pressed(&"fire"):
		push_pin()


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var stick := _station.stick()
	_spot += Vector2(stick.x, -stick.y) * SPEED * delta
	_spot = _spot.clamp(-SHEET / 2.0 + Vector2.ONE * 0.03, SHEET / 2.0 - Vector2.ONE * 0.03)
	_cursor.position = MIDDLE + Vector3(_spot.x, _spot.y, 0.03)
	var at := MIDDLE + Vector3(_spot.x * 0.8, _spot.y * 0.75, 0.75)
	_station.aim(global_transform * Transform3D(Basis.IDENTITY, at))
	var found := -1
	for i: int in _calls.size():
		if to_sheet(_land_of(_calls[i])).distance_to(_spot) < NEAR_PIN:
			found = i
	if found != _near:
		_near = found
		if found >= 0:
			Captions.say(self, _calls[found].text, 6.0)


func _land_of(call_data: Dictionary) -> Vector2:
	return Vector2(call_data.at[0], call_data.at[1])


func _draw_marks() -> void:
	for old: Node in _marks.get_children():
		old.queue_free()
	_calls.clear()
	var tower := MIDDLE + Vector3(to_sheet(Vector2.ZERO).x, to_sheet(Vector2.ZERO).y, 0.022)
	_make_pin("#14213d r0.25", 0.014, tower - Vector3(0, 0, 0.022), _marks)
	for one: Dictionary in NewsDesk.data().calls:
		if int(one.get("stage", 0)) > NewsDesk.stage():
			continue
		_calls.append(one)
		var spot := to_sheet(_land_of(one))
		var at := MIDDLE + Vector3(spot.x, spot.y, 0)
		_make_pin("#d06a28 r0.25", 0.012, at, _marks)
		# Every thread runs to the tower.
		tube([at + Vector3(0, 0, 0.018), at.lerp(tower, 0.5) + Vector3(0, -0.004, 0.018), tower], 0.0025, "#c9652a r0.9", _marks)
	for pin: Vector2 in pins:
		var spot := to_sheet(pin)
		_make_pin("#2f6f73 r0.25", 0.012, MIDDLE + Vector3(spot.x, spot.y, 0), _marks)


func _make_pin(color: String, radius: float, at: Vector3, parent: Node3D) -> Node3D:
	var root := pivot(at, parent)
	ball(radius, Vector3(0, 0, 0.024), color, root)
	var needle := cylinder(0.0016, 0.024, Vector3(0, 0, 0.012), "chrome", root)
	needle.rotation.x = PI / 2.0
	return root
