class_name DinerJukeWallBox
extends Prop
## A selector on a table or the counter. Its pages turn on a spine, and what it chooses plays on the Stardial.

const HINT := "[A] [D]  Turn the page      [W] [S]  Look      [Space]  Play      [J] or [K], then [1] - [0]"
const SOUND := DinerJukeRecords.SOUND
const LEAF := Vector2(0.095, 0.143)
const SPREADS := 3
const ON_PAGE := 4 # Sides

var chosen := 0
var spread := 0

var _box: DinerJukeBox
var _station: PropStation
var _paper: StandardMaterial3D
var _left: MeshInstance3D
var _right: MeshInstance3D
var _leaf: Node3D
var _leaf_front: MeshInstance3D
var _leaf_back: MeshInstance3D
var _mark: MeshInstance3D
var _light: MeshInstance3D
var _letter := -1
var _turning: Tween


func _ready() -> void:
	remember()
	_left = _page(Vector3(-LEAF.x / 2.0 - 0.001, 0.1375, 0.0262), self)
	_right = _page(Vector3(LEAF.x / 2.0 + 0.001, 0.1375, 0.0262), self)
	_leaf = pivot(Vector3(0, 0.1375, 0.0275))
	_leaf_front = _page(Vector3(LEAF.x / 2.0, 0, 0.0004), _leaf)
	_leaf_back = _page(Vector3(LEAF.x / 2.0, 0, -0.0004), _leaf)
	_leaf_back.rotation.y = PI
	_leaf.hide()
	var trim := BowlingAssembly.new()
	trim.cylinder(0.0025, 0.15, Vector3(0, 0.1375, 0.0285), "chrome", Vector3.ZERO, 8)
	for i: int in 12: # The keys, in two rows
		trim.rounded(Vector3(0.024, 0.0135, 0.008), 0.003, _key(i), "#f6ecd2 r0.3" if i < 2 else "#b3202a r0.25")
		trim.text((DinerJukeRecords.LETTERS + DinerJukeRecords.NUMBERS)[i], 0.0125, _key(i) + Vector3(0, 0, 0.0043), "#23201f r0.8" if i < 2 else "#fff3d6 r0.8", "bold")
	part(trim.build(), Vector3.ZERO)
	_light = ball(0.007, Vector3(0.0, 0.292, 0.026), "#5a2018 r0.2")
	_mark = part(Blocks.box_mesh(Vector3(0.004, 0.0155, 0.001), "#ff5a3c g1.6"), Vector3.ZERO)
	_mark.hide()
	_station = station("Choose a record", HINT, Vector3(0.27, 0.32, 0.16), Vector3(0, 0.16, 0.0), Vector3(0, 0.385, 0.235), Vector3(0, 0.135, 0.02))
	_station.field_of_view = 36.0 # Over the top of the menus
	# In a booth the box is at the far end of the table, so the station itself stands nearer the aisle.
	_station.position.z += 0.62
	for child: Node in _station.get_children():
		(child as Node3D).position.z -= 0.62
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show)
	_station.finished.connect(func() -> void:
		_letter = -1
		_show())
	FloorManager.when_complete(_join)


func capture() -> Variant:
	return chosen


func restore(state: Variant) -> void:
	chosen = int(state)
	spread = _spread_of(chosen)
	_show()


func _join() -> void:
	_box = DinerJukeBox.of(self)
	if _box == null:
		return
	_paper = DinerJukeCards.lit(_box.pages, 0.62)
	for page: MeshInstance3D in [_left, _right, _leaf_front, _leaf_back]:
		page.material_override = _paper
	_box.changed.connect(_show)
	_show()


func _key(i: int) -> Vector3:
	return Vector3((i % 6 - 2.5) * 0.0315, 0.053 - i / 6 * 0.0165, 0.0275)


func _spread_of(side: int) -> int:
	return side / (ON_PAGE * 2)


func _page(at: Vector3, parent: Node3D) -> MeshInstance3D:
	return part(_sheet(0), at, parent)


