extends Prop
## The weather wall: a magnetic map to arrange, a forecast that follows it, a
## barometer to tap and a dial for the wind.

const BOARD := Vector3(0, 1.5, 0.05)
const LIMIT := Vector2(0.68, 0.5)
## Magnets lower than this are on the shelf and not part of the weather.
const SHELF := -0.4
const SPEED := 0.55
const HINT := "[1]-[4]  Pick a magnet      [W] [A] [S] [D]  Slide it      [Space]  Take the forecast"
const PRESSURES: Dictionary[String, float] = {"sun": -0.85, "cloud": 0.1, "fog": 0.8, "question": PI, "none": -0.3}

var picked := 0
## The last magnet moved, which leads the forecast.
var lead := -1

var _station: PropStation
var _magnets: Array[Node3D] = []
var _forecast: Label3D
var _also: Label3D
var _barometer: Node3D
var _wind: Node3D
var _speed: Label3D
var _pressure := 0.4


func _ready() -> void:
	remember()
	_station = station("Set the weather", HINT, Vector3(1.6, 1.24, 0.1), BOARD + Vector3(0, -0.02, 0.03),
			Vector3(0, 1.52, 1.16), Vector3(0, 1.47, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_pick(picked)
		set_process(true))
	_station.finished.connect(func() -> void:
		set_process(false)
		_rest())
	for zone: Dictionary in RadioNews.data().zones:
		words(zone.name, 0.03, BOARD + Vector3(zone.at[0], float(zone.at[1]) - 0.075, 0.018), Color("f0dca8") if zone.id in ["harbor", "bridges"] else Color("2a2420"), "sign")
	words("TONIGHT OVER MANHATTAN", 0.036, BOARD + Vector3(-0.44, 0.508, 0.008), Color("2a2420"), "round")
	words("52", 0.022, BOARD + Vector3(-0.03, 0.135, 0.022), Color("b8532a"), "bold")
	words("THE FORECAST", 0.03, Vector3(-1.04, 1.79, 0.034), RadioNews.RED, "sign")
	_forecast = _typed(Vector3(-1.24, 1.742, 0.034), 0.034)
	_also = _typed(Vector3(-1.24, 1.33, 0.034), 0.024)
	_make_magnets()
	_magnets[1].position = Vector3(-0.56, -0.12, 0.02)
	_magnets[2].position = Vector3(0.5, 0.17, 0.02)
	lead = 1
	_make_instruments()
	_refresh()
	set_process(false)


func capture() -> Variant:
	return {"at": _magnets.map(func(magnet: Node3D) -> Array: return [magnet.position.x, magnet.position.y]), "lead": lead}


func restore(state: Variant) -> void:
	for i: int in 4:
		_magnets[i].position = Vector3(state.at[i][0], state.at[i][1], 0.02)
	lead = int(state.lead)
	_refresh()


## The nearest named place to a magnet, or "" on the shelf.
func zone_of(magnet: int) -> String:
	var at := Vector2(_magnets[magnet].position.x, _magnets[magnet].position.y)
	if at.y < SHELF:
		return ""
	var best := ""
	var nearest := INF
	for zone: Dictionary in RadioNews.data().zones:
		var away := at.distance_to(Vector2(zone.at[0], zone.at[1]))
		if away < nearest:
			nearest = away
			best = zone.id
	return best


func symbol() -> String:
	return "none" if lead < 0 else String(RadioNews.data().symbols[lead])


func line() -> String:
	return "radio_news/weather_none" if lead < 0 else "radio_news/weather_%s_%s" % [symbol(), zone_of(lead)]


## Puts a magnet somewhere on the board, in meters from its middle.
func slide(magnet: int, to: Vector2) -> void:
	to = to.clamp(-LIMIT, LIMIT)
	_magnets[magnet].position = Vector3(to.x, to.y, _magnets[magnet].position.z)
	if to.y >= SHELF:
		lead = magnet
	elif lead == magnet:
		lead = -1
		for other: int in 4:
			if not zone_of(other).is_empty():
				lead = other
	_refresh()


func take_forecast(player: Player) -> void:
	var held := RadioNews.page("bulletin:weather", "The forecast", "WEATHER", _forecast.text, "HALFLIGHT 108.3   WEATHER DESK")
	held.data["line"] = line()
	sound("radio_tear", Vector3(-1.04, 1.5, 0), -10.0, 1.1)
	_station.leave()
	Hands.of(player).take(held)


func _on_pressed(event: InputEvent) -> void:
	var number := Captions.picked(event)
	if number >= 0 and number < 4:
		_pick(number)
	elif event.is_action_pressed(&"fire"):
		take_forecast(_station.player)


func _pick(number: int) -> void:
	_rest()
	picked = number
	_magnets[picked].position.z = 0.05
	_magnets[picked].rotation.z = 0.12
	sound("radio_magnet", BOARD + _magnets[picked].position, -12.0, 1.3)


func _rest() -> void:
	if _magnets[picked].position.z > 0.03:
		sound("radio_magnet", BOARD + _magnets[picked].position, -8.0)
	_magnets[picked].position.z = 0.02
	_magnets[picked].rotation.z = 0.0


func _process(delta: float) -> void:
	var push := _station.stick()
	if push != Vector2.ZERO:
		var at := _magnets[picked].position
		slide(picked, Vector2(at.x + push.x * SPEED * delta, at.y - push.y * SPEED * delta))


func _refresh() -> void:
	_forecast.text = Voice.text_of(line())
	var others := PackedStringArray()
	for i: int in 4:
		if i != lead and not zone_of(i).is_empty():
			others.append("%s, %s" % [["Sun", "Cloud", "Fog", "Unknown"][i], String(zone_of(i)).capitalize().to_lower()])
	_also.text = "" if others.is_empty() else "Also: " + ". ".join(others) + "."


func _tap() -> void:
	sound("radio_tap_glass", _barometer.position, -6.0)
	var goal := PRESSURES[symbol()]
	var moved := absf(goal - _pressure) > 0.05
	_pressure = goal
	var tween := create_tween()
	tween.tween_property(_barometer, "rotation:z", goal + 0.12, 0.12).set_delay(0.1)
	tween.tween_property(_barometer, "rotation:z", goal, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Captions.say(self, "It agrees with the map now." if moved else "It has nothing to add.")


## A gust every second or two. The dial loses its head over an unknown midtown.
func _gust() -> void:
	var strange := lead == 3 and zone_of(3) == "midtown"
	var knots := randf_range(3, 11) if randf() < 0.75 else randf_range(14, 27)
	if strange:
		knots = randf_range(40, 60)
	var tween := create_tween()
	tween.tween_property(_wind, "rotation:z", lerpf(2.2, -2.2, knots / 60.0), randf_range(0.5, 1.3)).set_trans(Tween.TRANS_SINE)
	_speed.text = "CALM" if strange else "%d KNOTS" % knots


func _typed(at: Vector3, height: float) -> Label3D:
	var label := words("", height, at, RadioNews.INK, "typed")
	label.width = 0.405 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _make_magnets() -> void:
	var board := pivot(BOARD)
	for i: int in 4:
		_magnets.append(pivot(Vector3(-0.42 + i * 0.28, -0.47, 0.02), board))
	var rays := PackedVector2Array()
	for i: int in 24:
		rays.append(Vector2.from_angle(TAU * i / 24.0) * (0.068 if i % 2 == 0 else 0.05))
	part(Shapes.prism(rays, 0.012, Blocks.material("#e08a28 r0.4")), Vector3.ZERO, _magnets[0])
	cylinder(0.042, 0.016, Vector3.ZERO, "#f4c050 r0.4", _magnets[0]).rotation.x = PI / 2.0
	for puff: Array in [[-0.04, -0.008, 0.03], [0.0, 0.012, 0.042], [0.042, -0.006, 0.032]]:
		cylinder(puff[2], 0.014, Vector3(puff[0], puff[1], 0), "#f2ecdc r0.45", _magnets[1]).rotation.x = PI / 2.0
	rounded(Vector3(0.14, 0.032, 0.014), 0.006, Vector3(0, -0.024, 0), "#f2ecdc r0.45", _magnets[1])
	for i: int in 3:
		rounded(Vector3(0.13, 0.018, 0.012), 0.005, Vector3([0.01, -0.012, 0.006][i], 0.032 - i * 0.032, 0), "#9fb4b0 r0.45", _magnets[2])
	cylinder(0.056, 0.012, Vector3.ZERO, "#1f4a4c r0.4", _magnets[3]).rotation.x = PI / 2.0
	words("?", 0.1, Vector3(0, 0.002, 0.008), Color("f0dca8"), "round", _magnets[3])
	for i: int in 4:
		words(str(i + 1), 0.022, BOARD + Vector3(-0.42 + i * 0.28, -0.555, 0.045), Color("f0dca8"), "sign")


func _make_instruments() -> void:
	var glass := Vector3(1.04, 1.78, 0.052)
	for mark: Array in [["RAIN", 0.8], ["CHANGE", 0.0], ["FAIR", -0.8]]:
		var way: float = mark[1]
		words(mark[0], 0.017, glass + Vector3(sin(-way), cos(way), 0) * 0.095, RadioNews.INK, "sign").rotation.z = way
	words("NOT SAID", 0.012, glass + Vector3(0, -0.1, 0), RadioNews.RED, "sign")
	_barometer = pivot(glass + Vector3(0, 0, 0.004))
	box(Vector3(0.005, 0.12, 0.002), Vector3(0, 0.035, 0), "#2a2018 r0.4", _barometer)
	_barometer.rotation.z = _pressure
	handle("Tap the barometer", Vector3(0.34, 0.34, 0.1), glass, func(_player: Player) -> void: _tap())
	var dial := Vector3(1.04, 1.32, 0.052)
	for i: int in 7:
		var way := lerpf(2.2, -2.2, i / 6.0)
		words(str(i * 10), 0.017, dial + Vector3(-sin(way), cos(way), 0) * 0.1, RadioNews.INK, "sign")
	_speed = words("", 0.017, dial + Vector3(0, -0.075, 0), RadioNews.RED, "sign")
	words("WIND, ROOF", 0.013, dial + Vector3(0, -0.045, 0), RadioNews.INK, "sign")
	_wind = pivot(dial + Vector3(0, 0, 0.004))
	box(Vector3(0.005, 0.105, 0.002), Vector3(0, 0.032, 0), "#b8532a r0.4", _wind)
	_wind.rotation.z = 1.8
	var gusts := Timer.new()
	add_child(gusts)
	gusts.timeout.connect(_gust)
	gusts.start(1.6)
	_gust()
