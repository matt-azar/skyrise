extends Prop
## What the Marchbanks Serenaders left on their bandstand. Everything still sounds.
## The bells play "Daisy Bell" (1892) from the numbers on the music stand.

## Steps above the lowest bell: the G major scale from D to D.
const STEPS: Array[int] = [0, 2, 4, 5, 7, 9, 10, 12]
## The cornet's own part, one phrase with each breath.
const PHRASES: Array[Array] = [[12, 9, 5, 0], [2, 4, 5, 2, 5, 0], [7, 12, 9, 5], [2, 4, 5, 7, 9, 7]]
const BELLS := Transform3D(Basis(Vector3(0.7071, 0, 0.7071), Vector3.UP, Vector3(-0.7071, 0, 0.7071)), Vector3(0.4, 0, -0.72))
const OPENING: Array[int] = [7, 5, 3, 0] # Dai-sy, Dai-sy

signal played(bell: int)

var _station: PropStation
var _bars: Array[Node3D] = []
var _mallet: Node3D
var _picked := 0
var _latest: Array[int] = []
var _phrase := 0
var _cornet: Interactable
var _strum := 0
var _cymbal: Node3D


func _ready() -> void:
	var stand := pivot(Vector3.ZERO)
	stand.transform = BELLS
	for i: int in 8:
		var bar := pivot(Vector3(-0.255 + 0.073 * i, 0.876, 0), stand)
		var made := BowlingAssembly.new()
		made.rounded(Vector3(0.056, 0.01, 0.27 - 0.015 * i), 0.003, Vector3.ZERO, ["#a8874a r0.4 m0.65", "#9b9c96 r0.4 m0.65"][i % 2])
		made.text(str(i + 1), 0.03, Vector3(0, 0.0056, 0.05), "#1d1b19 r0.4 m0.65", "sign", Vector3(-90, 0, 0))
		part(made.build(), Vector3.ZERO, bar)
		_bars.append(bar)
	_mallet = pivot(Vector3.ZERO, stand)
	var mallet := BowlingAssembly.new()
	mallet.ball(Vector3.ONE * 0.028, Vector3.ZERO, "#8f3f34 r0.7")
	mallet.tube([Vector3.ZERO, Vector3(0.03, 0.03, 0.14), Vector3(0.05, 0.05, 0.25)], 0.0035, "#7d7264 r0.7")
	part(mallet.build(), Vector3.ZERO, _mallet)
	_station = PropStation.new()
	_station.name = "Station"
	_station.prompt = "Play the bells"
	_station.hint = "[1] to [8]  Play   [A] [D] and [Space]  One by one   [Esc]  Stop"
	_station.transform = BELLS * Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0))
	add_child(_station)
	Blocks.add_shape(_station, "Shape", Vector3(0.62, 0.3, 0.34), Vector3.ZERO)
	_station.view = Marker3D.new()
	_station.add_child(_station.view)
	_station.view.transform = Transform3D(Basis.looking_at(Vector3(0, -0.6, -0.42)), Vector3(0, 0.55, 0.42))
	_station.pressed.connect(_on_pressed)
	_rest_mallet()
	# Drums, with a cymbal on the big one
	_cymbal = pivot(Vector3(0.95, 0.9, -0.15))
	var brass := BowlingAssembly.new()
	brass.lathe([Vector2(0.17, 0), Vector2(0.06, 0.014), Vector2(0.035, 0.03), Vector2(0, 0.034)], Vector3.ZERO, "#a8874a r0.4 m0.65")
	brass.lathe([Vector2(0, 0.03), Vector2(0.034, 0.026), Vector2(0.06, 0.01), Vector2(0.17, -0.003)], Vector3.ZERO, "#8a6d38 r0.4 m0.65")
	part(brass.build(), Vector3.ZERO, _cymbal)
	cylinder(0.006, 0.2, Vector3(0.95, 0.83, -0.15), PierFood.STEEL)
	handle("Hit the cymbal", Vector3(0.36, 0.12, 0.36), Vector3(0.95, 0.92, -0.15), func(_player: Player) -> void:
		sound("pier_food_cymbal", _cymbal.position, -5.0, randf_range(0.97, 1.03))
		var swing := create_tween()
		for i: int in 6:
			swing.tween_property(_cymbal, "rotation:z", 0.22 * pow(0.6, i) * (1 if i % 2 == 0 else -1), 0.13)
		swing.tween_property(_cymbal, "rotation:z", 0.0, 0.13))
	handle("Thump the bass drum", Vector3(0.2, 0.66, 0.7), Vector3(0.79, 0.36, 0.05), func(_player: Player) -> void: sound("pier_food_drum", Vector3(0.9, 0.4, 0), -2.0))
	handle("Roll the snare", Vector3(0.42, 0.24, 0.42), Vector3(0.55, 0.78, 0.78), func(_player: Player) -> void: sound("pier_food_snare", Vector3(0.55, 0.8, 0.78), -6.0))
	_cornet = handle("Play the cornet", Vector3(0.2, 0.46, 0.24), Vector3(-0.55, 0.68, 0.95), _blow)
	handle("Strum the banjo", Vector3(0.34, 0.9, 0.2), Vector3(-0.45, 0.5, -1.0), func(_player: Player) -> void:
		sound("pier_food_banjo_%d" % [0, 1, 0, 2][_strum % 4], Vector3(-0.45, 0.4, -1.0), -4.0)
		_strum += 1)
	PierFood.small(self, 9.0)


## One breath, one phrase.
func _blow(_player: Player) -> void:
	_cornet.enabled = false
	var at := _cornet.position
	var beat := 0.0
	for step: int in PHRASES[_phrase]:
		var long := 0.62 if PHRASES[_phrase].size() == 4 else 0.36
		get_tree().create_timer(beat).timeout.connect(sound.bind("pier_food_cornet", at, -6.0, pow(2.0, step / 12.0)))
		beat += long
	_phrase = (_phrase + 1) % PHRASES.size()
	get_tree().create_timer(beat + 0.2).timeout.connect(func() -> void: _cornet.enabled = true)


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		_picked = posmod(_picked + step, 8)
		_rest_mallet()
	elif event.is_action_pressed(&"fire") and _station._armed:
		strike(_picked)
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		var number := key.physical_keycode - KEY_1
		if number >= 0 and number < 8:
			strike(number)


func strike(number: int) -> void:
	_picked = number
	sound("pier_food_bell", BELLS * _bars[number].position, -5.0, pow(2.0, STEPS[number] / 12.0))
	_mallet.position = _bars[number].position + Vector3(0, 0.02, 0.04)
	var hop := create_tween()
	hop.tween_property(_bars[number], "position:y", 0.872, 0.03)
	hop.parallel().tween_property(_mallet, "position:y", 0.95, 0.12)
	hop.tween_property(_bars[number], "position:y", 0.876, 0.12)
	played.emit(number)
	_latest.append(number)
	if _latest.size() > OPENING.size():
		_latest.pop_front()
	if _latest == OPENING:
		Captions.say(self, "The bulbs know this one.", 3.0)
		get_tree().call_group(&"pier_food_bulbs", &"dance")


func _rest_mallet() -> void:
	_mallet.position = _bars[_picked].position + Vector3(0, 0.07, 0.04)