## One page of the sheet that all wall boxes share.
func _sheet(page: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_uv(Vector2((page + corner.x) / (SPREADS * 2), corner.y))
		tool.add_vertex(Vector3((corner.x - 0.5) * LEAF.x, (0.5 - corner.y) * LEAF.y, 0))
	return tool.commit()


func _show() -> void:
	var on := _box != null and _box.is_playing()
	_light.mesh.surface_set_material(0, Blocks.material("#ff8a4a g2" if on else "#5a2018 r0.2"))
	if _turning == null or not _turning.is_running():
		_left.mesh = _sheet(spread * 2)
		_right.mesh = _sheet(spread * 2 + 1)
	_mark.visible = _station.in_use()
	var place := chosen % (ON_PAGE * 2)
	var line := place % ON_PAGE
	_mark.position = Vector3(-LEAF.x if place < ON_PAGE else 0.0025, 0.1375 + LEAF.y * (0.5 - (line / 2) * 0.5 - (0.13 if line % 2 == 0 else 0.37)), 0.0272)


## Turns pages, forward or back, a leaf at a time.
func turn(to: int) -> void:
	to = clampi(to, 0, SPREADS - 1)
	if to == spread:
		return
	var ahead := to > spread
	var was := spread
	spread = to
	sound(SOUND + "flip", Vector3(0, 0.14, 0.03), -8.0, randf_range(0.95, 1.08))
	if _turning != null:
		_turning.kill()
	_left.mesh = _sheet((was if ahead else to) * 2)
	_right.mesh = _sheet((to if ahead else was) * 2 + 1)
	_leaf_front.mesh = _sheet((was if ahead else to) * 2 + 1)
	_leaf_back.mesh = _sheet((to if ahead else was) * 2)
	_leaf.show()
	_turning = create_tween()
	_turning.tween_property(_leaf, ^"rotation:y", -PI if ahead else 0.0, 0.28).from(0.0 if ahead else -PI).set_trans(Tween.TRANS_SINE)
	_turning.tween_callback(func() -> void:
		_leaf.hide()
		_turning = null
		_show())


func _choose(side: int) -> void:
	chosen = posmod(side, DinerJukeRecords.all().size())
	turn(_spread_of(chosen))
	_show()


func _on_pressed(event: InputEvent) -> void:
	var key := DinerJukeRecords.key_of(event)
	if key >= 0:
		sound(SOUND + "key", _key(key), -10.0, 1.2)
		if key < 2:
			_letter = key
		elif _letter < 0:
			_station.say_hint("Press J or K first, then a number.")
		else:
			_choose(DinerJukeRecords.index_of(_letter, key - 2))
			_letter = -1
			_play()
	elif event.is_action_pressed(&"left"):
		_choose(maxi((spread - 1) * ON_PAGE * 2, 0))
	elif event.is_action_pressed(&"right"):
		_choose(mini(spread + 1, SPREADS - 1) * ON_PAGE * 2)
	elif event.is_action_pressed(&"forward") or _wheel(event, MOUSE_BUTTON_WHEEL_UP):
		_choose(chosen - 1)
	elif event.is_action_pressed(&"back") or _wheel(event, MOUSE_BUTTON_WHEEL_DOWN):
		_choose(chosen + 1)
	elif event.is_action_pressed(&"fire") or _wheel(event, MOUSE_BUTTON_LEFT):
		sound(SOUND + "key", Vector3(0, 0.05, 0.03), -10.0, 1.2)
		_play()


func _wheel(event: InputEvent, button: MouseButton) -> bool:
	return event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == button


func _play() -> void:
	if _box == null:
		return
	if _box.select(chosen):
		sound(SOUND + "accept", Vector3(0, 0.1, 0.0), -12.0)
		_station.say_hint(("Next: %s" if _box.current != chosen else "Coming up: %s") % DinerJukeRecords.title(chosen))
	else:
		_station.say_hint("It's already on its way." if _box.current == chosen or chosen in _box.queue else "Six are waiting. Give it a minute.")
