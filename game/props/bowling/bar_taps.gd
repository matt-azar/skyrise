extends Prop
## Three house beers on draft. Tip the glass to pour a clean one. Pour straight down and it is all foam.
##
## The bartender's side is +Z.

const RATE := 4.2 # Ounces a second.
const SPOUT := Vector3(0, 0.135, 0.065)
const TOP := 0.150
const BEERS: Array[Dictionary] = [
	{"name": "Third Shift Stout", "tint": "#2a120a", "stops": 2.0, "carve": "lantern", "taste": "Dark, warm at the edges. It has been up all night too."},
	{"name": "Eleventh Frame Lager", "tint": "#dd9a22", "stops": 0.32, "carve": "pin", "taste": "Bread, brass and lane oil. In a good way."},
	{"name": "Gutter Red", "tint": "#a2401a", "stops": 0.55, "carve": "boomerang", "taste": "Tastes like it nearly made it."},
]

var station_view: PropStation
var beers: Array[Dictionary] = BEERS

var _levers: Array[Node3D] = []
var _chosen := 1
var _glass: BarGlass
var _froth := 0.0 # Ounces of foam.
var _lean := 0.0
var _beers: Dictionary[int, float] = {}
var _spilled := 0.0
var _ruined := false
var _stream: MeshInstance3D
var _overflow: Node3D # Foam running down the outside.
var _hiss: AudioStreamPlayer3D
var _mouse := false


func _ready() -> void:
	for i: int in beers.size():
		var x := _x(i)
		tube([Vector3(x, 0.285, -0.02), Vector3(x, 0.285, 0.035), Vector3(x, 0.265, 0.058), Vector3(x, SPOUT.y + 0.03, SPOUT.z)], 0.0105, "chrome")
		cylinder(0.014, 0.03, Vector3(x, 0.29, 0.02), "chrome")
		var lever := pivot(Vector3(x, 0.3, 0.02))
		cylinder(0.005, 0.05, Vector3(0, 0.025, 0), "chrome", lever)
		_carve(lever, beers[i])
		_levers.append(lever)
	_stream = lathe([Vector2(0, 0), Vector2(0.0042, 0), Vector2(0.005, 1), Vector2(0, 1)], Vector3.ZERO, "#dd9a22 r0.1 a0.85")
	_stream.hide()
	_overflow = pivot(Vector3.ZERO)
	for i: int in 7:
		var way := Vector3(sin(i * 0.9 - 1.6), 0, cos(i * 0.9 - 1.6))
		var low := 0.012 + 0.075 * fposmod(i * 0.37, 1.0)
		var run: Array[Vector3] = [way * 0.0415 + Vector3(0, 0.156, 0), way * 0.0445 + Vector3(0, 0.153, 0), way * 0.0438 + Vector3(0, 0.112, 0)]
		if low < 0.09:
			run.append(way * 0.0358 + Vector3(0, 0.09, 0))
		run.append(way * lerpf(0.0335, 0.0358, low / 0.09) + Vector3(0, low, 0))
		tube(run, 0.0028 + 0.0008 * (i % 3), "#e9dcbc r0.45", _overflow)
	_hiss = loop("loop_bowling_bar_tap", SPOUT, -9.0, 9.0)
	station_view = station("Pour a beer", "", Vector3(0.48, 0.5, 0.2), Vector3(0, 0.27, 0.03), Vector3(0, 0.42, 0.72), Vector3(0, 0.225, 0.03))
	station_view.field_of_view = 54.0
	station_view.began.connect(_start)
	station_view.finished.connect(_stop)
	station_view.pressed.connect(_on_pressed)
	_overflow.hide()
	set_process(false)


func _x(tap: int) -> float:
	return (tap - 1) * 0.15


## Wooden handles, turned and cut in the shape of what they pour.
func _carve(lever: Node3D, beer: Dictionary) -> void:
	match String(beer.carve):
		"pin":
			lathe([Vector2(0, 0.045), Vector2(0.014, 0.047), Vector2(0.019, 0.075), Vector2(0.021, 0.095), Vector2(0.017, 0.125), Vector2(0.0085, 0.155), Vector2(0.0085, 0.165), Vector2(0.0125, 0.182), Vector2(0.012, 0.196), Vector2(0.006, 0.206), Vector2(0, 0.208)], Vector3.ZERO, "#efe2c6 r0.3", lever)
			for y: float in [0.148, 0.156]:
				lathe([Vector2(0.0088, y - 0.002), Vector2(0.0102, y), Vector2(0.0088, y + 0.002)], Vector3.ZERO, "#a8322a r0.3", lever)
		"lantern":
			lathe([Vector2(0, 0.045), Vector2(0.018, 0.047), Vector2(0.018, 0.054), Vector2(0.012, 0.06), Vector2(0.02, 0.08), Vector2(0.02, 0.135), Vector2(0.012, 0.155), Vector2(0.016, 0.16), Vector2(0.014, 0.168), Vector2(0, 0.178)], Vector3.ZERO, "bowling_walnut", lever)
			lathe([Vector2(0.0202, 0.088), Vector2(0.0212, 0.09), Vector2(0.0212, 0.125), Vector2(0.0202, 0.127)], Vector3.ZERO, "#d9a030 r0.3", lever)
			tube([Vector3(-0.012, 0.166, 0), Vector3(-0.01, 0.196, 0), Vector3(0, 0.204, 0), Vector3(0.01, 0.196, 0), Vector3(0.012, 0.166, 0)], 0.002, "#b08a3c r0.28 m1", lever)
		"boomerang":
			var outline := PackedVector2Array()
			for point: Vector2 in [Vector2(-0.008, 0.045), Vector2(0.012, 0.047), Vector2(0.026, 0.11), Vector2(0.021, 0.135), Vector2(-0.01, 0.206), Vector2(-0.024, 0.2), Vector2(-0.004, 0.128), Vector2(-0.003, 0.11)]:
				outline.append(point)
			part(Shapes.prism(outline, 0.018, Blocks.material("#d4622a r0.35")), Vector3.ZERO, lever)
			part(Shapes.prism(outline, 0.012, Blocks.material("bowling_walnut")), Vector3(0, 0, 0.004), lever).scale = Vector3(1.05, 1.0, 1.4)
	BarMesh.merge(lever)
	var plate := pivot(Vector3(lever.position.x, 0.012, 0.166))
	plate.rotation.x = -0.75
	rounded(Vector3(0.136, 0.022, 0.004), 0.0015, Vector3.ZERO, "#23211f r0.5", plate)
	words(beer.name, 0.0135, Vector3(0, 0, 0.0024), Color("f3e6c8"), "bold", plate)


func _start() -> void:
	_mouse = false
	_froth = 0.0
	_beers.clear()
	_spilled = 0.0
	_ruined = false
	_glass = BarGlass.make("pint")
	add_child(_glass)
	_glass.position = _rest()
	sound("bowling_bar_set", _rest(), -12.0, 0.9)
	set_process(true)
	_describe()


func _rest() -> Vector3:
	return Vector3(_x(_chosen), 0.02, 0.075)


func _stop() -> void:
	set_process(false)
	_hiss.stop()
	_stream.hide()
	_overflow.hide()
	for lever: Node3D in _levers:
		lever.rotation.x = 0.0
	if _glass == null:
		return
	if _glass.total() > 0.5 and is_inside_tree():
		_take()
	else:
		_glass.queue_free()
	_glass = null


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_mouse = event.is_pressed()
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0 and not _pulling():
		_chosen = clampi(_chosen + step, 0, 2)
		_describe()


func _describe() -> void:
	station_view.say_hint("%s      [A] [D]  Beer      [S]  Tip the glass      [Space]  Pull      [Esc]  Take it" % beers[_chosen].name)


func _pulling() -> bool:
	return station_view.is_held() or _mouse


func _process(delta: float) -> void:
	if _glass == null:
		return
	var tipping := Input.is_action_pressed(&"back")
	_lean = move_toward(_lean, 1.0 if tipping else 0.0, delta * 3.0)
	var smooth_lean := smoothstep(0.0, 1.0, _lean)
	var turn := Basis(Vector3.BACK, -0.62 * smooth_lean)
	# The rim stays under the spout while the glass tips.
	var foot := _rest() + Vector3(-0.055, 0.004, 0.0) * smooth_lean
	_glass.basis = turn
	_glass.position = _glass.position.lerp(foot, 1.0 - exp(-14.0 * delta))
	_glass.level_off()
	var there := absf(_glass.position.x - foot.x) < 0.02
	var pouring := _pulling() and there
	for i: int in _levers.size():
		_levers[i].rotation.x = lerpf(_levers[i].rotation.x, 0.75 if pouring and i == _chosen else 0.0, 1.0 - exp(-16.0 * delta))
	if pouring != _hiss.playing:
		if pouring:
			_hiss.play()
		else:
			_hiss.stop()
	var beer := beers[_chosen]
	if pouring:
		var first := clampf(1.0 - _glass.total() / 1.5, 0.0, 1.0)
		var foams := lerpf(0.34, 0.045, _lean) + first * 0.12
		var gain := RATE * delta
		_froth += gain * foams * 2.6
		_glass.pour(Color(String(beer.tint)), float(beer.stops), minf(gain * (1.0 - foams), maxf(_glass.room_left(), 0.0)))
		_beers[_chosen] = _beers.get(_chosen, 0.0) + gain
		_hiss.pitch_scale = 0.85 + 0.4 * _glass.total() / BarGlass.room_in("pint")
	else:
		var settled := minf(_froth, _froth * delta * 0.05 + delta * 0.03)
		_froth -= settled
		_glass.pour(Color(String(beer.tint)) if _glass.bands.is_empty() else _glass.bands[-1].tint as Color, float(beer.stops) if _glass.bands.is_empty() else float(_glass.bands[-1].stops), settled * 0.25)
	var over := _glass.total() + _froth - BarGlass.room_in("pint")
	if over > 0.35:
		_froth = maxf(_froth - (over - 0.35), 0.0)
		_spilled += maxf(over - 0.35, 0.0) + delta
		if not _ruined:
			_ruined = true
			sound("splat", _glass.position, -12.0, 1.3)
			Captions.say(self, "Over the top.")
	_overflow.visible = _spilled > 0.0
	if _overflow.visible:
		_overflow.transform = _glass.transform
		for i: int in _overflow.get_child_count():
			(_overflow.get_child(i) as Node3D).visible = _spilled > i * 0.35
	_show_foam()
	_stream.visible = pouring
	if pouring:
		var low := to_local(_glass.to_global(Vector3(0, minf(_glass.surface() + _glass.foam, 0.13), 0))).y
		var from := SPOUT.y + 0.032
		if low < from:
			_stream.position = Vector3(_x(_chosen), low, SPOUT.z)
			_stream.scale.y = from - low
			_stream.material_override = Blocks.material(String(beer.tint) + " r0.1 a0.88")
		else:
			_stream.hide()


func _show_foam() -> void:
	# Foam stands on the beer, and heaps a little over the rim when it is full.
	var top := _glass._height_for(minf(_glass.total() + _froth, BarGlass.room_in("pint")))
	var heap := clampf((_glass.total() + _froth - BarGlass.room_in("pint")) * 0.02, 0.0, 0.006)
	_glass.foam = maxf(top - _glass.surface(), 0.0) + heap
	_glass.fizz = 0.5
	_glass.refresh()


func _take() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var most := 1
	for i: int in _beers:
		if _beers[i] > _beers.get(most, 0.0):
			most = i
	var beer := beers[most]
	var title: String = beer.name if _beers.size() <= 1 else "Half and half"
	remove_child(_glass)
	_glass.transform = Transform3D.IDENTITY
	_hand_over(player, title, beer.taste)
	var filled := _glass.total() / BarGlass.room_in("pint")
	if _ruined:
		Captions.say(self, "Wet to the wrist.")
	elif _glass.foam > 0.045:
		Captions.say(self, "Mostly foam.")
	elif filled > 0.72 and _glass.foam > 0.007:
		Captions.say(self, "A proper pour.")
		fact("proper_pour")


func _hand_over(player: Player, title: String, taste: String) -> void:
	Hands.of(player).take(BarDrinks.held(_glass, title, taste))
